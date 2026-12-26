"""Check the frozen alignment receipt from packages/openai_dart. Python 3.10+."""
import csv
from collections import Counter, deque
from functools import cache
import hashlib
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parent
PACKAGE = ROOT.parents[1]
PINS = {
    'inventory.tsv': '9ce63d5259df51b6c169a151a8a6168cf9a5688be9b985cdf845d63221fb0be7',
    'surfaces.tsv': '7ef568dab0d4236c85c02adf9b597ba9e7d69d4b8e54aa8b709621f24f8f977c',
    'openapi.json': '89dafc5139c81d81d005587ed02dc061dc7fb41ed611c8991128efd76b91e745',
}


def checked(path):
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != PINS[path.name]:
        raise ValueError(f'Unexpected bytes in {path.name}')
    return data.decode()


@cache
def source(name):
    return (PACKAGE / name).read_text()


def bindings(doc, rows, types):
    expected = {(verb, path) for path, entry in doc['paths'].items() for verb in entry}
    expected.update(('webhook', key) for key in doc['webhooks'])
    if Counter((r['kind'], r['id']) for r in rows) != Counter(expected):
        raise ValueError('Missing, duplicate or unexpected operation')
    for row in rows:
        binding = row['binding']
        if not (PACKAGE / row['reference']).is_file():
            raise ValueError(row)
        if binding == '-' and row['status'] in {'retired', 'replaced'}:
            continue
        name, _, methods = binding.partition('.')
        text = source(row['source'])
        declaration = re.search(r'\bclass ' + name + r'\b', text)
        if not declaration:
            raise ValueError(row)
        if row['kind'] == 'webhook':
            event = doc['webhooks'][row['id']]['post']
            schema = event['requestBody']['content']['application/json']['schema']
            model = types[schema['$ref'].split('/')[-1]]
            if model['dart_class'] != name or model['file'] != row['source']:
                raise ValueError(row)
            continue
        block = text[declaration.start():].split('\n}', 1)[0]
        for method in methods.split('+'):
            if not re.search(r'^  (?:Future|Stream)<.+?>\s+' + method + r'\(', block, re.M):
                raise ValueError(row)


def schema_index(schemas, types):
    # A parent is a place to inspect nested codecs, never evidence of field support.
    by_schema = {}
    for key, entry in types.items():
        name = entry.get('schema') or key
        if name in schemas and (key == name or name not in by_schema):
            by_schema[name] = key
    parent = {}
    queue = deque(sorted(by_schema))
    while queue:
        key = queue.popleft()
        for ref in re.findall(r'#/components/schemas/([^"/]+)', json.dumps(schemas[key])):
            if ref in schemas and ref not in by_schema and ref not in parent:
                parent[ref] = key
                queue.append(ref)
    for name in sorted(schemas):
        chain = [name]
        while chain[-1] in parent:
            chain.append(parent[chain[-1]])
        key = by_schema.get(chain[-1], '-')
        entry = types.get(key, {})
        status = 'nested' if len(chain) > 1 else entry.get('kind', 'unmapped')
        yield name, status, ' <- '.join(chain), key, entry.get('file', '-')


def check_events(schemas):
    """Check declared tags against their own transport, including legacy names."""
    paths = PACKAGE / 'lib/src'
    groups = ('RealtimeServerEvent', 'RealtimeClientEvent',
              'RealtimeTranslationServerEvent', 'RealtimeTranslationClientEvent',
              'LiveServerEvent-2', 'LiveClientEvent')
    for group in groups:
        family = 'live' if group.startswith('Live') else 'realtime'
        files = [paths / 'resources' / f'{family}_resource.dart']
        for folder in ('models', 'resources'):
            files.extend((paths / folder / family).rglob('*.dart'))
        text = '\n'.join(path.read_text() for path in files if path.exists())
        union = schemas[group]
        for branch in union.get('oneOf') or union['anyOf']:
            schema = schemas[branch['$ref'].split('/')[-1]]
            tag = schema['properties']['type']['const']
            if f"'{tag}'" not in text:
                raise ValueError(f'{group} missing {tag}')
    dispatch = source('lib/src/models/realtime/realtime_event.dart')
    for key, schema in schemas.items():
        if key.startswith(('RealtimeServerEvent', 'RealtimeBetaServerEvent')):
            tag = schema.get('properties', {}).get('type', {}).get('const')
            if tag and not re.search(re.escape(f"'{tag}'") + r'\s*(?:=>|\|\|)', dispatch):
                raise ValueError(f'No Realtime dispatch for {key}')


def main():
    doc = json.loads(checked(PACKAGE / 'specs/openapi.json'))
    types = json.loads(source('.agents/skills/openapi-openai/config/manifest.json'))['types']
    inventory = csv.DictReader(checked(ROOT / 'inventory.tsv').splitlines(), delimiter='\t')
    schemas = doc['components']['schemas']
    if Counter(r['id'] for r in inventory if r['kind'] == 'schemas') != Counter(schemas.keys()):
        raise ValueError('Schema inventory differs from the frozen source')
    rows = list(csv.DictReader(checked(ROOT / 'surfaces.tsv').splitlines(), delimiter='\t'))
    bindings(doc, rows, types)
    check_events(schemas)
    index = list(schema_index(schemas, types))
    if '--schemas' in sys.argv:
        print('schema', 'lookup', 'reference chain', 'manifest key', 'source', sep='\t')
        for row in index:
            print(*row, sep='\t')
    else:
        print(len(rows), 'operations and webhook declarations')
        print(len(index), 'schemas', dict(Counter(r[1] for r in index)))


if __name__ == '__main__':
    main()
