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
    'enums.tsv': 'bb978b5191c2a03073181cc6411e47e57ceec4438a1be158f66f82739f50dafe',
    'schemas.tsv': '26eb6d942b13ee4cbd6de739d19d05dea87f4c544b724f834ad1a9f7769ec6fe',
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
    if not changed:
        groups = {g['resource']: len(g['endpoints']) for g in impl['coverage_gaps']}
        require(groups == {'projects': 13, 'webhook_endpoints': 7}, groups)
        if position in (0, 6):
            column = 'final' if position else 'baseline'
            actual = {(k, g) for g, keys in impl['enum_discovery'].items() for k in keys}
            require(actual == {(r['schema'], r[column]) for r in enums if r[column] != 'bound'}, column)
    else:
        expected = Counter({k: v for k, v in expected.items() if k[0] == 'exports'})
    actual = findings(results)
    require(expected == actual, (report, (expected - actual).most_common(2), (actual - expected).most_common(2)))
    print(report.name, impl['scope'], selected, 'selected,', actual.total(), 'diagnostics')


def audit(file):
    report = json.loads(file.read_bytes())
    ref = report['results']['reference']
    require(ref['status'] == 'ok' and ref['ref'] == '81c165b9793f72bc6d5f1d55ba318b2adde8a27f', 'Python adapter')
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
