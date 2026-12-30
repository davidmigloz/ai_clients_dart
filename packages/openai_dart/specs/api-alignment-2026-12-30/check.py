"""Verify the incremental ledger from packages/openai_dart, Python 3.10+."""
import csv
import hashlib
import json
from pathlib import Path
import re
import runpy
import subprocess
import sys
from collections import Counter

BASE = '4b6357b731ae75c53836b92a1e0a49ee8a766185'
OLD = Path('specs/api-alignment-2026-12-25')
DIGEST = 'e66677dec7bef38f71fd8007c99fa53e7434503a3f90bb5344ac8d720ee2de41'
RAW = '606e0154893d2d00e8b153d418c6d79ff52b93af47ea6781f83df7944c4288b1'

BATCH = 'lib/src/models/batches/batch.dart'
CONVERSATION = 'lib/src/models/responses/response_conversation.dart'
TOOLS = 'lib/src/models/responses/tools/response_tool.dart'
CHOICE = 'lib/src/models/responses/tools/response_tool_choice.dart'
BINDINGS = {
    'ToolChoiceMCP': ('ResponseToolChoiceMcp', CHOICE),
    'ToolChoiceTypes': ('ResponseToolChoiceHosted', CHOICE),
    'ToolChoiceAllowed': ('ResponseToolChoiceAllowedTools', CHOICE),
    'BetaToolChoiceMCP': ('ResponseToolChoiceMcp', CHOICE),
    'BetaToolChoiceTypes': ('ResponseToolChoiceHosted', CHOICE),
    'BetaToolChoiceAllowed': ('ResponseToolChoiceAllowedTools', CHOICE),
    'ConversationParam-2': ('ResponseConversation', CONVERSATION),
    'ResponseConversation': ('ResponseConversation', CONVERSATION),
    'BetaConversationParam-2': ('ResponseConversation', CONVERSATION),
    'BetaResponseConversation': ('ResponseConversation', CONVERSATION),
    'MCPTool': ('McpTool', TOOLS),
    'BetaMCPTool': ('McpTool', TOOLS),
    'MCPToolFilter': ('McpToolFilter', TOOLS),
    'BetaMCPToolFilter': ('McpToolFilter', TOOLS),
    'Batch': ('Batch', BATCH),
    'BatchError': ('BatchError', BATCH),
    'BatchRequestCounts': ('BatchRequestCounts', BATCH),
    'CreateBatchRequest': ('CreateBatchRequest', BATCH),
    'ListBatchesResponse': ('BatchList', BATCH),
    'BatchFileExpirationAfter': ('FileExpirationAfter', 'lib/src/models/files/upload.dart'),
}
FIXTURES = {
    'test/unit/resources/responses_continuation_test.dart': '0347d9c1e04493611193be57bae62c9046aaf8d116ff0966d9b868888aa61011',
    'test/unit/resources/batch_files_test.dart': 'c29fb3d15465d428127dd155e9c4f70155fd6035fd81a9b1f810b383312f6a8c',
    'test/unit/models/batches_test.dart': '85a94d5c9411c9658c47da3fb14aef8ef6054ecfa3c86dd33a37b582679f3bf2',
    'test/unit/resources/responses_raw_test.dart': '599dc41dd71ee27299e77f834a10c7e6539dcbb4f2addd16fee5f23217ccbd2f',
    'test/unit/utils/streaming_boundaries_test.dart': '74a16c0944b78c3c8ffef90bb9a3de7990f86300708404592c79634c58896730',
}


def promotion(types):
    for name, (symbol, source) in BINDINGS.items():
        row = types.get(name, {})
        if (row.get('spec'), row.get('kind'), row.get('schema'), row.get('dart_class'),
                row.get('file')) != ('main', 'object', name, symbol, source):
            raise ValueError(f'Invalid mapping for {name}')
        if not re.search(r'\bclass ' + symbol + r'\b', Path(source).read_text()):
            raise ValueError(f'Missing {symbol} in {source}')
    for path, digest in FIXTURES.items():
        if hashlib.sha256(Path(path).read_bytes()).hexdigest() != digest:
            raise ValueError(f'Unexpected regression evidence in {path}')
    for symbol, source in [('ConversationParam', CONVERSATION), ('McpApprovalFilter', TOOLS)]:
        if not re.search(r'\bclass ' + symbol + r'\b', Path(source).read_text()):
            raise ValueError(f'Missing {symbol} in {source}')
    uploads = Path('lib/src/resources/uploads_resource.dart').read_text()
    if not re.search(r'^  Future<Upload> uploadFileChunked\(', uploads, re.M):
        raise ValueError('Missing chunked upload helper')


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
    # A detached planning run may supply the staged file before implementation.
    if len(sys.argv) == 1 or hashlib.sha256(Path('specs/openapi.json').read_bytes()).hexdigest() == DIGEST:
        promotion(types)
    receipt['bindings'](doc, rows, types)
    receipt['check_events'](schemas)
    print(len(rows), 'operations and webhook declarations')
    print(len(names), 'schemas', dict(Counter(r[1] for r in receipt['schema_index'](schemas, types))))


if __name__ == '__main__':
    main()
