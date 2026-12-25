"""Cross-check December route, schema and fixture links after inventory.py --check."""
import hashlib
import json
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
PACKAGE = HERE.parents[1]
CONFIG = PACKAGE / ".agents/skills/openapi-mistral/config"
CLIENT = PACKAGE / "test/unit/client"
RESOURCES = PACKAGE / "lib/src/resources"


def check(condition, label):
    if not condition:
        raise ValueError(label)


def links_digest(types):
    # Pin reviewed pairs independently of the files they identify. Existence
    # alone cannot catch swapping two valid declarations or skip notes.
    links = sorted((key, row.get("schema"), row["kind"], row.get("dart_class"),
                    row.get("file"), row.get("note"), row.get("excluded_properties"))
                   for key, row in types.items())
    return hashlib.sha256(json.dumps(links, sort_keys=True).encode()).hexdigest()


def rows(name, key):
    records = [json.loads(line) for line in (HERE / name).read_text().splitlines()]
    index = {r[key]: r for r in records}
    check(len(index) == len(records), name)
    return index


def normalized(path):
    return re.sub(r"\$?\{[^}]+}", "{}", path)


operations = rows("operations.jsonl", "operation")
schemas = rows("schemas.jsonl", "schema")
raw = (HERE.parent / "openapi.json").read_bytes()
metadata = json.loads((HERE.parent / "spec_metadata.json").read_text())["specs"]["main"]
check(hashlib.sha256(raw).hexdigest() == metadata["normalized_sha256"] ==
      "40eff44fd2db6a66bad868ca0274e3f2a20fc639d8c843f6d42e6c5ae446953b", "snapshot")
spec = json.loads(raw)
manifest = json.loads((CONFIG / "manifest.json").read_text())["types"]
check(links_digest(manifest) == "0f4a228378ab005eeef4a9e1320ec5992cae10b89c67083d90a202454155c50c",
      "December schema links")
check({k for k, row in operations.items() if not row["disposition"].startswith("SDK")}
      == {f"{v.upper()} {p}" for p, methods in spec["paths"].items() for v in methods},
      "OpenAPI routes")
check({k for k, row in schemas.items() if row["disposition"] not in
       ("manifest only", "retain historical")} == spec["components"]["schemas"].keys(),
      "OpenAPI schemas")
# Schema aliases and inline wire formats outside manifest discovery.
manual = {}
for group in """
Conversation: AgentConversation ModelConversation
ArchiveFTModelResponse: ArchiveModelResponse UnarchiveModelResponse
ChatCompletionResponse: ChatCompletionResponseBase ResponseBase
ClassifierFTModelOut: ClassifierFineTunedModel
ClassifierTargetOut: ClassifierTargetResult
ChatCompletionStreamResponse: CompletionChunk CompletionEvent
CompletionFTModelOut: CompletionFineTunedModel
AppendConversationRequest: ConversationAppendRequest ConversationAppendStreamRequest
ConversationEntriesResponse: ConversationHistory
StartConversationRequest: ConversationInputs ConversationRequest ConversationRequestBase ConversationStreamRequest
RestartConversationRequest: ConversationRestartRequest ConversationRestartStreamRequest
UsageInfo: ConversationUsageInfo
FileObject: CreateFileResponse DeleteFileResponse FileSchema GetFileResponse SampleType Source
LibrariesResource: CreateLibraryRequest
ModelsResource: DeleteModelResponse
LibraryDocumentContent: DocumentTextContent
EmbeddingRequest: EncodingFormat
FimCompletionResponse: FIMCompletionResponse
FilesResource: File
FTModelCapabilitiesOut: FineTunedModelCapabilities
FunctionCallEntry: FunctionCallEntryArguments
SignedUrl: GetSignedUrlResponse
ImageUrlContentPart: ImageDetail ImageURL
ConversationEntry: InputEntries MessageEntries
ChatClassificationRequest: InstructRequest
JSONPatchPayloadOperations: JSONPatch
ResponseFormatJsonSchema: JsonSchema
BatchJobList: ListBatchJobsResponse
LibraryDocumentList: ListDocumentsResponse
FileList: ListFilesResponse
ContentPart: MessageInputContentChunks MessageOutputContentChunks SystemMessageContentChunks
StartConversationRequest: MetadataDict
OcrResponse: OCRResponse
ProcessingStatusOut: ProcessStatus
AgentsResource: RequestSource
ResponseFormat: ResponseFormats
ConversationEvent: SSETypes
ShareLevel: ShareEnum
StreamError: StreamEventSseErrorData
TempoTraceAttribute: TempoTraceAttributeArrayContainer TempoTraceAttributeArrayValue
TranscriptionTimestampGranularity: TimestampGranularity
ToolChoice: ToolChoiceEnum
ToolExecutionEntry: ToolExecutionInfo
Tool: ToolTypes
TranscriptionStreamEvent: TranscriptionStreamDone TranscriptionStreamLanguage TranscriptionStreamTextDelta
UpdateFTModelRequest: UpdateModelRequest
""".strip().splitlines():
    symbol, names = group.split(": ")
    manual.update(dict.fromkeys(names.split(), symbol))

library = "\n".join(f.read_text() for f in (PACKAGE / "lib").rglob("*.dart"))
entries = {entry.get("schema") or key: entry for key, entry in manifest.items()}
symbols = set(re.findall(r"\b(?:class|enum|typedef|mixin) (\w+)", library))
for name, row in schemas.items():
    entry = entries.get(name)
    if entry and entry["kind"] == "skip":
        check(entry["note"].strip() and "acknowledged" in entry["tags"], name)
        continue
    if not entry:
        check(manual.get(name, row["dart"]) in symbols, name)
        continue
    source = (PACKAGE / entry["file"]).read_text()
    symbol = entry["dart_class"]
    check(symbol and re.search(r"\b(?:class|enum|typedef|mixin) " + re.escape(symbol) + r"\b",
                               source), (name, symbol))

def fixture(name):
    text = (CLIENT / (name + "_test.dart")).read_text()
    check("package:mistralai_dart/mistralai_dart.dart" in text, name)
    return text


def require_method(source, method, test, operation):
    check(re.search(r"\b" + method + r"\(", source), operation)
    check("." + method + "(" in test, (operation, method))


# Independently recover the Admin verb and URI and compare to the fixture
# for that exact public accessor. One deprecated alias uses its replacement.
admin = (PACKAGE / "lib/src/client/mistral_admin_client.dart").read_text()
barrel = (RESOURCES / "admin/admin_resource.dart").read_text()
covered = set()
spending = fixture("december_platform")
spending_calls = re.findall(r"spending\.(\w+)\(", spending)
spending_routes = re.findall(r"'([A-Z]+ /v1/admin/[^']+)'", spending)
spending_by_method = dict(zip(spending_calls, spending_routes, strict=True))
check(len(spending_by_method) == 16, "Admin spending call order")
for file in sorted((RESOURCES / "admin").glob("admin_*_resource.dart")):
    check(file.name in barrel, file.name)
    source = file.read_text()
    name = re.search(r"class (Admin\w+Resource) ", source)[1]
    accessor = re.search(r"late final " + name + r" (\w+)", admin)[1]
    for method, verb, path in re.findall(
            r"Future<[^\n]+?> (\w+)\(.*?'(GET|POST|DELETE|PUT|PATCH)',\s*'(/v1/admin/[^']+)'",
            source, re.S):
        key = normalized(verb + " " + path)
        op, = [k for k in operations if normalized(k) == key]
        check(op not in covered, op)
        if operations[op]["disposition"] != "added":
            check(operations[op]["resource"] == file.stem + "." + method, op)
        if operations[op]["disposition"] == "added":
            test = fixture("december_platform")
            literal = re.escape(key).replace(r"\{\}", "[^/']+")
            if accessor == "spending":
                check(re.fullmatch(literal, spending_by_method[method]), op)
            else:
                check(method == "createSingle" and path in test, op)
        else:
            group = ("usage" if accessor in ("usage", "apiKeys", "auditLogs", "vibeAnalytics")
                     else "directory")
            test = fixture("admin_" + group + "_wire")
            check(op in test, op)
            test = test.split(op, 1)[1].split("test(", 1)[0]
        check(accessor + "." + method + "(" in test, (op, accessor, method))
        covered.add(op)
check({k for k in operations if " /v1/admin/" in k} - covered ==
      {"POST /v1/admin/user-groups/provision-workspace"}, "Admin coverage")

# Include generated SDK-only operations and the handwritten scheduler helper.
# Use concrete fixture values, including escaped slashes in path components.
applications = "december_applications"
platform = "december_platform"
for resource, test_name, cases in [
    ("audio_agents/audio_agents", "voice_agents", [
        ("POST /v1/audio/sessions/{session_id}/close", "close", "$path/close")]),
    ("watermarking", "december_inference", [
        ("POST /v1/watermarking/detect", "detectText detectFile", None)]),
    ("billing/billing", platform, [
        ("GET /v1/billing/spending-limits/me", "getMySpendingLimits", None)]),
    ("api_keys", platform, [("POST /v1/api-keys/self-revoke", "selfRevoke", None)]),
    ("service_accounts/service_accounts", platform, [
        ("POST /v1/service-accounts/{service_account_id}/" + action, action, "a")
        for action in ("resume", "suspend")]),
    ("triggers/triggers", applications, [
        ("POST /v1/triggers/{trigger_id}/" + action, action, "t")
        for action in ("activate", "deactivate")]),
    ("workflows/runs", applications, [
        ("GET /v1/workflows/runs/{run_id}/history/stream", "streamHistory", "run%2Fa")]),
    ("managed_search_indexes", applications, [
        ("PATCH /v1/context/search-indexes/{index_name}/documents/{document_id}",
         "updateDocument", "docs a%2Fb"),
        ("POST /v1/context/search-indexes/{index_name}/documents/delete",
         "deleteDocumentsByFilter", "docs")]),
    ("observability/scorers", applications, [
        ("GET /v1/observability/scorer-templates", "listTemplates", None),
        ("GET /v1/observability/scorer-templates/{slug}", "getTemplate", "accuracy"),
        ("GET /v1/observability/scorers/{scorer_slug}/versions/{version}", "getVersion", "a%2Fb 3"),
        ("DELETE /v1/observability/scorers/{scorer_slug}", "delete", "a%2Fb")]),
    ("observability/destinations", applications, [
        (verb + " /v1/observability/destinations" + suffix, method, "d")
        for verb, method, suffix in (("GET", "list", ""), ("POST", "create", ""),
                                     ("GET", "get", "/{destination_id}"),
                                     ("PUT", "update", "/{destination_id}"),
                                     ("DELETE", "delete", "/{destination_id}"))]),
]:
    test = fixture(test_name)
    source = (RESOURCES / (resource + "_resource.dart")).read_text()
    for operation, methods, args in cases:
        verb, path = operation.split()
        literal = args if test_name == "voice_agents" else normalized(path).format(*(args or "").split())
        for method in methods.split():
            require_method(source, method, test, operation)
        expected = f"'{literal}'"
        if test_name == applications:
            expected = f"check('{verb}', {expected})"
        check(expected in test and operation in operations, operation)
        if test_name == applications:
            # Associate each assertion with its immediately preceding call.
            before = test.split(expected, 1)[0].rsplit("check(", 1)[-1]
            check("." + methods + "(" in before, operation)
        if resource.startswith("service_accounts"):
            before = test.split(expected, 1)[0].rsplit("client.serviceAccounts.", 1)[-1]
            check(before.startswith(methods + "("), operation)
        covered.add(operation)
check(all(k in covered for k, row in operations.items()
          if row["disposition"] in ("added", "SDK only")), "New operations")
worker = (RESOURCES / "workflows/workflow_core_resource.dart").read_text()
check("getSchedulerNamespace()" in worker and "/v1/workflows/workers/whoami" in worker
      and "getSchedulerNamespace()" in fixture(applications)
      and "check('GET', '/v1/workflows/workers/whoami')" in fixture(applications), "worker")
print(len(covered), "route links,", len(schemas), "schema records,",
      sum(v["kind"] == "skip" for v in manifest.values()), "acknowledged skips")
