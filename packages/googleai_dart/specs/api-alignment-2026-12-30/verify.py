"""Check the December discovery promotion offline, optionally with both captures."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent
SPECS = HERE.parent
PACKAGE = SPECS.parent
BASE = '2af049a09bf67044d1d8f9a412b4ed5cfda915ab'


def require(condition, label):
    if not condition:
        raise ValueError(label)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def changes(old, new, path=''):
    if type(old) is not type(new):
        yield path
    elif isinstance(old, dict):
        for key in sorted(old.keys() | new.keys()):
            pointer = path + '/' + key.replace('~', '~0').replace('/', '~1')
            if key in old and key in new:
                yield from changes(old[key], new[key], pointer)
            else:
                yield pointer
    elif isinstance(old, list):
        for index in range(max(len(old), len(new))):
            pointer = f'{path}/{index}'
            if index < min(len(old), len(new)):
                yield from changes(old[index], new[index], pointer)
            else:
                yield pointer
    elif old != new:
        yield path


def operations(doc):
    return {(method.upper(), path, op['operationId'])
            for path, methods in doc['paths'].items()
            for method, op in methods.items()
            if method in 'get post delete patch put head options trace'.split()}


def check_version(doc, beta):
    version = 'v1beta' if beta else 'v1'
    require(doc['info']['version'] == version, version)
    require(doc['info']['x-google-revision'] == '20261229', 'revision')
    schemas = doc['components']['schemas']
    require(len(schemas) == (284 if beta else 167), 'schema count')
    props = {key: obj.get('properties', {}) for key, obj in schemas.items()}
    formats = ['MIME_TYPE_UNSPECIFIED', 'IMAGE_JPEG']
    if beta:
        formats.append('IMAGE_PNG')
    require(props['ImageResponseFormat']['mimeType']['enum'] == formats, 'image formats')
    require(('imageMetadata' in props['Part']) == beta, 'image metadata')
    require({'background', 'task'} & props['ImageConfig'].keys()
            == ({'background', 'task'} if beta else set()), 'image config')
    require(props['GenerateContentRequest']['cacheControl']['allOf'][0]['$ref']
            == '#/components/schemas/RequestCacheControl', 'cache control')
    require(props['RequestCacheControl']['mode']['enum'] == ['MODE_UNSPECIFIED', 'OFF'], 'mode')
    for name in ['Part', 'FunctionResponsePart']:
        require('AUTO' in props[name]['mediaProcessing']['enum'], name)


def check_live(metadata):
    live = metadata['specs']['live']
    source = (SPECS / live['source_file']).read_bytes()
    canonical = (SPECS / 'live-api-schema.json').read_bytes()
    require(digest(source) == live['source_sha256'], 'Live source')
    require(digest(canonical) == live['sha256'], 'Live canonical')
    doc = json.loads(canonical)
    require(json.loads(source) == doc, 'Live normalization')
    info = doc['info']
    require(set(info['sources']) == info['source_sha256'].keys(), 'Live evidence')
    main = metadata['specs']['main']
    require(info['source_sha256'][main['source_url']] == main['raw_sha256'], 'Live beta pin')
    pins = metadata['alignment']['sdk_revisions']
    require(info['reference_commits'] == {k: v['commit'] for k, v in pins.items()}, 'SDK pins')
    before = subprocess.check_output(
        ['git', 'show', BASE + ':packages/googleai_dart/specs/live-api-schema.json'], cwd=HERE)
    require(digest(before) == live['version_history'][-1]['sha256'], 'prior Live')
    old = json.loads(before)
    for data in (old, doc):
        del data['info']
    update = 'BidiGenerateContentContextUpdate'
    original = old['message_types']['client'][update]
    current = doc['message_types']['client'][update]
    require(original['backends'] == ['vertex_ai'], 'old context scope')
    original.update(backends=['google_ai', 'vertex_ai'], description=current['description'])
    require(old == doc, 'Live backend delta or unexpected protocol drift')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('captures', nargs='?', type=Path)
    args = parser.parse_args()
    metadata = json.loads((SPECS / 'spec_metadata.json').read_bytes())
    check_live(metadata)
    meta = metadata['specs']['main']
    previous = subprocess.check_output(
        ['git', 'show', BASE + ':packages/googleai_dart/specs/openapi.json'], cwd=HERE)
    require(digest(previous) == meta['version_history'][-1]['sha256'], 'prior beta')
    data = (SPECS / 'openapi.json').read_bytes()
    require(digest(data) == meta['sha256'], 'promoted beta')
    old, beta = json.loads(previous), json.loads(data)
    check_version(beta, True)
    delta = list(changes(old, beta))
    require(len(delta) == 51 and delta == json.loads((HERE / 'delta.json').read_bytes()), 'delta')
    rows = (SPECS / 'api-alignment-2026-12-25/operations.jsonl').read_text().splitlines()
    expected = {tuple(r[1:4]) for r in map(json.loads, rows) if r[0] == 'main'}
    require(len(expected) == 94 and operations(beta) == expected == operations(old), 'beta routes')
    manifest = PACKAGE / '.agents/skills/openapi-googleai/config/manifest.json'
    types = json.loads(manifest.read_bytes())['types']
    new = beta['components']['schemas'].keys() - old['components']['schemas'].keys()
    require(len(new) == 33, 'added schemas')
    links = []
    for name in new | {'ImageConfig', 'ImageResponseFormat', 'V1mainMediaResolution'}:
        matches = [t for key, t in types.items() if t['spec'] == 'main'
                   and t.get('schema', key) == name and t['kind'] != 'skip']
        require(len(matches) == 1, name)
        entry = matches[0]
        links.append([name, entry['dart_class'], entry['file']])
        require(entry['dart_class'] in (PACKAGE / entry['file']).read_text(), name)
    bindings = (HERE / 'bindings.jsonl').read_text().splitlines()
    require(sorted(links) == list(map(json.loads, bindings)), 'binding inventory')
    require(types['interactions:RequestCacheControl']['dart_class']
            == 'InteractionCacheControl', 'separate Interactions codec')
    print('Live scope, beta snapshot, operation inventory, delta and mapping links verified.')
    if args.captures is None:
        print('Original capture hashes and stable comparison skipped.')
        return
    for name, prefix in [('main', ''), ('stable', 'stable_discovery_')]:
        raw = (args.captures / (name + '.raw.json')).read_bytes()
        require(digest(raw) == meta[prefix + 'raw_sha256'], name + ' raw')
        doc = json.loads(raw)
        normalized = (json.dumps(doc, sort_keys=True, indent=2) + '\n').encode()
        require(digest(normalized) == meta[prefix + 'sha256'], name + ' normalized')
        if name == 'stable':
            check_version(doc, False)
            core = json.loads((SPECS / 'api-alignment-2026-11-28/core.json').read_bytes())
            routes = {(r['method'], r['path'], r['operation'])
                      for r in core['stable_discovery_operations']}
            require(len(routes) == 48 and operations(doc) == routes, 'stable routes')
            shared = {(m, p.replace('/v1beta/', '/v1/')) for m, p, _ in expected}
            require(len(shared & {(m, p) for m, p, _ in routes}) == 45, 'common routes')
    print('Both original captures and stable comparison verified.')


if __name__ == '__main__':
    main()
