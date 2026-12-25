"""Reproduce the planning ledger from immutable inputs. Run in packages/openai_dart."""
import csv
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
from collections import Counter

BASE = 'b88da47511b49bc96400facaa6cac0429dcd58a9'
ROOT = Path(__file__).parent
MISSING = object()


def baseline(path):
    return subprocess.check_output(['git', 'show', BASE + ':packages/openai_dart/' + path])


def read(path, digest):
    data = Path(path).read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f'Wrong source digest for {path}')
    return json.loads(data)


def items(doc):
    for path, methods in doc['paths'].items():
        for method, operation in methods.items():
            yield method + ' ' + path, operation
    for name, webhook in doc['webhooks'].items():
        yield 'webhook ' + name, webhook
    for category, entries in doc['components'].items():
        for name, value in entries.items():
            yield category + ' ' + name, value
    for key in doc.keys() - {'paths', 'webhooks', 'components'}:
        yield 'document ' + key, doc[key]


def changes(left, right, path=''):
    if type(left) is type(right) and left == right:
        return
    if isinstance(left, dict) and isinstance(right, dict):
        for key in sorted(left.keys() | right.keys()):
            yield from changes(left.get(key, MISSING), right.get(key, MISSING),
                               path + '/' + key.replace('~', '~0').replace('/', '~1'))
    elif isinstance(left, list) and isinstance(right, list) and len(left) == len(right):
        for i, (a, b) in enumerate(zip(left, right)):
            yield from changes(a, b, path + '/' + str(i))
    else:
        yield path or '/'


def owner(name):
    if name == '/files/{file_id}/content':
        return 769
    if name == '/completions':
        return 763
    if name in {'AccessProgramsParam-2', 'AccessProgramsResource-2'}:
        return 767
    if name.startswith(('CreateChatCompletion', 'ChatCompletion')):
        return 763
    if name == 'TokenCountsBody':
        return 764
    if re.search('Live|live_|/live|Realtime|/realtime', name):
        return 766
    if re.search('/agents|Agent|Outcome|Evaluation|^Session|agent_|SetupCommand|Verdict|ReasoningEffort(Param|Resource)', name):
        return 767
    if re.search('organization|/projects|Project|Organization|ApiKey|Cost|UsageApiSource|AuditLog|Certificate|SpendLimit|^parameters |CreationOrder', name):
        return 768
    if re.search('ImageEdit|^Image$|EditImage|/images|edit_state|previous_request_id', name):
        return 765
    if re.search('/models|/chat|/fine_tuning|/assistants|/threads|/evals|/videos|^Model$|ListModels|^(first_id|has_more|last_id)$|^ChatCompletion|^FineTun', name):
        return 763
    if re.search('Item|Response|Tool|/responses|/conversations|AudioContent|^Beta|^Conversation|^Input|^Output', name):
        return 764
    return 771


def route_action(route):
    method, path = route.split()
    if path == '/files/{file_id}/content':
        return 'extend-binary'
    if path in {'/audio/speech', '/audio/translations', '/completions', '/images/variations', '/realtime/sessions', '/realtime/transcription_sessions'}:
        return 'legacy-review'
    if path.startswith(('/threads', '/assistants', '/evals', '/videos', '/fine_tuning')):
        return 'legacy-review'
    if path.startswith('/chat/') and route != 'post /chat/completions':
        return 'implement'
    if path.startswith(('/organization', '/projects')) and not re.search(
            r'(^/organization$|/external_|/health/|/workload_identity|/service_tier_settings|/text_watermarking|/api_key_settings|/api_keys|/spend_alerts|/usage/(completions|decisions)|/costs)', path):
        return 'implement'
    return 'verify'


def main():
    old = dict(items(json.loads(baseline('specs/openapi.json'))))
    new_doc = read(sys.argv[1], 'b615d725c7c9044243f884e3a50c02b34f724b9b956e7e84d447df5f403ea1a3')
    candidate = read(sys.argv[2], '89dafc5139c81d81d005587ed02dc061dc7fb41ed611c8991128efd76b91e745')
    if new_doc != candidate:
        raise ValueError('Parsed candidate does not match upstream')
    new = dict(items(new_doc))
    api = Path(sys.argv[3]).read_bytes()
    if hashlib.sha256(api).hexdigest() != '92ec67239a4a84ac5d032e2c853a5e88309a4bb2bb94d1a05a9f00b4d865fa24':
        raise ValueError('Wrong Python API index')
    sdk = api.decode()
    python = {}
    for route, prefix, method in re.findall(
        r'<code title="([^"]+)">(client\.[^<]+)<a [^>]+>([^<]+)</a>', sdk):
        python.setdefault(route, []).append(prefix + method)
    manifest = json.loads(baseline('.agents/skills/openapi-openai/config/manifest.json'))
    bindings = {}
    for key, entry in manifest['types'].items():
        name = entry.get('schema') or key
        bindings.setdefault(name, []).append(entry.get('dart_class') or 'skip:' + key)
    clients = baseline('lib/src/client/openai_client.dart').decode()
    accessors = set(re.findall(r'Resource get (\w+)', clients))
    count = Counter()
    with (ROOT / 'inventory.tsv').open('w', newline='') as output:
        writer = csv.writer(output, delimiter='\t', lineterminator='\n')
        writer.writerow(['kind', 'id', 'delta', 'issue', 'plan', 'Dart baseline', 'Python API index', 'changed JSON pointers'])
        for key in sorted(old.keys() | new.keys() | python.keys()):
            kind, name = key.split(' ', 1)
            before, after = old.get(key, MISSING), new.get(key, MISSING)
            pointers = list(changes(before, after))
            delta = ('sdk' if key not in old and key not in new else 'added' if key not in old
                     else 'removed' if key not in new else 'modified' if pointers else 'same')
            target = owner(name if kind != 'parameters' else key)
            if name.startswith('/'):
                action = 'implement' if delta == 'added' else route_action(key)
                root = name.split('/')[1].split('?')[0]
                root = {'assistants': 'beta.assistants', 'threads': 'beta.threads',
                        'vector_stores': 'beta.vectorStores', 'webhook_endpoints': 'webhooks',
                        'webhook_event_types': 'webhooks.eventTypes', 'fine_tuning': 'fineTuning',
                        'content_provenance_checks': 'contentProvenanceChecks',
                        'organization': 'admin.organization', 'projects': 'admin.organization',
                        'realtime': 'realtimeSessions'}.get(root, root)
                if root.split('.')[0] not in accessors | {'admin'}:
                    raise ValueError(root)
                evidence = root if action != 'implement' else 'gap under ' + root
                group = 'operation'
            elif kind == 'schemas':
                evidence = ','.join(bindings.get(name, []))
                action = 'check-binding' if evidence and 'skip:' not in evidence else 'trace'
                group = kind
            else:
                evidence = 'WebhookEvent' if kind == 'webhook' and delta != 'added' else ''
                action = 'implement' if delta == 'added' else 'verify'
                group = kind
            count[group, delta] += 1
            writer.writerow([kind, name, delta, target, action, evidence or '-', ','.join(python.get(key, ['-'])), ' '.join(pointers) or '-'])
    print(count, len(python), 'Python method paths', sum(map(len, python.values())), 'methods')


if __name__ == '__main__':
    main()
