"""Verify the incremental ledger from packages/openai_dart, Python 3.10+."""
import csv
import hashlib
import json
from pathlib import Path
import runpy
import subprocess
import sys
from collections import Counter

BASE = '4b6357b731ae75c53836b92a1e0a49ee8a766185'
OLD = Path('specs/api-alignment-2026-12-25')
DIGEST = 'e66677dec7bef38f71fd8007c99fa53e7434503a3f90bb5344ac8d720ee2de41'
RAW = '606e0154893d2d00e8b153d418c6d79ff52b93af47ea6781f83df7944c4288b1'


def load(data, digest):
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f'Expected {digest}')
    return json.loads(data)


def main():
    receipt = runpy.run_path(str(OLD / 'verify.py'))
    old = load(subprocess.check_output([
        'git', 'show', BASE + ':packages/openai_dart/specs/openapi.json',
    ]), receipt['PINS']['openapi.json'])
    candidate = Path(sys.argv[1] if len(sys.argv) > 1 else 'specs/openapi.json')
    doc = load(candidate.read_bytes(), DIGEST)
    if len(sys.argv) > 2 and load(Path(sys.argv[2]).read_bytes(), RAW) != doc:
        raise ValueError('Raw and fetched specs disagree')
    schemas = doc['components']['schemas']
    old_file = old['components']['schemas']['CreateTranslationRequest']['properties']['file']
    new_file = schemas['CreateTranslationRequest']['properties']['file']
    if old_file['description'] == new_file['description']:
        raise ValueError('Missing translation clarification')
    old_file['description'] = new_file['description']
    if old != doc:
        raise ValueError('Unclassified change outside the translation description')

    def ledger(name):
        return csv.DictReader(receipt['checked'](OLD / name).splitlines(), delimiter='\t')

    names = Counter(r['id'] for r in ledger('inventory.tsv') if r['kind'] == 'schemas')
    if names != Counter(schemas.keys()):
        raise ValueError('Schema ledger mismatch')
    rows = list(ledger('surfaces.tsv'))
    types = json.loads(Path('.agents/skills/openapi-openai/config/manifest.json').read_text())['types']
    receipt['bindings'](doc, rows, types)
    receipt['check_events'](schemas)
    print(len(rows), 'operations and webhook declarations')
    print(len(names), 'schemas', dict(Counter(r[1] for r in receipt['schema_index'](schemas, types))))


if __name__ == '__main__':
    main()
