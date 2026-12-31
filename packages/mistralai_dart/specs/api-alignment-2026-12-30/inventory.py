"""Reconcile the December 25 item ledger with the December 30 snapshot."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
PREVIOUS = HERE.parent / 'api-alignment-2026-12-25'
BASE = '2af049a09bf67044d1d8f9a412b4ed5cfda915ab'
DIGEST = '49a010003da0a7c7d34b607e92ff1694bf4044aac0f4420a03b9443acb5d9bf0'


def check(ok, label):
    if not ok:
        raise ValueError(label)


def changes(old, new, path=''):
    if old == new:
        return []
    if isinstance(old, dict) and isinstance(new, dict):
        return [item for k in sorted(old.keys() | new.keys())
                for item in (changes(old[k], new[k], path + '/' + k)
                             if k in old and k in new else
                             [('+' if k in new else '-') + path + '/' + k])]
    return [path]


def index(doc):
    return {'operations': {verb.upper() + ' ' + path: body
                           for path, methods in doc['paths'].items()
                           for verb, body in methods.items()},
            'schemas': doc['components']['schemas']}


def main():
    raw = Path(sys.argv[1]).read_bytes()
    check(hashlib.sha256(raw).hexdigest() == DIGEST, 'candidate')
    new = json.loads(raw)
    old = json.loads(subprocess.check_output(
        ['git', 'show', BASE + ':packages/mistralai_dart/specs/openapi.json']))
    check(changes({**old, 'paths': {}, 'components': {**old['components'], 'schemas': {}}},
                  {**new, 'paths': {}, 'components': {**new['components'], 'schemas': {}}})
          == ['/tags'], 'additional changes outside operations and schemas')
    lines = []
    for group, before in index(old).items():
        after = index(new)[group]
        rows = [json.loads(line) for line in (PREVIOUS / (group + '.jsonl')).read_text().splitlines()]
        prior = {r[group[:-1]]: r for r in rows}
        check(len(rows) == len(prior) and before.keys() <= prior.keys(), group)
        check(before.keys() <= after.keys(), 'unexpected removal')
        added = after.keys() - before.keys()
        if group == 'operations':
            check(added == {k for k, r in prior.items() if r['disposition'] == 'SDK only'
                            and '/destinations' in k}, 'SDK promotion')
        edited = {k for k in before if before[k] != after[k]}
        for k in sorted(edited | added):
            delta = changes(before.get(k, {}), after[k])
            lines.append(json.dumps([k, 'added' if k in added else 'edited', delta]))
        print(group, len(after), 'added', len(added), 'edited', len(edited))
    check('\n'.join(lines) + '\n' == (HERE / 'delta.jsonl').read_text(), 'inventory')


if __name__ == '__main__':
    main()
