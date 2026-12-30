"""Reconcile the #820 inventory against one final or seven ordered JSON reports."""
import argparse
from collections import Counter, defaultdict
import csv
from functools import cache
import hashlib
import json
from pathlib import Path
import re
import runpy

HERE = Path(__file__).resolve().parent
PACKAGE = HERE.parents[2]
TYPES = json.loads((PACKAGE / '.agents/skills/openapi-openai/config/manifest.json').read_text())['types']
OLD = runpy.run_path(str(PACKAGE / 'specs/api-alignment-2026-12-25/verify.py'))
PINS = {
    'audit.tsv': '278a06f9696c7f707519f85f361c6dcb73e72b6ac2286ee17b5c99ae77660cf0',
    'diagnostics.tsv': '33657772289c085a3581a62654cab6bc405eab35b658bb5fce97888315e758b7',
    'enums.tsv': '4d5fd1d9a7dccf3e9744038b0dea02d9866ecad6249801be375d87d2cb7cb47e',
    'schemas.tsv': '248089389308369c137410f3b5c62687c29673d523a5771986593e052afe7af3',
}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def table(name):
    with (HERE / name).open(newline='', encoding='utf-8') as stream:
        return list(csv.DictReader(stream, delimiter='\t'))


@cache
def source(file):
    return (PACKAGE / file).read_text()


def check_symbol(row, symbol):
    code = source(row['file'])
    for part in symbol.split('.'):
        require(re.search(r'\b' + re.escape(part) + r'\b', code), (row['schema'], symbol))


def refs(obj, components):
    # Shared query parameters and shared error responses also reach schemas.
    roots = set(re.findall(r'#/components/schemas/([^"/]+)', json.dumps(obj)))
    for group, key in re.findall(r'#/components/(parameters|responses)/([^"/]+)', json.dumps(obj)):
        roots.update(refs(components[group][key], components))
    return roots


def inventory():
    raw = (PACKAGE / 'specs/openapi.json').read_bytes()
    require(hashlib.sha256(raw).hexdigest() ==
            'e66677dec7bef38f71fd8007c99fa53e7434503a3f90bb5344ac8d720ee2de41', 'spec drift')
    doc = json.loads(raw)
    schemas = doc['components']['schemas']
    OLD['check_events'](schemas)
    missing = {n for n, state, *_ in OLD['schema_index'](schemas, TYPES) if state == 'unmapped'}
    rows = table('schemas.tsv')
    require(len(missing) == len(rows) == 369 and missing == {r['schema'] for r in rows}, 'schema identities')
    paths = defaultdict(set)
    edges = {k: refs(v, doc["components"]) for k, v in schemas.items()}
    for path, operations in doc['paths'].items():
        pending = refs(operations, doc["components"])
        seen = set()
        while pending:
            key = pending.pop()
            seen.add(key)
            pending.update(edges[key] - seen)
            paths[key].add(path)
    for row in rows:
        key = row['schema']
        tag = schemas[key].get('properties', {}).get('type', {}).get('const')
        require(row['tag'] == (tag or '-'), (key, 'type'))
        require(row['paths'] == (','.join(sorted(paths[key])) or '-'), (key, 'paths'))
        require(row['basis'] and row['kind'], key)
        if row['symbol'] != '-':
            check_symbol(row, row['symbol'])
        else:
            require(row['kind'] in {'orphan', 'retired'}, key)
        if row['kind'] == 'orphan':
            require(not paths[key], key)
        if row['kind'] == 'dispatch' or (row['kind'] == 'historical' and 'ServerEvent' in key and tag):
            pattern = re.escape(repr(tag)) + r"(?:\s*\|\|\s*'[^']+')?\s*=>\s*" + re.escape(row['symbol']) + r'\.fromJson'
            require(re.search(pattern, source('lib/src/models/realtime/' + ('realtime_translation_event.dart' if 'Translation' in key else 'realtime_event.dart'))), (key, 'dispatch'))
    enum_rows = table('enums.tsv')
    require(len({r['schema'] for r in enum_rows}) == len(enum_rows) == 105, 'enum identities')
    for row in enum_rows:
        check_symbol(row, row['carrier'])
        require(json.loads(row['choices']) == schemas[row['schema']]['enum'], row['schema'])
    return enum_rows


def findings(results):
    found = Counter()
    for check in ('implementation', 'consistency', 'docs', 'readme'):
        for issue in results[check]['issues']:
            found[check, issue['level'], issue['name'], issue.get('file', ''), issue['message']] += 1
    for path in results['exports']['missing_exports']:
        found['exports', 'error', '', path, 'missing export'] += 1
    return found


# Digests of sorted selected and skipped key lists from the Git manifests.
# Only #896 and #902 changed the selection.
SELECTIONS = (
    '7163b825f88bc9d761d1fdab62412be6b0392f603674b4d5eeb18544a9c9014a',  # 2af049a0
    'c2373b05dccf777b9f340763515a6ffdd03f1720b5614d04b0666cd805b9a70a',  # e9fd28e5
    'd30cc12c0d89642e70ff3fb9d26789d6b9972852af86e008a17b87ef2cdfc40a',  # a41920f4
)


def split_routes(impl):
    surfaces = HERE.parents[1] / 'api-alignment-2026-12-25/surfaces.tsv'
    OLD['checked'](surfaces)
    expected = Counter()
    with surfaces.open(newline='') as stream:
        for row in csv.DictReader(stream, delimiter='\t'):
            path = row['id']
            if path.startswith(('/projects/', '/webhook_endpoints')):
                expected[path.split('/')[1], row['kind'].upper(), path] += 1
    actual = Counter((g['resource'], endpoint['method'], endpoint['path'])
                     for g in impl['coverage_gaps'] for endpoint in g['endpoints'])
    require(actual == expected and actual.total() == 20, 'split route identity')


def verify(report, position, expected, enums, changed=False):
    results = json.loads(report.read_bytes())['results']
    impl = results['implementation']
    coverage = impl['coverage_summary']
    require(impl['scope'] == ('changed' if changed else 'all'), 'scope')
    require(not impl['endpoint_action_mismatches'] and not coverage['unacknowledged_keys'], 'coverage drift')
    selected = 0 if changed else (2064, 2064, 2064, 2064, 2065, 2065, 2083)[position]
    require(len(set(impl['selected_types'])) == coverage['selected_entry_count'] == selected, 'selection')
    require(not coverage['partial_coverage'], 'partial')
    if position == 6:
        skipped = {k for k, v in TYPES.items() if v['kind'] == 'skip'}
        require(set(coverage['skipped_keys']) == skipped and len(skipped) == 39, 'skips')
        if not changed:
            require(set(impl['selected_types']) == TYPES.keys() - skipped, 'manifest selection')
    require(coverage['skipped_entry_count'] == coverage['acknowledged_skip_count'] ==
            len(coverage['skipped_keys']) == coverage['manifest_entry_count'] - (selected or 2083), 'counts')
    if not changed:
        split_routes(impl)
        keys = [sorted(impl['selected_types']), sorted(coverage['skipped_keys'])]
        digest = hashlib.sha256(json.dumps(keys).encode()).hexdigest()
        require(digest == SELECTIONS[(position >= 4) + (position == 6)], 'selection identity')
        column = 'final' if position == 6 else 'baseline'
        actual = Counter((k, g) for g, keys in impl['enum_discovery'].items() for k in keys)
        require(actual == Counter((r['schema'], r[column]) for r in enums if r[column] != 'bound'), column)
    else:
        require(not impl['coverage_gaps'] and not impl['enum_discovery'], 'unexpected changed coverage')
        expected = Counter({k: v for k, v in expected.items() if k[0] == 'exports'})
    actual = findings(results)
    require(expected == actual, (report, (expected - actual).most_common(2), (actual - expected).most_common(2)))
    print(report.name, impl['scope'], selected, 'selected,', actual.total(), 'diagnostics')


def audit(file):
    report = json.loads(file.read_bytes())
    ref = report['results']['reference']
    require(ref['status'] == 'ok' and ref['ref'] == '81c165b9793f72bc6d5f1d55ba318b2adde8a27f', 'Python adapter')
    require((ref['repo'], ref['mode'], ref['reference_resource_count'], ref['reference_type_count'],
             ref['reference_method_count']) == ('openai/openai-python', 'grouped', 134, 137, 0), 'Python index')
    require(not report['summary']['unavailable_checks'], 'audit was incomplete')
    keys = ('check', 'level', 'name', 'message')
    actual = Counter(tuple(row[k] for k in keys) for row in report['issues'])
    expected = Counter()
    for row in table('audit.tsv'):
        expected[tuple(row[k] for k in keys)] += int(row['final'])
    require(actual == expected and actual.total() == 998, 'audit identity drift')
    print(file.name, actual.total(), 'audit warnings')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('reports', nargs='+', type=Path)
    parser.add_argument('--changed', required=True, type=Path)
    parser.add_argument('--audit', type=Path)
    args = parser.parse_args()
    if args.audit:
        audit(args.audit)
    require(len(args.reports) in (1, 7), 'supply the final report or all seven')
    for file, pin in PINS.items():
        require(hashlib.sha256((HERE / file).read_bytes()).hexdigest() == pin, file)
    enums = inventory()
    stages = [Counter() for _ in range(7)]
    definitions = (HERE / 'basis.md').read_text()
    for row in table('diagnostics.tsv'):
        require(re.fullmatch('[01]{7}', row['stages']) and '1' in row['stages'], row['stages'])
        require('`' + row['basis'] + '`' in definitions, row['basis'])
        key = tuple(row[k] for k in ('check', 'level', 'name', 'file', 'message'))
        for stage, bit in zip(stages, row['stages']):
            if bit == '1':
                stage[key] += 1
                require(stage[key] == int(row['occurrence']), key)
    for i, report in enumerate(args.reports, 7 - len(args.reports)):
        verify(report, i, stages[i], enums)
    verify(args.changed, 6, stages[6], enums, changed=True)


if __name__ == '__main__':
    main()
