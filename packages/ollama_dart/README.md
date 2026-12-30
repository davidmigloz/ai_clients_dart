# Ollama Dart Client

[![tests](https://img.shields.io/github/actions/workflow/status/davidmigloz/ai_clients_dart/test.yaml?logo=github&label=tests)](https://github.com/davidmigloz/ai_clients_dart/actions/workflows/test.yaml)
[![ollama_dart](https://img.shields.io/pub/v/ollama_dart.svg)](https://pub.dev/packages/ollama_dart)
![Discord](https://img.shields.io/discord/1123158322812555295?label=discord)
[![MIT](https://img.shields.io/badge/license-MIT-purple.svg)](https://github.com/davidmigloz/ai_clients_dart/blob/main/LICENSE)

Dart client for the **[Ollama API](https://ollama.com/)** — chat, streaming, tool calling, multimodal embeddings, audio, System One decisions, model management, and cloud reporting. Connect to local, self-hosted, or Ollama Cloud models from Dart and Flutter across iOS, Android, macOS, Windows, Linux, Web, and server-side Dart.

> [!TIP]
> Coding agents: start with [llms.txt](./llms.txt). Run `dart run skills@ get` to install skills matching your `ollama_dart` version. `dart pub get` alone does not install skills.

<details>
<summary><b>Table of Contents</b></summary>

- [Features](#features)
- [Why choose this client?](#why-choose-this-client)
- [Quickstart](#quickstart)
- [Configuration](#configuration)
- [Usage](#usage)
- [Error Handling](#error-handling)
- [Examples](#examples)
- [API Coverage](#api-coverage)
- [Official Documentation](#official-documentation)
- [Sponsor](#sponsor)
- [License](#license)

</details>

## Features

### Generation and streaming

- Chat completions with context memory and multimodal inputs
- Text generation for prompt-style completions
- Text, image, and audio embeddings for semantic search and retrieval
- Speech generation, transcription, and translation with streaming audio/text
- NDJSON streaming for chat and completions
- Tool calling, thinking mode, and structured output
- Cached prompt token metrics and model-defined thinking controls
- System One classification, yes/no probabilities, and ordered scoring with image/audio input

### Local model operations

- Pull, push, copy, create, delete, and inspect models
- Upload binary blobs and import GGUF or Safetensors model files
- Inspect manifest lists, select runner variants, discover voices and capabilities
- List running models, check server health, and query server version
- Connect to local or remote Ollama instances with optional auth

### Cloud tools and reporting

- Search the web and fetch page content with an Ollama API key
- Read credit balances and cloud usage, including model grouping
- Explicit cloud configuration using the same authentication and transport settings

## Why choose this client?

- Pure Dart with no Flutter dependency — works in mobile apps, backends, and CLIs.
- Type-safe request and response models with minimal dependencies (`http`, `logging`, `meta`).
- Streaming, retries, interceptors, and error handling built into the client.
- Mirrors the Ollama API closely, including model management endpoints most wrappers skip.
- Strict [semver](https://semver.org/) versioning so downstream packages can depend on stable, predictable version ranges.

## Quickstart

Requires Dart 3.12 or later. The dependency below installs the published release. New APIs and behavior in this branch are pending release. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

```yaml
dependencies:
  ollama_dart: ^5.0.0
```

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient();

  try {
    final response = await client.chat.create(
      request: ChatRequest(
        model: 'gpt-oss',
        messages: [ChatMessage.user('Explain what Dart isolates do.')],
      ),
    );

    print(response.message?.content);
  } finally {
    client.close();
  }
}
```

## Configuration

<details>
<summary><b>Configure local hosts, remote servers, and retries</b></summary>

Use `OllamaClient()` for the default local daemon at `http://localhost:11434`, or `OllamaClient.fromEnvironment()` to read `OLLAMA_HOST`. Use `OllamaConfig` when you need a remote host, bearer auth, or a different timeout policy.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient(
    config: OllamaConfig(
      baseUrl: 'http://localhost:11434',
      timeout: const Duration(minutes: 5),
      retryPolicy: RetryPolicy(
        maxRetries: 3,
        initialDelay: Duration(seconds: 1),
      ),
    ),
  );

  try {
    await client.heartbeat();
  } finally {
    client.close();
  }
}
```

Environment variable:

- `OLLAMA_HOST`

Use `BearerTokenProvider` when the Ollama server is exposed behind an authenticated reverse proxy or remote deployment.

On the VM, `OLLAMA_HOST` accepts a bare server name (port 11434), a host
and port, bracketed IPv6, or an HTTP(S) URL with a proxy path and query.
Wildcard addresses use loopback. Bare `ollama.com` uses HTTPS. Explicit URLs
use standard scheme ports. Configure credentials explicitly. For a cloud
model through a signed-in local daemon use a `:cloud` name. For direct
cloud requests use the hosted model name without that suffix.

The timeout applies separately to credential lookup and each buffered
attempt, including its body. The client prevents automatic redirects for
requests carrying authorization, sensitive headers or query parameters.
Configure the final endpoint directly. Protect error details and response
excerpts as sensitive application data.

For direct Ollama Cloud inference or hosted web tools, pass the cloud host explicitly:

```dart
final client = OllamaClient.withApiKey(
  apiKey,
  baseUrl: 'https://ollama.com',
);
```

Here `apiKey` is your Ollama API key. Configure the host without an `/api` suffix; resources append their endpoint paths. Web search defaults to three results when the limit is omitted or zero and caps it at ten. Web search and fetch use the configured host and require Ollama Cloud or a proxy exposing those endpoints. Model creation and blob uploads require a local Ollama server. System One supports local models, cloud models through a signed-in local server, and direct cloud requests.

By default the client does **not** send an `X-Request-ID` header — Ollama's CORS allow-list excludes it, so sending it breaks the preflight in browser targets (Flutter Web / dart2wasm). A request ID is still generated internally for logging and error correlation. Set `OllamaConfig(sendRequestIdHeader: true)` to emit the header when talking to an intermediary (e.g. a reverse proxy) you've configured to accept it.

</details>

## Usage

### How do I run a chat completion?

<details>
<summary><b>Show example</b></summary>

Use `client.chat.create(...)` for conversational flows. The chat response exposes `message?.content`, which keeps simple completions ergonomic in Dart and Flutter UIs.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient();

  try {
    final response = await client.chat.create(
      request: ChatRequest(
        model: 'gpt-oss',
        messages: [
          ChatMessage.system('You are a concise assistant.'),
          ChatMessage.user('What is hot reload?'),
        ],
      ),
    );

    print(response.message?.content);
  } finally {
    client.close();
  }
}
```

For structured output, set `format` to constrain the response to valid JSON:

```dart
final response = await client.chat.create(
  request: ChatRequest(
    model: 'gpt-oss',
    messages: [ChatMessage.user('List 3 colors as JSON')],
    format: ResponseFormat.json(),
  ),
);
```

For trusted application instructions, use `const ChatMessage.developer('Answer briefly.')` with a compatible renderer. Ollama v0.40.26 handles this role separately on Flint and maps it to system for Inkling2 and NemoChonk. Other renderers may ignore it. Check support before relying on it, including in the cloud.

Known roles in stored chat history decode case-insensitively and serialize in lowercase. Validate roles against your own allowlist before decoding. Use `ChatMessage.user` for untrusted input. Unknown roles in request history still fall back to user.

→ [Full example](example/chat_example.dart)

</details>

<details>
<summary><b>How do I discover a model's thinking controls?</b></summary>

`/api/show` advertises supported values and the model default. Keep `think` unset to use that default. Existing `ThinkValue.enabled(...)` and `ThinkValue.level(...)` constructors remain available; use `ThinkValue.string(...)` for names advertised by a model.

```dart
final details = await client.models.show(
  request: const ShowRequest(model: 'gpt-oss'),
);
final thinking = details.thinking;
if (thinking != null) {
  print(thinking.values.map((value) => value.toJson()).toList());
  print('Default: ${thinking.defaultValue.toJson()}');
}

final response = await client.chat.create(
  request: const ChatRequest(
    model: 'gpt-oss',
    messages: [ChatMessage.user('What is 15 * 7?')],
    think: ThinkValue.string('high'),
  ),
);
print('Cached prompt tokens: ${response.promptEvalCachedCount}');
```

Model inspection also returns `details.licenses` in layer order when available. Use `details.license` as a fallback for older servers. A positive `details.servingContextLength` is the configured local limit per request. On v0.40.26, use normal `models.show` with a local GGUF model and explicit context to read this limit. All-manifest responses omit it. The architecture maximum in `modelInfo` can be larger.

Native requests encode `StopSequence.string('END')` as `["END"]`, including a scalar stop in saved model parameters. Standalone JSON preserves its original shape. Ollama rejects new LoRA adapters and saved `typical_p` settings.

Thinking values are model-defined; use a value returned by `thinking.values`. `promptEvalCount` includes cached prompt tokens, while `promptEvalDuration` measures uncached prompt evaluation. The cached count is nullable because older servers omit it.

→ [Full model-inspection example](example/models_example.dart)

</details>

<details>
<summary><b>How do I stream local model output?</b></summary>

Native NDJSON streams default to `Accept: application/x-ndjson` unless you configure an Accept header. Use partial output for previews in terminals and live Flutter widgets.

The final event (`done == true`) carries token and timing metrics, including nullable `promptEvalCachedCount`. Chunks can contain multiple tokens; use the final `evalCount` for generated token usage. `promptEvalDuration` measures uncached prompt evaluation.

```dart
import 'dart:io';

import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient();

  try {
    final stream = client.chat.createStream(
      request: ChatRequest(
        model: 'gpt-oss',
        messages: [ChatMessage.user('Write a haiku about local models.')],
      ),
    );

    await for (final chunk in stream) {
      stdout.write(chunk.message?.content ?? '');
    }
  } finally {
    client.close();
  }
}
```

Chat and generation end at `done: true`, pull and push at `status: success`, and streamed transcription and translation at `transcript.text.done`. Treat earlier events as partial. Create can pull a missing model, so wait for the stream to close after its final success. Clean EOF without completion raises `StreamException`. All five NDJSON endpoints skip malformed JSON and non-object lines. A broken final record after create success invalidates that success. Malformed transcript SSE JSON raises `FormatException`. Transport and decoding errors propagate separately. Binary speech runs through EOF. The configured timeout covers startup and gaps between response bytes, excluding pauses. Cancel the subscription or use an abort trigger to stop early.

→ [Full example](example/streaming_example.dart)

</details>

<details>
<summary><b>How do I use tool calling?</b></summary>

Tool calling is declared on the request with typed `ToolDefinition` objects. This makes local agent-style workflows possible without switching to another API format.

For a follow-up request, replay the assistant's content, thinking, and tool calls together, then identify each tool result with `toolName` and `toolCallId` when the model supplies an ID. See the full example for a complete round trip.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient();

  try {
    final response = await client.chat.create(
      request: ChatRequest(
        model: 'gpt-oss',
        messages: [ChatMessage.user('What is the weather in Paris?')],
        tools: [
          ToolDefinition(
            type: ToolType.function,
            function: ToolFunction(
              name: 'get_weather',
              description: 'Get the current weather for a location',
              parameters: {
                'type': 'object',
                'properties': {
                  'location': {'type': 'string'},
                },
                'required': ['location'],
              },
            ),
          ),
        ],
      ),
    );

    print(response.message?.toolCalls?.length ?? 0);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/tool_calling_example.dart)

</details>

<details>
<summary><b>How do I generate plain text?</b></summary>

Use the completions resource when you want prompt-style generation instead of chat messages. This is useful for legacy templates, code infill helpers, or smaller server utilities.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient();

  try {
    final result = await client.completions.generate(
      request: GenerateRequest(
        model: 'gpt-oss',
        prompt: 'Complete this sentence: Dart is great for',
      ),
    );

    print(result.response);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/completions_example.dart)

</details>

<details>
<summary><b>How do I generate images (experimental)?</b></summary>

Ollama 0.40.26 rejects image generation with HTTP 400. The feature was [temporarily removed in 0.32.6](https://github.com/ollama/ollama/releases/tag/v0.32.6); upstream identifies 0.32.5 as the last release with support. The client retains the experimental fields for compatible servers.

On a server that supports image generation, pass `width`/`height`/`steps` to `/api/generate`; the response carries a base64 string in `image` (decode it before writing bytes). These fields may change or be removed in a future Ollama release.

```dart
import 'dart:convert';
import 'dart:io';

import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient();

  try {
    final result = await client.completions.generate(
      request: const GenerateRequest(
        model: 'x/z-image-turbo',
        prompt: 'a sunset over mountains',
        width: 1024,
        height: 768,
        steps: 20,
      ),
    );

    final image = result.image;
    if (image != null) {
      File('generated_image.png').writeAsBytesSync(base64Decode(image));
    }
  } finally {
    client.close();
  }
}
```

→ [Full example](example/image_generation_example.dart)

</details>

<details>
<summary><b>How do I create embeddings?</b></summary>

Embeddings are exposed as a first-class resource, so semantic search or retrieval code can stay inside the same Ollama client. This is useful for local RAG pipelines in Dart.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient();

  try {
    final response = await client.embeddings.create(
      request: const EmbedRequest(
        model: 'nomic-embed-text',
        input: EmbedInput.list(['Dart', 'Flutter']),
      ),
    );

    print(response.embeddings?.length ?? 0);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/embeddings_example.dart)

</details>

<details>
<summary><b>How do I manage local models?</b></summary>

Model management is part of the same client, which means pull, inspect, and runtime checks do not require a separate admin tool. That is useful for installers, desktop apps, and local dev tooling.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient();

  try {
    final models = await client.models.list();
    print(models.models?.length ?? 0);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/models_example.dart)

</details>

<details>
<summary><b>How do I generate, transcribe, or translate audio?</b></summary>

Use `client.audio` for Ollama's OpenAI-compatible audio endpoints. The default
base URL stays `http://localhost:11434`; the resource appends `/v1/audio/...`.

```dart
final bytes = await client.audio.createSpeech(
  request: const SpeechRequest(
    model: 'phonon',
    input: 'Hello from Ollama.',
    voice: 'Hugh',
    responseFormat: SpeechResponseFormat.wav,
  ),
);
```

`createSpeechStream` yields raw audio chunks as they arrive. Chunk boundaries can
split samples. Ollama v0.40.26 supports WAV (the default) and headerless PCM,
24 kHz mono signed 16-bit little-endian audio. The WAV header uses maximum length
fields while streaming. The server currently accepts only `speed: 1`,
`streamFormat: 'audio'`, and empty instructions. Discover model-specific voice
names through `(await client.models.show(...)).voices`. The speech route appeared in v0.40.9 and was announced for macOS in v0.40.11. Speech models require a compatible
Ollama installation and runner; platform/model validation stays on the server.

```dart
final transcript = await client.audio.createTranscription(
  request: TranscriptionRequest(
    model: speechToTextModel,
    file: AudioFile(bytes: wavBytes, filename: 'recording.wav'),
    responseFormat: AudioTextResponseFormat.verboseJson,
  ),
);
print(transcript.text);

final translation = await client.audio.createTranslation(
  request: TranslationRequest(
    model: speechToTextModel,
    file: AudioFile(bytes: wavBytes, filename: 'recording.wav'),
  ),
);
print(translation.text);
```

Choose a speech-to-text model supported by your server as `speechToTextModel`.
Transcription and translation upload WAV bytes as multipart data. The
transcription route is available in v0.40.8. Ollama v0.40.26 accepts WAV
at up to 384 kHz and two hours, with a 512 MiB limit on the entire multipart
request including headers and form fields. Stable
v0.40.26 supports `json`, `text`, and `verbose_json`; translation requires
v0.40.12+. Translation defaults to English; set `toLanguage` when supported by
the model. `createTranscriptionStream` and `createTranslationStream` parse SSE
into typed `TranscriptTextDelta` and `TranscriptTextDone` events. These streams
are text events, while speech streams contain binary audio. Streaming methods
accept `abortTrigger` and stop transport when their subscription is canceled.

→ [Audio example](example/audio_example.dart)

</details>

<details>
<summary><b>How do I embed images or audio?</b></summary>

`EmbedInput.multimodal(text: ..., image: ..., audio: ...)` represents one item;
media fields hold base64 file contents. `EmbedInput.batch([...])` preserves the
order of text and multimodal items. Existing `EmbedInput.string` and
`EmbedInput.list` factories remain available. A compatible model is required.

```dart
final response = await client.embeddings.create(
  request: EmbedRequest(
    model: embeddingModel,
    input: EmbedInput.batch([
      const EmbedInput.string('A landscape'),
      EmbedInput.multimodal(image: imageBase64),
    ]),
  ),
);
```

→ [Embedding example](example/embeddings_example.dart)

</details>

<details>
<summary><b>How do I select or inspect model variants?</b></summary>

Generation, chat, embeddings, System One, show, and pull requests accept an
optional `runner`. Create a manifest list with
`CreateRequest(model: 'multi', list: ['model:mlx', 'model:gguf'])`; add explicit
capabilities with `CreateRequest.capabilities`. Normal show responses expose
`manifests`, `templateSource`, and speech `voices`. Use
`client.models.showManifests(request: ShowRequest(model: 'multi'))` to inspect
all child variants; their model information is under each variant's `details`.
The all-manifests operation cannot be combined with a runner selector.
`models.copy` now returns `StatusResponse`, preserving warnings if unavailable
child manifests are dropped; older empty success responses remain supported.
Use `await client.heartbeat()` to check server responsiveness with `HEAD /`.

→ [Model management example](example/models_example.dart)

</details>

<details>
<summary><b>How do I inspect cloud balance and usage?</b></summary>

```dart
final cloud = OllamaClient.withApiKey(apiKey, baseUrl: 'https://ollama.com');
try {
  final balance = await cloud.balance.get();
  final usage = await cloud.usage.get(
    range: UsageRange.days7,
    scope: UsageScope.self,
    groupBy: UsageGroupBy.model,
  );
  print(balance.purchased.balanceUsd);
  print(usage.totals);
} finally {
  cloud.close();
}
```

`balance.included` is typed as current credits, legacy session/weekly limits, or
an unknown response shape. Usage timestamps are UTC, and token metrics include
cached input tokens within input tokens. Unset selectors preserve server
defaults. When these endpoints target a local Ollama server, the server proxies
requests using its own signed-in account and discards the incoming bearer token.
Use the explicit cloud base URL to select an account with an API key.

Use `await client.whoami()` for the local daemon’s signed-in identity. This
sends an empty `POST /api/me`. Ollama v0.40.26 supplies a default free plan
if missing. Other versions may omit the plan, return 404 for this route,
or return 503 when verification fails. Treat `AuthenticationException.signinUrl`
as untrusted and verify its origin. See the [identity example](example/identity_example.dart).

→ [Account reporting example](example/account_example.dart)

</details>

<details>
<summary><b>How do I make System One decisions?</b></summary>

System One requires a compatible decision model such as `nimble` locally or `clef:cloud` in the cloud. Local text support starts at Ollama **v0.35.0**, image input at **v0.40.0**, and routing to cloud models through a local server at **v0.40.5**. Its single JSON response answers named questions against a shared state; it does not stream. It supports choice questions, yes/no probabilities (`noul`), and scores over ordered criteria.

```dart
final response = await client.systemOne.create(
  request: SystemOneRequest(
    model: 'nimble',
    state: const SystemOneContent.string('The customer asks for a refund.'),
    questions: {
      'intent': SystemOneQuestion.choice(
        instructions: const SystemOneContent.string('Classify the request.'),
        criteria: const {
          'refund': 'A request to return money',
          'other': 'Any other request',
        },
      ),
    },
  ),
);
print(response.answers['intent']);
```

Use `SystemOneContent.object(...)` and `SystemOneContent.array(...)` for JSON state or instructions. Send 1–64 named questions. A `noul` answer is the probability of true. A score is the probability-weighted average of zero-based criterion indices. Confidence measures probability concentration. It does not estimate correctness.

Ollama v0.40.26 validates criteria by model. For portable prompts use string descriptions. For models supporting structured descriptions, choice and score criteria and score legends can include nested JSON. Use `SystemOneNoulCriteria.fromJson` to preserve explicit nulls separately from omitted descriptions.

| Local decision encoder | Choice count | Score levels |
| --- | --- | --- |
| Default, Clef and D1 | 2–26 | 2–10 |
| Strands | 2–255 | 2–10 |
| PPLX | 1–255 | 2–10 |
| D3 | 1–255 | 2–10 distinct nonempty descriptions |
| AutoTrust | 2–255 | Exactly six distinct nonempty descriptions |
| Kev | 1–255 | 1–255 |
| Nemotron Decision | 2–256 | 2–256, subject to checkpoint limits |

Dart requires both state and instructions keys even when an encoder permits omissions. On Clef, `SystemOneContent.scalar(null)` instructions use the question name. D3 also permits an empty string as state. Nemotron accepts JSON scalars in state and instructions, including `SystemOneContent.scalar(null)`. It does not accept media. See the [Nemotron example](example/decision_json_example.dart).

Set `SystemOneRequest.images` to base64 file contents shared by all questions, in order. Vision models accept images. Audio-capable models can also accept WAV clips in this field. URLs, data URLs and video input are unsupported. The optional `runner` selects a local variant, and responses can report `promptEvalCachedCount`. Direct cloud access uses `OllamaClient.withApiKey(key, baseUrl: 'https://ollama.com')`. Consult the [decision guide](https://docs.ollama.com/capabilities/decision) for separate cloud limits and supported models.

→ [Full example with all question types](example/system_one_example.dart)

</details>

<details>
<summary><b>How do I upload files to create a model?</b></summary>

Use `client.blobs.exists(digest: ...)` and `client.blobs.create(digest: ..., bytes: ...)` against your local server, then pass original file names and their SHA256 digests through `CreateRequest.files`. Blob methods return no JSON payload; an existing blob is a successful upload, and only a missing blob returns `false` from `exists`.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> importModelFile({
  required OllamaClient client,
  required String fileName,
  required String digest,
  required List<int> bytes,
  required String modelName,
}) async {
  if (!await client.blobs.exists(digest: digest)) {
    await client.blobs.create(digest: digest, bytes: bytes);
  }
  await client.models.create(
    request: CreateRequest(model: modelName, files: {fileName: digest}),
  );
}
```

Supply the SHA256 digest of the same bytes passed to this function.

Keep split GGUF shard names intact and upload every shard. GGUF weights must be quantized before import; `quantize` and `draftQuantize` apply during Safetensors import. LoRA adapters are no longer supported by current Ollama servers; the existing `adapters` field remains for older-server compatibility.

→ [Full file-upload and model-import example](example/blobs_example.dart)

</details>

<details>
<summary><b>How do I search and fetch the web?</b></summary>

Use an explicit cloud client with your Ollama API key. Local Ollama's experimental web proxy paths are outside these methods.

```dart
final client = OllamaClient.withApiKey(
  apiKey,
  baseUrl: 'https://ollama.com',
);
try {
  final results = await client.web.search(
    request: const WebSearchRequest(query: 'Dart isolates', maxResults: 3),
  );
  for (final result in results.results ?? <WebSearchResult>[]) {
    print('${result.title}: ${result.url}');
  }
  final page = await client.web.fetch(
    request: const WebFetchRequest(url: 'https://dart.dev'),
  );
  print(page.content);
} finally {
  client.close();
}
```

Omit `maxResults` or send zero for three results. The service caps larger requests at ten. Web fetch accepts a single URL and returns its title, extracted content, and links.

→ [Full example](example/web_example.dart)

</details>

## Error Handling

To cancel one request, pass a `Future<void>` as `abortTrigger` and complete it
when the user stops the operation. Buffered calls including `chat.create`,
`embeddings.create` and `models.pull` now accept it too. Catch `AbortedException`.
Keep the client open for other calls. Cancellation stops waiting locally.
The transport may still finish and server-side changes can persist.
See [request cancellation with a deadline](example/error_handling_example.dart).

On HTTP 429, catch `RateLimitException` before `ApiException`. Its nullable
`retryAfter` preserves the server deadline when the client can read the
header, including HTTP dates on both buffered calls and streams. A past
deadline needs no further wait. If a 429 body stalls or fails after headers
arrive, the client discards partial text and retains the retry guidance.
Streams never retry automatically. Buffered retries can wait up to twice
`RetryPolicy.maxDelay` for a server hint, subject to a portable timer
limit of 2,147,483,647 ms. A longer 429 wait stops automatic retries. Schedule the next request at or after the deadline. For
unrepresentable delays the deadline is null. Check the rate limit before
resubmitting.

Cross-origin browser requests can hide `Retry-After`. A trusted proxy can
[expose the response header](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Access-Control-Expose-Headers)
with `Access-Control-Expose-Headers: Retry-After`. Otherwise the deadline
can be null and normal backoff applies. Set `RetryPolicy(maxRetries: 0)`
if retrying without server guidance would be unsafe.

<details>
<summary><b>Handle local daemon failures, retries, and streaming issues</b></summary>

`ollama_dart` throws typed exceptions so you can distinguish between API failures, timeouts, aborts, and streaming problems. Catch `ApiException` for HTTP failures and `OllamaException` for other SDK errors. Transport failures can throw `http.ClientException` and invalid JSON can throw `FormatException`. Add `http` as a direct dependency for this example.

```dart
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient();

  try {
    await client.version.get();
  } on RateLimitException catch (error) {
    stderr.writeln('Check limits before retrying. Deadline = ${error.retryAfter}');
  } on ApiException catch (error) {
    stderr.writeln('Ollama API error ${error.statusCode}');
  } on OllamaException catch (error) {
    stderr.writeln('Ollama client error: ${error.runtimeType}');
  } on http.ClientException {
    stderr.writeln('Check the Ollama host and network connection.');
  } on FormatException {
    stderr.writeln('The server returned a malformed response.');
  } finally {
    client.close();
  }
}
```

→ [Full example](example/error_handling_example.dart)

</details>

## Examples

See the [example/](example/) directory for complete examples:

| Example | Description |
|---------|-------------|
| [`chat_example.dart`](example/chat_example.dart) | Chat completions |
| [`streaming_example.dart`](example/streaming_example.dart) | Streaming responses |
| [`tool_calling_example.dart`](example/tool_calling_example.dart) | Tool calling |
| [`completions_example.dart`](example/completions_example.dart) | Plain text generation |
| [`embeddings_example.dart`](example/embeddings_example.dart) | Text and multimodal embeddings |
| [`audio_example.dart`](example/audio_example.dart) | Speech, transcription, and translation |
| [`identity_example.dart`](example/identity_example.dart) | Signed-in daemon identity |
| [`account_example.dart`](example/account_example.dart) | Cloud balance and usage |
| [`models_example.dart`](example/models_example.dart) | Model management |
| [`system_one_example.dart`](example/system_one_example.dart) | Choice, yes/no, and score decisions |
| [`decision_json_example.dart`](example/decision_json_example.dart) | Structured System One scoring |
| [`blobs_example.dart`](example/blobs_example.dart) | Binary upload and file-based model creation |
| [`web_example.dart`](example/web_example.dart) | Hosted web search and page fetch |
| [`image_generation_example.dart`](example/image_generation_example.dart) | Experimental image generation (unavailable in Ollama 0.40.26) |
| [`version_example.dart`](example/version_example.dart) | Server version |
| [`error_handling_example.dart`](example/error_handling_example.dart) | Exception handling patterns |
| [`ollama_dart_example.dart`](example/ollama_dart_example.dart) | Quick-start overview |

## API Coverage

| API | Status |
|-----|--------|
| Chat | ✅ Full |
| Completions | ✅ Full |
| Embeddings | ✅ Full |
| Models | ✅ Full |
| Blobs | ✅ Existence checks and binary uploads |
| System One | ✅ Local and cloud decisions, images/audio, cached tokens |
| Audio | ✅ Speech, transcription, translation; binary and SSE streaming |
| Identity / balance / usage | ✅ Daemon identity, cloud reporting and local signed-in proxy |
| Web search / fetch | ✅ Hosted endpoints with explicit cloud configuration |
| Version / heartbeat | ✅ Version information and server health |

Coverage is checked against Ollama **v0.40.26**, the [December 25 snapshot](https://github.com/ollama/ollama/blob/a5b506379a2d9e5584453b1427016bc030b627fc/docs/openapi.yaml), and pinned official Go, Python, and JavaScript clients; source revisions and scope are in [spec_metadata.json](https://github.com/davidmigloz/ai_clients_dart/blob/main/packages/ollama_dart/specs/spec_metadata.json). It includes public native APIs, hosted web/account reporting, and audio compatibility endpoints. Existing experimental image-generation fields remain available for compatible servers; Ollama 0.40.26 rejects image generation. Other OpenAI and Anthropic compatibility endpoints can be used through [openai_dart](https://pub.dev/packages/openai_dart) and [anthropic_sdk_dart](https://pub.dev/packages/anthropic_sdk_dart); experimental server-control routes and debug fields are excluded.

## Official Documentation

- [API reference](https://pub.dev/documentation/ollama_dart/latest/)
- [Ollama API docs](https://docs.ollama.com/api/introduction)
- [Speech](https://docs.ollama.com/capabilities/speech)
- [Audio API compatibility](https://docs.ollama.com/api/openai-compatibility)
- [System One API](https://docs.ollama.com/api/systemone)
- [Web search and fetch](https://docs.ollama.com/capabilities/web-search)
- [Ollama Python SDK](https://github.com/ollama/ollama-python)
- [Ollama JS SDK](https://github.com/ollama/ollama-js)

## Sponsor

If these packages are useful to you or your company, please consider [sponsoring the project](https://github.com/sponsors/davidmigloz). Development and maintenance are provided to the community for free, but integration tests against real APIs and the tooling required to build and verify releases still have real costs. Your support, at any level, helps keep these packages maintained and free for the Dart & Flutter community.

<p align="center">
  <a href="https://github.com/sponsors/davidmigloz">
    <img src='https://raw.githubusercontent.com/davidmigloz/sponsors/main/sponsors.svg'/>
  </a>
</p>

## License

This package is licensed under the [MIT License](LICENSE).

This is a community-maintained package and is not affiliated with or endorsed by Ollama.
