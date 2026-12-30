"""Reproduce the #871 schema and diagnostic inventory from the repository root."""
import argparse
import csv
import hashlib
import json
import re
from collections import Counter, defaultdict, deque
from pathlib import Path

HERE = Path(__file__).resolve().parent
PACKAGE = HERE.parents[2]
ROWS = HERE.parents[1] / 'api-alignment-2026-12-25' / 'schemas.tsv'
MANIFEST = PACKAGE / '.agents/skills/openapi-anthropic/config/manifest.json'


def model():
    doc = json.loads((PACKAGE / 'specs/openapi.yaml').read_bytes())
    types = json.loads(MANIFEST.read_bytes())['types']
    with ROWS.open() as stream:
        rows = {r['schema']: r for r in csv.DictReader(stream, delimiter='\t')}
    return doc, types, rows


def bindings(schemas, types):
    # Same deterministic breadth-first walk as openai_dart's December verify.py.
    direct = {}
    for key, entry in types.items():
        name = entry.get('schema') or key
        if name in schemas and (key == name or name not in direct):
            direct[name] = key
    parent = {}
    queue = deque(sorted(direct))
    while queue:
        key = queue.popleft()
        for ref in re.findall(r'#/components/schemas/([^"/]+)', json.dumps(schemas[key])):
            if ref in schemas and ref not in direct and ref not in parent:
                parent[ref] = key
                queue.append(ref)
    for name in sorted(schemas):
        chain = [name]
        while chain[-1] in parent:
            chain.append(parent[chain[-1]])
        key = direct.get(chain[-1], '-')
        kind = 'nested' if len(chain) > 1 else types.get(key, {}).get('kind', 'unmapped')
        yield name, kind, ' <- '.join(chain), key


def directions(doc):
    # Track structural reachability independently of the manifest. Follow $refs
    # only, not references inside prose, examples or discriminator metadata.
    result = defaultdict(set)
    seen = set()

    def visit(value, side):
        if isinstance(value, list):
            for item in value:
                visit(item, side)
        if not isinstance(value, dict):
            return
        ref = value.get('$ref')
        if ref and (side, ref) not in seen:
            seen.add((side, ref))
            _, _, group, name = ref.split('/')
            if group == 'schemas':
                result[name].add(side)
            visit(doc['components'][group][name], side)
        for key, item in value.items():
            if key not in ('example', 'examples', 'default', 'description'):
                visit(item, side)

    for path in doc['paths'].values():
        for op in path.values():
            visit(op.get('parameters'), 'parameter')
            visit(op.get('requestBody'), 'request')
            for code, response in op.get('responses', {}).items():
                visit(response, 'response' if code.startswith('2') else 'error')
    visit(doc['webhooks'], 'webhook')
    return result


def diagnostics(prefix):
    def read(suffix):
        return json.loads(Path(f'{prefix}.{suffix}').read_bytes())

    full = read('full')['results']
    for group in ('implementation', 'consistency', 'schema', 'reference'):
        report = full[group] if group in full else read(group)
        for issue in report['issues']:
            yield group, issue


def digest(rows):
    # Preserve duplicates. Order and JSON formatting do not matter.
    lines = sorted(json.dumps(r, sort_keys=True) for r in rows)
    return hashlib.sha256('\n'.join(lines).encode()).hexdigest()


def inventory(prefix):
    doc, types, rows = model()
    schemas = doc['components']['schemas']
    sides = directions(doc)
    paths = [(n, k, chain, key, rows[n]['symbol'], rows[n]['kind'],
              ','.join(sorted(sides[n])) or 'standalone', rows[n]['wire'])
             for n, k, chain, key in bindings(schemas, types)]
    findings = list(diagnostics(prefix))
    skips = [(k, v) for k, v in types.items() if v['kind'] == 'skip']
    counts = dict(schemas=Counter(r[1] for r in paths),
                  directions=Counter(r[6] for r in paths),
                  properties=sum(len(s.get('properties', {})) for s in schemas.values()),
                  findings=Counter(f'{g}.{i["level"]}' for g, i in findings),
                  skips=len(skips), paths_hash=digest(paths), skips_hash=digest(skips),
                  findings_hashes={g: digest([i for k, i in findings if k == g])
                                   for g in sorted({g for g, _ in findings})})
    return paths, findings, counts


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('prefix', help='prefix of .full, .schema and .reference JSON reports')
    parser.add_argument('--out', type=Path, required=True)
    parser.add_argument('--compare', type=Path, default=HERE / 'baseline.json')
    args = parser.parse_args()
    paths, findings, counts = inventory(args.prefix)
    args.out.mkdir(parents=True, exist_ok=True)
    with (args.out / 'schemas.tsv').open('w') as stream:
        writer = csv.writer(stream, delimiter='\t', lineterminator='\n')
        writer.writerow('schema lookup chain key carrier evidence_kind direction wire'.split())
        writer.writerows(paths)
    with (args.out / 'diagnostics.jsonl').open('w') as stream:
        for group, issue in sorted(findings, key=lambda x: (x[0], x[1]['name'], x[1]['message'])):
            print(json.dumps([group, issue], sort_keys=True), file=stream)
    output = json.dumps(counts, indent=2, sort_keys=True)
    print(output)
    if json.loads(output) != json.loads(args.compare.read_bytes()):
        raise SystemExit('Inventory drift. Compare rows and diagnostic identities before accepting changes.')


if __name__ == '__main__':
    main()
