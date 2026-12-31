# Migration Guide

This guide covers breaking changes between major versions of `ollama_dart`.

For the complete list of changes, see [CHANGELOG.md](CHANGELOG.md).

---

## Migrating from v5.x to v6.0.0

Update resource overrides to accept cancellation. Check that streams finish before you save generated output.

### 1) Forward cancellation and handle developer messages

Existing calls and typed tear-offs keep working. If you implement or override
`chat.create`, `completions.generate`, `embeddings.create`, `version.get` or
`models.list/ps/show/create/copy/delete/pull/push`, add the optional named
`Future<void>? abortTrigger` and forward it. Regenerate mocks. For example,
change the signature on a version resource wrapper as follows.

```dart
// Before
Future<VersionResponse> get() => inner.get();

// After
Future<VersionResponse> get({Future<void>? abortTrigger}) =>
    inner.get(abortTrigger: abortTrigger);
```

Add a `MessageRole.developer` branch to exhaustive switches. The new value
is appended so previous indices stay stable. Preserve the role when
replaying instructions. Only use it with a compatible model and trusted input.

```dart
// Before, when only system instructions were recognized
bool isInstruction(MessageRole role) => role == MessageRole.system;

// After, when both roles are supported
bool isInstruction(MessageRole role) =>
    role == MessageRole.system || role == MessageRole.developer;
```

Both `messageRoleFromString` and `messageRoleFromNullableString` now
recognize mixed-case names. For strict lowercase input, check the original
string against `MessageRole.values` names before decoding.
Known mixed-case roles such as `Assistant` now decode as their native roles
instead of falling back to user in history or null in replies. Update stored
snapshots to lowercase. Unknown and absent roles keep their old fallbacks.
Native NDJSON requests now send `Accept: application/x-ndjson` by default.
An explicit Accept header in `defaultHeaders` still takes precedence.

### 2) Handle rate limits and transport errors

Check `RateLimitException.retryAfter` for an HTTP date as well as a delay
in seconds. Both paths return a deadline, which may already have passed.
Invalid signed or hexadecimal delays no longer count as integer seconds.
If the server requests a wait longer than twice `RetryPolicy.maxDelay`,
the client now throws `RateLimitException` instead of retrying early. HTTP waits over 2,147,483,647 ms
also stop retries to prevent browser timer overflow. Schedule a new request at or after `retryAfter`. An integer
delay too large to represent safely also stops retries and leaves the
deadline null. Check rate limits before resubmitting in that case.
Cross-origin browsers may hide Retry-After. To disable all automatic retries, set `RetryPolicy(maxRetries: 0)`.
If a 429 body stalls or fails after headers arrive, handle the received
rate limit instead of a timeout or transport failure. Partial error text
is discarded. Caller cancellation still takes precedence and releases
a pending backoff timer immediately.

```dart
// Before
Future<void> checkBalance(OllamaClient client) async {
  await client.balance.get();
}

// After
Future<void> checkBalanceOrDefer(
  OllamaClient client,
  void Function(DateTime) deferUntil,
) async {
  try {
    await client.balance.get();
  } on RateLimitException catch (error) {
    final deadline = error.retryAfter;
    if (deadline == null || !deadline.isAfter(DateTime.now())) rethrow;
    deferUntil(deadline);
  }
}
```

Malformed UTF-8 or an invalid content type on an HTTP error can now yield
the corresponding `ApiException` subtype with no body details. Catch HTTP
errors separately from malformed successful payloads (`FormatException`).

If the abort future fails, the client now cancels both buffered and streaming requests. While waiting for headers, buffered requests report
`AbortionStage.duringRequest` and streams report `AbortionStage.duringStream`.
Streamed HTTP errors preserve nested audio
details. The public library now exports the resource classes, `AbortionStage`,
`RequestMetadata` and `ResponseMetadata`. Use a prefixed import if those names
conflict with other clients.

### 3) Metadata responses

`ErrorResponse` and `VersionResponse` gain `copyWith` with a nullable
`Object?` override for the corresponding field. Update custom implementers
and regenerate mocks. Constructors and decoding are unchanged.

### 4) Model inspection and generation options

Existing const calls, constructor tear-offs and the joined license remain valid.
Custom implementations of `ShowResponse` must add `List<String>? licenses`,
`int? servingContextLength` and the corresponding optional `Object?` parameters
to `copyWith`. Regenerate mocks or use the concrete response.

```dart
// Before
String? joined(ShowResponse model) => model.license;

// After
List<String> layers(ShowResponse model) => model.licenses ?? [?model.license];
```

A single stop string now travels as a one-element array to match the server
decoder. Keep existing factories and stored JSON. Update request snapshots
that expected a scalar at `options.stop` or `parameters.stop`.

### 5) System One JSON values

Nemotron accepts scalar state and instructions and can return structured
score labels. Include `SystemOneScalarContent` in exhaustive switches.
`SystemOneContent.toJson()` now returns `Object?`. A null value is distinct
from a missing state or instructions key. Choice criteria, score criteria
and score legends now hold `Object?` values. Existing string inputs still work.
Regenerate implementations and mocks with the wider read and copy types.

```dart
// Before
String? label(SystemOneScoreAnswer answer) => answer.legend['0'];

// After
String? textLabel(SystemOneScoreAnswer answer) => switch (answer.legend['0']) {
  final String text => text,
  _ => null,
};

Object? value(SystemOneContent content) => switch (content) {
  SystemOneStringContent(:final value) => value,
  SystemOneObjectContent(:final value) => value,
  SystemOneArrayContent(:final values) => values,
  SystemOneScalarContent(:final value) => value,
};
```

### 6) Verbose speech recognition

Serializing a verbose transcript with task and duration now includes
`segments: null` for silence. Plain text and JSON responses still serialize
with only `text`. Update snapshots that omitted the verbose key.

### 7) Stream completion

Previously a truncated stream could finish silently. Keep partial output separate
until the stream completes. Handle `StreamException` on clean EOF without completion and
`TimeoutException` on inactivity (five minutes by default). For create, consume
through EOF because an implicit pull can emit an intermediate success. A bare
`[DONE]` cannot replace the final transcript event. Raw speech still ends at EOF.
Malformed transcript JSON can raise `FormatException`. NDJSON still skips malformed
JSON lines, which invalidate a preceding create success if no final success follows.
Custom resource implementations overriding `streamRequest` should accept the
optional `isTerminal` predicate and `waitForEof` flag.

### 8) Host, account and HTTP behavior

Regenerate implementations and mocks for `OllamaClient.whoami` and
`AuthenticationException.signinUrl`. Web search and fetch responses now
serialize missing `results` and `links` as explicit nulls. Older payloads
still decode. `fromEnvironment` normalizes bare hosts, wildcard addresses
and IPv6. Use explicit HTTP(S) proxy URLs without embedded credentials.

Set `OllamaConfig.timeout` for long-running requests. Credential lookup and
each buffered attempt now enforce this duration independently. Streaming
uses the same setting as an idle limit. Native abort signals combine the
caller trigger with timeouts. Configure a final URL for authenticated
requests or those with query parameters, since redirects are disabled
for those requests. Unfollowed redirects are errors. Diagnostic URLs no
longer carry query parameters or user information. For transport exceptions
with a sensitive URI, catch `http.ClientException` from `package:http/http.dart`.
The SDK replaces the raw message and URI and may drop platform-specific
subtypes such as `SocketException` to protect credentials.

---

## Migrating from v4.x to v5.0.0

`EmbedInput` gains two variants for media and mixed batches. Update exhaustive
switches and any code that edits a decoded list of embedding texts in place.

### 1) Handle the new embedding inputs

Handle `EmbedInputMultimodal` and `EmbedInputBatch` in each exhaustive switch.
The `EmbedInput.string` and `EmbedInput.list` factories still work in const
expressions. Use `EmbedInput.multimodal(...)` or `EmbedInput.batch(...)` with a
model and server that support the supplied media.

**Before (v4.x)**

```dart
int countInputs(EmbedInput input) => switch (input) {
  EmbedInputString() => 1,
  EmbedInputList(:final values) => values.length,
};
```

**After (v5.0.0)**

```dart
int countInputs(EmbedInput input) => switch (input) {
  EmbedInputString() => 1,
  EmbedInputList(:final values) => values.length,
  EmbedInputMultimodal() => 1,
  EmbedInputBatch(:final values) => values.length,
};
```

### 2) Copy decoded text lists before editing

`EmbedInput.fromJson` now copies JSON string arrays into unmodifiable lists.
To add another string, build a new `EmbedInput.list` from the decoded values.

**Before (v4.x)**

```dart
final decoded = EmbedInput.fromJson(['hello']) as EmbedInputList;
decoded.values.add('world');
```

**After (v5.0.0)**

```dart
final decoded = EmbedInput.fromJson(['hello']) as EmbedInputList;
final updated = EmbedInput.list([...decoded.values, 'world']);
```

### 3) Update custom implementations of `models.copy`

`models.copy` returns `Future<StatusResponse>`. Read `status` for the server's
message, which can include a warning. If an older server sends an empty success
response, `status` is null. Calls that discard the result and tear-offs typed to
return `Future<void>` still work. If an override or mock returns `Future<void>`,
update it to return `Future<StatusResponse>`.

Use `models.showManifests` to inspect all variants in a manifest list. Read
each manifest's `details` for its model information.

### 4) Catch closed-client errors at the stream call

If the client is already closed, streaming methods for chat, generation, and
model operations now throw `StateError` at the call site. If you catch this
error, include the call that creates the stream in the `try` block.

### 5) Update your pubspec

```yaml
dependencies:
  ollama_dart: ^5.0.0
```

Run `dart pub get`. For Flutter projects, run `flutter pub get`.

Account reporting through a local server uses that server's signed-in account.
To select an account by API key, configure a cloud client explicitly.

---

## Migrating from v3.x to v4.0.0

v4.0.0 adds `ThinkWithString` to the sealed thinking union. Exhaustive switches must handle this new branch. Existing resource methods, constructors, thinking enums, and experimental image-generation fields remain available. The minimum Dart SDK stays at 3.12, with no new runtime dependencies.

Ollama 0.35.0 rejects image generation with HTTP 400 following its [temporary removal in 0.32.6](https://github.com/ollama/ollama/releases/tag/v0.32.6). The retained image fields and example require a compatible server.

- Use `client.systemOne.create(...)` for typed choice, yes/no probability, and ordered-score questions. This endpoint requires Ollama v0.35.0 or later and a compatible local model such as `nimble`.
- Use `client.blobs.exists(...)` and `client.blobs.create(...)` before creating a model from `CreateRequest.files`. Supply the real SHA256 digest and preserve original file names, including split-GGUF shard names.
- Use `client.web.search(...)` and `client.web.fetch(...)` with a cloud client configured as `OllamaClient.withApiKey(key, baseUrl: 'https://ollama.com')`. Methods use that configured host; the default local host does not expose these hosted endpoint paths.
- Read `ShowResponse.thinking` for supported values and `defaultValue`. `ThinkValue.string(...)` preserves model-defined names; existing boolean and enum factories remain valid. Exhaustive switches over `ThinkValue` must also handle the new `ThinkWithString` variant.
- `promptEvalCachedCount` is optional on chat/generate responses and stream events. Older servers may omit it. `promptEvalCount` includes cached tokens; `promptEvalDuration` measures evaluation of uncached tokens.
- Preserve assistant content, thinking, and tool calls when building follow-up history. Attach `toolName` and, when supplied, `toolCallId: call.id` to each tool result. Tool call IDs and function indices now round-trip through the client.

Current Ollama servers no longer support LoRA adapters. The existing `CreateRequest.adapters` field remains available for older-server compatibility. GGUF models must be quantized before import; `quantize` and `draftQuantize` apply to Safetensors imports. Older model options that current servers ignore or reject remain available for compatibility; prefer the options documented by your server version.

### 1) Update exhaustive thinking switches

`ThinkValue.fromJson('xhigh')` now returns `ThinkWithString('xhigh')` instead of discarding an unfamiliar string. Known enum names still decode as `ThinkWithLevel`.

Before (v3.x):

```dart
import 'package:ollama_dart/ollama_dart.dart';

String describeThinking(ThinkValue thinking) => switch (thinking) {
  ThinkEnabled(:final value) => '$value',
  ThinkWithLevel(:final level) => level.name,
};
```

After (v4.0.0), handle the new subtype:

```dart
import 'package:ollama_dart/ollama_dart.dart';

String describeThinking(ThinkValue thinking) => switch (thinking) {
  ThinkEnabled(:final value) => '$value',
  ThinkWithLevel(:final level) => level.name,
  ThinkWithString(:final value) => value,
};
```

### 2) Update your pubspec

```yaml
dependencies:
  ollama_dart: ^4.0.0
```

Run `dart pub get` and update any exhaustive thinking switches. Flutter projects should use `flutter pub get`.

See the [usage guide](README.md#usage) and runnable [examples](README.md#examples). OpenAI/Anthropic compatibility adapters, experimental server-control endpoints, and internal debug fields remain outside this package's native API coverage.

---

## Migrating from v2.x to v3.0.0

v3.0.0 raises the minimum Dart SDK from 3.9 to 3.12. Applications and packages using Dart 3.9–3.11 must upgrade their toolchain before adopting this release.

### 1) Upgrade the Dart or Flutter SDK

Use Dart 3.12 or later. For Flutter projects, use a Flutter SDK that bundles Dart 3.12 or later; check the bundled version with `flutter --version`.

### 2) Update your pubspec

Before:

```yaml
environment:
  sdk: ">=3.9.0 <4.0.0"

dependencies:
  ollama_dart: ^2.6.1
```

After:

```yaml
environment:
  sdk: ">=3.12.0 <4.0.0"

dependencies:
  ollama_dart: ^3.0.0
```

Run `dart pub get` and your tests after updating. Flutter projects should use `flutter pub get` and `flutter test`.

---

## Migrating from v1.x to v2.0.0

v2.0.0 replaces untyped `Object`/`Object?` fields with sealed union types for improved type safety.

### 1) `keepAlive` → `KeepAlive` Sealed Type

`ChatRequest.keepAlive`, `GenerateRequest.keepAlive`, and `EmbedRequest.keepAlive` changed from `Object?`/`String?` to `KeepAlive?`.

```dart
// Before (v1.x)
ChatRequest(model: 'llama3', messages: [...], keepAlive: '5m');
EmbedRequest(model: 'nomic', input: 'hello', keepAlive: '5m');

// After (v2.0.0)
ChatRequest(model: 'llama3', messages: [...], keepAlive: KeepAlive.duration('5m'));
EmbedRequest(model: 'nomic', input: EmbedInput.string('hello'), keepAlive: KeepAlive.duration('5m'));
```

### 2) `EmbedRequest.input` → `EmbedInput` Sealed Type

```dart
// Before (v1.x)
EmbedRequest(model: 'nomic', input: 'hello');            // Object
EmbedRequest(model: 'nomic', input: ['hello', 'world']); // Object

// After (v2.0.0)
EmbedRequest(model: 'nomic', input: EmbedInput.string('hello'));
EmbedRequest(model: 'nomic', input: EmbedInput.list(['hello', 'world']));
```

### 3) `ModelOptions.stop` → `StopSequence` Sealed Type

```dart
// Before (v1.x)
ModelOptions(stop: '\n');            // Object?
ModelOptions(stop: ['\n', 'END']);   // Object?

// After (v2.0.0)
ModelOptions(stop: StopSequence.string('\n'));
ModelOptions(stop: StopSequence.list(['\n', 'END']));
```

---

## Migrating from v0.x to v1.0.0

This guide helps you migrate from the old `ollama_dart` client (v0.x) to the new **v1.0.0** (complete rewrite with resource-based organization and improved architecture).

## Overview of Changes

The new client mirrors the Ollama REST API structure with **resource-based APIs**. Instead of calling methods directly on the client, you now use resource objects:

* `client.chat` — Chat completions (multi-turn conversations)
* `client.completions` — Text generation (single-turn)
* `client.embeddings` — Generate text embeddings
* `client.models` — Model management (list, show, pull, push, copy, delete, ps)
* `client.version` — Server version info

**Key improvements:**
- Hand-crafted models (no code generation dependencies)
- Minimal dependencies (`http`, `logging` only)
- Interceptor-driven architecture
- Comprehensive error handling with typed exceptions
- Automatic retry with exponential backoff
- Auth providers for remote Ollama instances

## Quick Reference Table

| Operation | Old API (v0.x) | New API (v1.0.0) |
|-----------|----------------|------------------|
| **Initialize Client** | `OllamaClient(baseUrl: ...)` | `OllamaClient(config: OllamaConfig(...))` |
| **Chat** | `client.generateChatCompletion(request)` | `client.chat.create(request: ...)` |
| **Chat Stream** | `client.generateChatCompletionStream(request)` | `client.chat.createStream(request: ...)` |
| **Generate** | `client.generateCompletion(request)` | `client.completions.generate(request: ...)` |
| **Generate Stream** | `client.generateCompletionStream(request)` | `client.completions.generateStream(request: ...)` |
| **Embeddings** | `client.generateEmbedding(request)` | `client.embeddings.create(request: ...)` |
| **List Models** | `client.listModels()` | `client.models.list()` |
| **Show Model** | `client.showModelInfo(request)` | `client.models.show(request: ...)` |
| **Running Models** | `client.listRunningModels()` | `client.models.ps()` |
| **Pull Model** | `client.pullModel(request)` | `client.models.pull(request: ...)` |
| **Pull Stream** | `client.pullModelStream(request)` | `client.models.pullStream(request: ...)` |
| **Push Model** | `client.pushModel(request)` | `client.models.push(request: ...)` |
| **Push Stream** | `client.pushModelStream(request)` | `client.models.pushStream(request: ...)` |
| **Copy Model** | `client.copyModel(request)` | `client.models.copy(request: ...)` |
| **Delete Model** | `client.deleteModel(request)` | `client.models.delete(request: ...)` |
| **Create Model** | `client.createModel(request)` | `client.models.create(request: ...)` |
| **Create Stream** | `client.createModelStream(request)` | `client.models.createStream(request: ...)` |
| **Version** | `client.getVersion()` | `client.version.get()` |

## 1) Client Initialization

```dart
import 'package:ollama_dart/ollama_dart.dart';

// Before (v0.x)
final old = OllamaClient(
  baseUrl: 'http://localhost:11434/api',
  headers: {'Authorization': 'Bearer token'},
);

// After (v1.0.0)
final client = OllamaClient(
  config: OllamaConfig(
    baseUrl: 'http://localhost:11434',
    authProvider: BearerTokenProvider('token'),
  ),
);
```

### Advanced Configuration

```dart
final client = OllamaClient(
  config: OllamaConfig(
    baseUrl: 'http://localhost:11434',
    authProvider: BearerTokenProvider('token'),
    timeout: Duration(minutes: 5),
    retryPolicy: RetryPolicy(
      maxRetries: 3,
      initialDelay: Duration(seconds: 1),
    ),
    defaultHeaders: {'X-Custom-Header': 'value'},
  ),
);
```

## 2) Chat Completions

```dart
import 'package:ollama_dart/ollama_dart.dart';

// Before (v0.x)
final r1 = await old.generateChatCompletion(
  request: GenerateChatCompletionRequest(
    model: 'llama3.1',
    messages: [
      Message(role: MessageRole.user, content: 'Hello!'),
    ],
  ),
);
print(r1.message?.content);

// After (v1.0.0)
final r2 = await client.chat.create(
  request: ChatRequest(
    model: 'llama3.1',
    messages: [
      ChatMessage.user('Hello!'),
    ],
  ),
);
print(r2.message?.content);
```

**Key changes:**
* Access under `client.chat`
* `GenerateChatCompletionRequest` → `ChatRequest`
* `Message` → `ChatMessage`
* Named constructors: `ChatMessage.user()`, `ChatMessage.system()`, `ChatMessage.assistant()`, `ChatMessage.tool()`

### Multi-turn Conversation

```dart
// Before (v0.x)
final old = await client.generateChatCompletion(
  request: GenerateChatCompletionRequest(
    model: 'llama3.1',
    messages: [
      Message(role: MessageRole.system, content: 'You are a helpful assistant.'),
      Message(role: MessageRole.user, content: 'What is 2+2?'),
      Message(role: MessageRole.assistant, content: '4'),
      Message(role: MessageRole.user, content: 'And 3+3?'),
    ],
  ),
);

// After (v1.0.0)
final response = await client.chat.create(
  request: ChatRequest(
    model: 'llama3.1',
    messages: [
      ChatMessage.system('You are a helpful assistant.'),
      ChatMessage.user('What is 2+2?'),
      ChatMessage.assistant('4'),
      ChatMessage.user('And 3+3?'),
    ],
  ),
);
```

## 3) Streaming

```dart
// Before (v0.x)
await for (final chunk in old.generateChatCompletionStream(
  request: GenerateChatCompletionRequest(
    model: 'llama3.1',
    messages: [Message(role: MessageRole.user, content: 'Hello!')],
  ),
)) {
  print(chunk.message?.content);
}

// After (v1.0.0)
await for (final chunk in client.chat.createStream(
  request: ChatRequest(
    model: 'llama3.1',
    messages: [ChatMessage.user('Hello!')],
  ),
)) {
  print(chunk.message?.content);
}
```

## 4) Text Generation (Completions)

```dart
// Before (v0.x)
final r1 = await old.generateCompletion(
  request: GenerateCompletionRequest(
    model: 'llama3.1',
    prompt: 'Complete this: The capital of France is',
  ),
);
print(r1.response);

// After (v1.0.0)
final r2 = await client.completions.generate(
  request: GenerateRequest(
    model: 'llama3.1',
    prompt: 'Complete this: The capital of France is',
  ),
);
print(r2.response);
```

**Key changes:**
* Access under `client.completions`
* `GenerateCompletionRequest` → `GenerateRequest`
* `GenerateCompletionResponse` → `GenerateResponse`

### Streaming Text Generation

```dart
// Before (v0.x)
await for (final chunk in old.generateCompletionStream(
  request: GenerateCompletionRequest(model: 'llama3.1', prompt: 'Hello'),
)) { /* ... */ }

// After (v1.0.0)
await for (final chunk in client.completions.generateStream(
  request: GenerateRequest(model: 'llama3.1', prompt: 'Hello'),
)) { /* ... */ }
```

## 5) Embeddings

```dart
// Before (v0.x)
final e1 = await old.generateEmbedding(
  request: GenerateEmbeddingRequest(
    model: 'nomic-embed-text',
    prompt: 'Hello, world!',
  ),
);
print(e1.embedding);

// After (v1.0.0)
final e2 = await client.embeddings.create(
  request: EmbedRequest(
    model: 'nomic-embed-text',
    input: 'Hello, world!',
  ),
);
print(e2.embeddings);
```

**Key changes:**
* Access under `client.embeddings`
* `GenerateEmbeddingRequest` → `EmbedRequest`
* `prompt` → `input` (supports both string and list of strings)
* Response: `embedding` → `embeddings` (list)

## 6) Model Management

### List Models

```dart
// Before (v0.x)
final models = await old.listModels();

// After (v1.0.0)
final models = await client.models.list();
```

### Show Model Details

```dart
// Before (v0.x)
final info = await old.showModelInfo(
  request: ModelInfoRequest(name: 'llama3.1'),
);

// After (v1.0.0)
final info = await client.models.show(
  request: ShowRequest(model: 'llama3.1'),
);
```

**Key changes:**
* `ModelInfoRequest` → `ShowRequest`
* `name` → `model`

### Running Models

```dart
// Before (v0.x)
final running = await old.listRunningModels();

// After (v1.0.0)
final running = await client.models.ps();
```

### Pull Model with Progress

```dart
// Before (v0.x)
await for (final status in old.pullModelStream(
  request: PullModelRequest(name: 'llama3.1'),
)) {
  print('${status.status}: ${status.completed}/${status.total}');
}

// After (v1.0.0)
await for (final status in client.models.pullStream(
  request: PullRequest(model: 'llama3.1'),
)) {
  print('${status.status}: ${status.completed}/${status.total}');
}
```

**Key changes:**
* `PullModelRequest` → `PullRequest`
* `name` → `model`

### Copy Model

```dart
// Before (v0.x)
await old.copyModel(
  request: CopyModelRequest(source: 'llama3.1', destination: 'my-llama'),
);

// After (v1.0.0)
await client.models.copy(
  request: CopyRequest(source: 'llama3.1', destination: 'my-llama'),
);
```

### Delete Model

```dart
// Before (v0.x)
await old.deleteModel(
  request: DeleteModelRequest(name: 'my-llama'),
);

// After (v1.0.0)
await client.models.delete(
  request: DeleteRequest(model: 'my-llama'),
);
```

## 7) Tool Calling

```dart
// Before (v0.x)
final response = await old.generateChatCompletion(
  request: GenerateChatCompletionRequest(
    model: 'llama3.1',
    messages: [Message(role: MessageRole.user, content: 'What is the weather?')],
    tools: [
      Tool(
        type: ToolType.function,
        function: ToolFunction(
          name: 'get_weather',
          description: 'Get weather for a location',
          parameters: { /* ... */ },
        ),
      ),
    ],
  ),
);

// After (v1.0.0)
final response = await client.chat.create(
  request: ChatRequest(
    model: 'llama3.1',
    messages: [ChatMessage.user('What is the weather?')],
    tools: [
      ToolDefinition(
        type: ToolType.function,
        function: ToolFunction(
          name: 'get_weather',
          description: 'Get weather for a location',
          parameters: { /* ... */ },
        ),
      ),
    ],
  ),
);

// Handle tool calls
if (response.message?.toolCalls != null) {
  for (final toolCall in response.message!.toolCalls!) {
    print('Tool: ${toolCall.function?.name}');
    print('Args: ${toolCall.function?.arguments}');
  }
}
```

**Key changes:**
* `Tool` → `ToolDefinition`

## 8) Exception Handling

```dart
// Before (v0.x)
try {
  await old.generateChatCompletion(/* ... */);
} on OllamaClientException catch (e) {
  print('Error: ${e.message}');
}

// After (v1.0.0)
try {
  await client.chat.create(/* ... */);
} on RateLimitException catch (e) {
  // 429 with retry-after
  print('Rate limited, retry after: ${e.retryAfter}');
} on ValidationException catch (e) {
  // Client-side validation error
  print('Validation error: ${e.message}');
} on ApiException catch (e) {
  // Server error with request/response metadata
  print('API error: ${e.message}, status: ${e.statusCode}');
} on TimeoutException catch (e) {
  // Request timed out
  print('Timeout: ${e.message}');
} on AbortedException catch (e) {
  // Request canceled
  print('Aborted at stage: ${e.stage}');
} on OllamaException catch (e) {
  // Base exception class
  print('Error: ${e.message}');
}
```

**Key changes:**
* `OllamaClientException` → Typed exception hierarchy under `OllamaException`
* New exception types: `RateLimitException`, `ValidationException`, `ApiException`, `TimeoutException`, `AbortedException`

## 9) Server Version

```dart
// Before (v0.x)
final version = await old.getVersion();
print(version.version);

// After (v1.0.0)
final version = await client.version.get();
print(version.version);
```

## 10) New Features in v1.0.0

### Thinking Mode

```dart
final response = await client.chat.create(
  request: ChatRequest(
    model: 'llama3.1',
    messages: [ChatMessage.user('What is 15 * 7?')],
    think: ThinkValue.enabled(true),
    // Or use a specific level: ThinkValue.level(ThinkLevel.high)
  ),
);
print('Thinking: ${response.message?.thinking}');
print('Answer: ${response.message?.content}');
```

### Multi-turn Conversations with Context

Use the `context` parameter for efficient multi-turn conversations with the generate API:

```dart
// First request
final response1 = await client.completions.generate(
  request: GenerateRequest(
    model: 'llama3.1',
    prompt: 'What is the capital of France?',
  ),
);
print(response1.response); // "Paris is the capital of France..."

// Continue the conversation using the context
final response2 = await client.completions.generate(
  request: GenerateRequest(
    model: 'llama3.1',
    prompt: 'And what about Germany?',
    context: response1.context, // Pass the context from previous response
  ),
);
print(response2.response); // "Berlin is the capital of Germany..."
```

### Log Probabilities

```dart
final response = await client.chat.create(
  request: ChatRequest(
    model: 'llama3.1',
    messages: [ChatMessage.user('Hello!')],
    logprobs: true,
    topLogprobs: 5,
  ),
);
print('Logprobs: ${response.logprobs}');
```

### Retry Policy with Exponential Backoff

```dart
final client = OllamaClient(
  config: OllamaConfig(
    retryPolicy: RetryPolicy(
      maxRetries: 3,
      initialDelay: Duration(seconds: 1),
      maxDelay: Duration(seconds: 30),
    ),
  ),
);
```

### Auth Providers for Remote Instances

```dart
// Bearer token auth
final client = OllamaClient(
  config: OllamaConfig(
    baseUrl: 'https://my-ollama-server.example.com',
    authProvider: BearerTokenProvider('YOUR_TOKEN'),
  ),
);

// Custom auth provider
class CustomAuthProvider implements AuthProvider {
  @override
  Future<AuthCredentials> getCredentials() async {
    return BearerTokenCredentials('my-token');
  }
}
```

### Convenient Single Embedding Access

When generating a single embedding, use the convenience getter:

```dart
final response = await client.embeddings.create(
  request: EmbedRequest(
    model: 'nomic-embed-text',
    input: 'Hello, world!',
  ),
);

// Access first embedding directly
final vector = response.embedding; // Same as response.embeddings?.firstOrNull
print('Vector dimensions: ${vector?.length}');
```

## Model Class Renames

| Old Class (v0.x) | New Class (v1.0.0) |
|------------------|-------------------|
| `GenerateChatCompletionRequest` | `ChatRequest` |
| `GenerateChatCompletionResponse` | `ChatResponse` |
| `GenerateCompletionRequest` | `GenerateRequest` |
| `GenerateCompletionResponse` | `GenerateResponse` |
| `GenerateEmbeddingRequest` | `EmbedRequest` |
| `GenerateEmbeddingResponse` | `EmbedResponse` |
| `Message` | `ChatMessage` |
| `MessageRole` | `MessageRole` (same) |
| `ModelInfoRequest` | `ShowRequest` |
| `ModelInfo` | `ShowResponse` |
| `ModelsResponse` | `ListResponse` |
| `ProcessResponse` | `PsResponse` |
| `PullModelRequest` | `PullRequest` |
| `PullModelResponse` | `StatusResponse` / `StatusEvent` |
| `PushModelRequest` | `PushRequest` |
| `PushModelResponse` | `StatusResponse` / `StatusEvent` |
| `CopyModelRequest` | `CopyRequest` |
| `DeleteModelRequest` | `DeleteRequest` |
| `CreateModelRequest` | `CreateRequest` |
| `CreateModelResponse` | `StatusResponse` / `StatusEvent` |
| `Tool` | `ToolDefinition` |
| `RequestOptions` | `ModelOptions` |

## Common Pitfalls

1. **Resource-based access**: Methods are now accessed through resources (`client.chat.create()` not `client.generateChatCompletion()`).

2. **Request class names**: All request classes have been shortened (e.g., `GenerateChatCompletionRequest` → `ChatRequest`).

3. **Named parameters**: Many methods now use named parameters for requests (e.g., `request: ChatRequest(...)` instead of positional).

4. **Message constructors**: Use named constructors like `ChatMessage.user('text')` instead of `Message(role: MessageRole.user, content: 'text')`.

5. **Embedding input**: The `input` parameter in `EmbedRequest` accepts both a single string and a list of strings.

6. **Base URL**: No longer needs `/api` suffix - just use `http://localhost:11434`.

## Type-Safe Enums and Sealed Classes

v1.0.0 uses type-safe enums and sealed classes instead of raw strings/objects.

### DoneReason Enum

The `doneReason` field in response classes uses the `DoneReason` enum:

```dart
// Before (v0.x)
if (response.doneReason == 'stop') {
  print('Generation stopped');
}

// After (v1.0.0)
if (response.doneReason == DoneReason.stop) {
  print('Generation stopped');
}
```

Available values:
- `DoneReason.stop` - Generation completed naturally
- `DoneReason.length` - Generation stopped due to length limits
- `DoneReason.load` - Model is being loaded
- `DoneReason.unload` - Model is being unloaded

### ThinkValue Sealed Class

The `think` parameter uses the `ThinkValue` sealed class:

```dart
// Enable/disable thinking
final request = ChatRequest(
  model: 'qwen3:1.7b',
  messages: [ChatMessage.user('What is 15 * 7?')],
  think: ThinkEnabled(true),
);

// Or use a specific level
final request = ChatRequest(
  model: 'qwen3:1.7b',
  messages: [ChatMessage.user('What is 15 * 7?')],
  think: ThinkWithLevel(ThinkLevel.high),
);
```

Available classes:
- `ThinkEnabled(bool)` - Enable/disable thinking
- `ThinkWithLevel(ThinkLevel)` - Set thinking level (`ThinkLevel.high`, `ThinkLevel.medium`, `ThinkLevel.low`, `ThinkLevel.max`)

### ResponseFormat Sealed Class

The `format` parameter uses the `ResponseFormat` sealed class:

```dart
// JSON mode (unstructured JSON output)
final request = ChatRequest(
  model: 'llama3.2',
  messages: [ChatMessage.user('Return JSON with name and age')],
  format: JsonFormat(),
);

// Structured output with JSON schema
final request = ChatRequest(
  model: 'llama3.2',
  messages: [ChatMessage.user('Return person data')],
  format: SchemaFormat({
    'type': 'object',
    'properties': {
      'name': {'type': 'string'},
      'age': {'type': 'integer'},
    },
    'required': ['name', 'age'],
  }),
);
```

Available classes:
- `JsonFormat()` - JSON mode (unstructured JSON output)
- `SchemaFormat(Map<String, dynamic>)` - Structured output with JSON schema

### MessageRole Enum

Message roles use the `MessageRole` enum:

```dart
// Check response message role
if (response.message?.role == MessageRole.assistant) {
  print('Assistant message');
}
```

Available values:
- `MessageRole.system`
- `MessageRole.user`
- `MessageRole.assistant`
- `MessageRole.tool`
