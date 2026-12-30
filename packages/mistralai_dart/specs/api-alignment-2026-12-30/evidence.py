"""Verify the frozen December 30 promotion alongside the Dart wire suites."""
import hashlib
import json
import re
import subprocess

from inventory import BASE, DIGEST, HERE, check

PACKAGE = HERE.parents[1]
CONFIG = PACKAGE / '.agents/skills/openapi-mistral/config'
LIB = PACKAGE / 'lib/src'
TEST = PACKAGE / 'test/unit/client'


def load(path):
    return json.loads(path.read_text())


def sha(data):
    return hashlib.sha256(data).hexdigest()


def frozen(path):
    return json.loads(subprocess.check_output(
        ['git', 'show', BASE + ':packages/mistralai_dart/' + path]))


def verify():
    spec = HERE.parent / 'openapi.json'
    data = load(spec)
    prior = frozen('specs/spec_metadata.json')['specs']['main']
    current = load(HERE.parent / 'spec_metadata.json')['specs']['main']
    previous = prior.pop('version_history')
    prior['version'] = prior.pop('current_version')
    prior['fetched_at'] = prior.pop('last_fetched')
    check(current['version_history'] == previous + [prior], 'history')
    check(current['sdk_references'] == prior['sdk_references'], 'SDK pins')
    check(current['normalized_sha256'] == sha(spec.read_bytes()) == DIGEST, 'snapshot')
    check(current['raw_sha256'] ==
          'a26f1b889078a2a8d8c769ad34ea5fe4822476bb93b136fb80e5f34bee00fc14', 'YAML')
    types = load(CONFIG / 'manifest.json')['types']
    check(sha(json.dumps(types, sort_keys=True).encode()) ==
          '54f976a43c2af115bf848caac694aa3a3658b33e86f43b5447478d2aa7802dbf',
          'reviewed schema and skip associations')
    old = frozen('specs/openapi.json')['components']['schemas']
    schemas = data['components']['schemas']
    mapped = {entry.get('schema') or key: entry for key, entry in types.items()}
    for name in schemas.keys() - old.keys():
        entry = mapped[name]
        if entry['kind'] == 'skip':
            check('acknowledged' in entry['tags'] and entry['note'].strip(), name)
        else:
            text = (PACKAGE / entry['file']).read_text()
            check(re.search(r'\bclass ' + entry['dart_class'] + r'\b', text), name)
    # The server split seat windows into their own schema. Compare structural
    # keys and requiredness before accepting a shared Dart decoder.
    for field in ('properties', 'required'):
        check(set(schemas['BudgetWindow'][field]) ==
              set(schemas['BudgetWindowJSON'][field]), field)
    for name, file, symbol in [('ActorType', 'admin_audit_logs', 'AdminAuditActorType'),
                               ('TargetType', 'admin_audit_logs', 'AdminAuditTargetType'),
                               ('AuditLogEventType', 'admin_audit_logs', 'AdminAuditEventType'),
                               ('ApiZone', 'admin_usage', 'AdminApiZone')]:
        text = (LIB / 'models/admin' / (file + '.dart')).read_text()
        body = text.split('enum ' + symbol + ' {')[1].split(';')[0]
        values = re.findall(r"'([^']+)'", body)
        check(len(values) == len(set(values)) and set(schemas[name]['enum']) <= set(values), name)
    destination = (LIB / 'resources/observability/destinations_resource.dart').read_text()
    fixture = (TEST / 'december_applications_test.dart').read_text()
    path = '/v1/observability/destinations'
    check(f"const _path = '{path}'" in destination, 'destination root')
    for method, verb, suffix in [('list', 'GET', ''), ('create', 'POST', ''),
                                 ('get', 'GET', '/d'), ('update', 'PUT', '/d'),
                                 ('delete', 'DELETE', '/d')]:
        uri = r'_one\(destinationId\)' if suffix else '_path'
        check(re.search(r'\b' + method + r'\(.*?=>\s*requestPlatform\(\s*' +
                        repr(verb) + r',\s*' + uri, destination, re.S), method)
        check(re.search(r'api\.' + method + r'\((?:(?!api\.).)*?check\(' +
                        repr(verb) + ', ' + repr(path + suffix), fixture, re.S), method)
    print('Snapshot, metadata, mappings, audit enums and destination links verified.')


if __name__ == '__main__':
    verify()
