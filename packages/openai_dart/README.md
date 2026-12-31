# OpenAI Dart Client

[![tests](https://img.shields.io/github/actions/workflow/status/davidmigloz/ai_clients_dart/test.yaml?logo=github&label=tests)](https://github.com/davidmigloz/ai_clients_dart/actions/workflows/test.yaml)
[![openai_dart](https://img.shields.io/pub/v/openai_dart.svg)](https://pub.dev/packages/openai_dart)
![Discord](https://img.shields.io/discord/1123158322812555295?label=discord)
[![MIT](https://img.shields.io/badge/license-MIT-purple.svg)](https://github.com/davidmigloz/ai_clients_dart/blob/main/LICENSE)

Dart and Flutter client for the **[OpenAI API](https://platform.openai.com/docs/api-reference)**. Generate text with the Responses API, stream output, call tools, and work with images, audio, and embeddings.

> [!TIP]
> Coding agents: start with [llms.txt](./llms.txt) for documentation and examples. Run `dart run skills@ get` in your project to install the skills for your installed version of `openai_dart`.

<details>
<summary><b>Table of Contents</b></summary>

- [Features](#features)
- [Why choose this client?](#why-choose-this-client)
- [Quickstart](#quickstart)
- [Configuration](#configuration)
- [Usage](#usage)
  - [Responses API](#responses-api)
  - [Other model APIs](#other-model-apis)
  - [Images and audio](#images-audio-and-video)
  - [Files, batches, and model evaluation](#files-batches-and-model-evaluation)
  - [Webhooks and safety](#webhooks-and-safety)
  - [Advanced Responses workflows](#advanced-responses-workflows)
  - [Live and Realtime](#live-and-realtime)
  - [Agents and Vaults](#agents-and-vaults)
  - [Organization administration](#organization-administration)
  - [Legacy and retiring APIs](#legacy-and-retiring-apis)
- [Error Handling](#error-handling)
- [Examples](#examples)
- [API Coverage](#api-coverage)
- [Official Documentation](#official-documentation)
- [Sponsor](#sponsor)
- [License](#license)

</details>

## Features

- Responses API: text generation, streaming, conversations, structured output, vision, and tool calling.
- Chat Completions, Decisions, embeddings, and image and audio generation.
- Built-in web search, file search, Code Interpreter, computer use, and custom tools.
- Files, batches, vector search, signed webhooks, and safety resources.
- Organization and project administration through a separate Admin client.
- Realtime and Live sessions, persistent Responses WebSockets, Agents, and Vaults.
- Pure Dart support for Dart and Flutter on mobile, desktop, web, and servers.

## Why choose this client?

- Use typed Dart requests and responses with a resource API similar to the official SDKs.
- Use the same client in Dart backends and Flutter apps, without a Flutter dependency.
- Get streaming helpers, configurable retries, interceptors, and typed exceptions.
- Rely on strict [semver](https://semver.org/) and [migration guides](MIGRATION.md) when upgrading.

## Quickstart

Requires Dart 3.12 or later and works with Dart and Flutter. Set `OPENAI_API_KEY` in your environment before running this native Dart example. For upgrades, see the [Migration Guide](MIGRATION.md).

```yaml
dependencies:
  openai_dart: ^14.0.0
```

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final response = await client.responses.create(
      const CreateResponseRequest(
        model: 'gpt-6.2-sol',
        input: ResponseInput.text('What is the capital of France?'),
      ),
    );
    print(response.outputText);
  } finally {
    client.close();
  }
}
```

Keep API keys on trusted infrastructure. For a distributed Flutter or web app, route requests through your backend.

Use `gpt-6.2-sol` for everyday requests or `gpt-6.3-astra` for more demanding
reasoning, visual design, or analysis. Use Responses for built-in tools and
direct audio or video understanding. [Current model guide](https://developers.openai.com/api/docs/guides/latest-model)

## Configuration

<details>
<summary><b>API keys, environment variables, and client lifetime</b></summary>

`OpenAIClient.fromEnvironment()` reads `OPENAI_API_KEY`, `OPENAI_BASE_URL`, `OPENAI_ORG_ID`, and `OPENAI_PROJECT_ID`. It also reads optional `OPENAI_WEBHOOK_SECRET` for local verification. Environment loading is for native Dart; use explicit configuration when environment variables are unavailable.

`OpenAIClient.withApiKey('YOUR_API_KEY')` creates a client from a supplied key. Reuse a client for multiple requests and call `close()` when finished; an injected HTTP client remains caller-owned.

</details>

<details>
<summary><b>Timeouts, retries, and custom endpoints</b></summary>

Use `OpenAIConfig` for a proxy, timeout, retry policy, or organization/project selection.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient(
    config: OpenAIConfig(
      authProvider: ApiKeyProvider('YOUR_API_KEY'),
      baseUrl: 'https://api.openai.com/v1',
      timeout: const Duration(minutes: 10),
      connectTimeout: const Duration(seconds: 30),
      retryPolicy: const RetryPolicy(maxRetries: 3),
      // organization: 'org-...',
      // project: 'proj-...',
    ),
  );

  try {
    final response = await client.responses.create(
      const CreateResponseRequest(
        model: 'gpt-5.5',
        input: ResponseInput.text('Hello!'),
      ),
    );
    print(response.outputText);
  } finally {
    client.close();
  }
}
```

For Azure, set the deployment URL and use `AzureApiKeyProvider`. See [Error Handling](#error-handling) for retry boundaries.

</details>

<a id="runtime-configuration"></a>
<details>
<summary><b>Update configuration and rotate credentials</b></summary>

Use `client.updateConfig(...)` or `client.updateAuthProvider(...)`, then acquire a fresh resource handle. Previously obtained handles keep their original configuration, including child resources, retries, streams, and WebSocket recovery. An update shares the existing HTTP pool and leaves active work running.

```dart
client.updateConfig(
  authProvider: ApiKeyProvider('NEW_API_KEY'),
  timeout: const Duration(seconds: 60),
  organization: null, // Explicit null clears this optional setting.
);
final responses = client.responses; // Uses the updated settings.
```

Omitted options retain their values; `defaultHeaders: {}` clears global headers. Header maps are copied. For credential rotation used by retained handles, supply an `AuthProvider` that returns a fresh map for each request. Providers and custom interceptors keep their application-owned state. Logging body policy follows the handle; the package logger's filtering level remains shared.

→ [Offline runtime configuration example](example/runtime_config_example.dart)

</details>

<details>
<summary><b>Imports for Realtime and retained Assistants types</b></summary>

The main import is `package:openai_dart/openai_dart.dart`. Realtime uses `package:openai_dart/openai_dart_realtime.dart`. Retained Assistants types use `package:openai_dart/openai_dart_assistants.dart`; that API shut down on August 26, 2026. See the [Responses migration guide](https://developers.openai.com/api/docs/assistants/migration).

</details>

<details>
<summary><b>How do I authenticate a service account with workload identity?</b></summary>

On native platforms supply a fresh signed JWT or OpenID Connect ID token
through a callback. For certificate authentication use
`WorkloadIdentityClient.x509` with a dedicated mutual TLS client configured
with the enrolled certificate, its private key and server verification.
Use the same client for exchange and API calls. Global, US and EU endpoints
are available for certificate authentication.

```dart
Future<void> listModels(Future<String> Function() acquireJwt) async {
  final workload = WorkloadIdentityClient(
    identityProviderId: 'provider-id',
    serviceAccountId: 'service-account-id',
    subjectToken: acquireJwt,
  );
  final client = OpenAIClient(
    config: OpenAIConfig(baseUrl: workload.baseUrl),
    httpClient: workload,
  );
  try {
    await client.models.list();
  } finally {
    client.close();
    workload.close();
  }
}
```

This transport shares one pending exchange, refreshes before expiry and
invalidates a rejected token on HTTP 401. The caller decides whether a
new operation is safe. Use it for HTTP and SSE only. Omit additional auth
providers and separate streaming transports. The application owns injected
clients. Never log assertions, keys or tokens. Configure the provider and
federation rules separately with an Admin key.

[Offline workload exchange example](example/workload_exchange_example.dart)

</details>

<a id="vertex-responses"></a>
<details>
<summary><b>How do I use Responses through Google Vertex?</b></summary>

Inject a Google token callback; your application owns credential refresh/caching.
The provider acquires a token for each HTTP attempt, including retries.

```dart
final provider = VertexProvider(
  project: 'my-google-project',
  location: 'global',
  tokenProvider: () async => googleCredentials.accessToken(),
);
final client = OpenAIClient(config: OpenAIConfig.vertex(provider: provider));
```

Use the regular `client.responses` create, retrieve, cancel, delete, input-items
and compact methods, plus `createStream` for SSE. A complete `baseUrl` on
`VertexProvider` can replace project/location for a trusted proxy. Other resources,
Responses listing/token counting and WebSockets are unsupported and fail locally.
Do not supply OpenAI auth, organization/project or custom auth headers.

The request timeout includes token acquisition and response headers; buffered HTTP
also retains its normal body timeout. After successful SSE headers, the timeout
applies to idle gaps between chunks. To stop an active stream, use an
abort trigger or cancel its subscription. Late timed-out/aborted token results
cannot dispatch a request; the application still owns cancellation of any work
inside its callback. Redirect following is disabled. Closing the client promptly aborts provider work,
including unresolved token waits, while callback-owned work remains application-owned.
Borrowed HTTP pools remain
caller-owned; a dedicated stream factory retains its normal close-on-completion
policy. Provider updates use `updateConfig(vertexProvider: replacement)` and the
same retained-resource snapshot rules described above.

The portable callback path uses no Google dependency or automatic ADC discovery.
`VertexProvider.fromEnvironment` reads Google project/location on native Dart and
still requires an injected callback. Browser/Wasm use explicit routing; endpoint
CORS, access permissions and model availability remain service-controlled.

→ [Runnable offline Vertex example](example/vertex_responses_example.dart)

</details>

<a id="regional-endpoints"></a>
<details>
<summary><b>How do I select an OpenAI regional endpoint?</b></summary>

```dart
final client = OpenAIClient(
  config: OpenAIConfig.forDataResidency(
    OpenAIDataResidency.jp,
    authProvider: ApiKeyProvider(jpProjectApiKey),
  ),
);
```

The named SDK mapping supports `global`, `us`, `eu`, `ae`, `au`, `india` and
`jp`. The India selection uses `in.api.openai.com`. Check the guide for your
project's eligibility and which models and services support regional storage
and processing. For another supported root, use
`OpenAIConfig(baseUrl: ...)`. Configure Google Vertex locations separately.

→ [Offline routing example](example/runtime_config_example.dart) · [Official data residency guide](https://developers.openai.com/api/docs/guides/data-residency)

</details>

## Usage

Start with the Responses API for a model call and its output. Expand a topic for a short example or a link to a complete workflow.

### Responses API

For stored file and image inputs, use `toResponseJson()` to inspect the
received metadata and `toJson()` to build a typed request. A stored
`FunctionResultOutputItem` exposes the result through `result`. Use
`result.toInputJson()` for writable fields and keep `toJson()` for the
received record. Avoid logging these records because they can contain file
data and tool results.

For Web Search history, replay a complete call with a known status through
`ResponseInput.items`. Provider-specific actions and results pass through.
Use `item.toJson()` to inspect partial calls without resubmitting them.
Typed MCP tool list replay requires object input schemas. Tool annotations
can be objects, null or absent.

<a id="how-do-i-create-a-response"></a>
<details>
<summary><b>How do I create a response?</b></summary>

Call `client.responses.create` with a model and input. Read the generated text with `response.outputText` and token usage with `response.usage`.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final response = await client.responses.create(
      const CreateResponseRequest(
        model: 'gpt-6.2-sol',
        input: ResponseInput.text('What is the capital of France?'),
      ),
    );
    print(response.outputText);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/responses_example.dart)

</details>

<a id="how-do-i-continue-a-conversation"></a>
<details>
<summary><b>How do I continue a conversation and limit an MCP server's tools?</b></summary>

When reading input history, inspect `ToolHistoryItem.output` for typed
file search, code interpreter, compaction and MCP records. New approval
responses can omit their ID. Check `approve` explicitly so a denial remains
distinct from a missing decision. Use `ResponseInput.items` for resubmission
so server-only attribution stays out of function calls.

Use an existing conversation ID to load its history and append a completed
turn. Pass the same reference to token counting as `conversationParam`.
Use `previousResponseId` on its own for a chain of responses.

```dart
final turn = CreateResponseRequest(
  model: 'gpt-6.2-sol',
  conversation: ConversationParam.id(conversation.id),
  input: const ResponseInput.text('Which manual applies?'),
  tools: const [
    McpTool(
      serverLabel: 'docs',
      serverUrl: 'https://docs.example.invalid/mcp',
      allowedToolsFilter: McpToolFilter(toolNames: ['lookup']),
      requireApproval: 'always',
    ),
  ],
);
final reply = await client.responses.create(turn);
```

Replace the example URL with a trusted server. For models released after
September 1, 2026, `connectorId` is deprecated. Use `serverUrl` or `tunnelId`.
Send `authorization` or
`headers` only from a secure backend. Never log the JSON. Access and tool
support depend on the model and account. A read-only annotation is a server
hint. Review calls before allowing them to run.
To require a remote call, set `toolChoice` to
`ResponseToolChoice.mcp(serverLabel: 'docs', name: 'lookup')`. For a hosted
tool use a supported type such as `ResponseToolChoice.hosted('file_search')`
with a configured file search tool. For mixed lists, set
`ResponseToolChoiceAllowedTools.mode` to `ToolChoiceMode.auto` or
`ToolChoiceMode.required`. Inspect `reply.conversation`
and `reply.completedAt` on completion. If a returned tool list, selection
or text configuration cannot be represented completely, its typed property
is null and the original remains in `reply.rawJson`.

→ [Offline conversation and filtered approval example](example/responses_conversation_example.dart)

</details>

<a id="how-do-i-stream-responses"></a>
<details>
<summary><b>How do I stream responses?</b></summary>

Use `client.responses.createStream` and `textDeltas()` to display text as it arrives. Use the typed events or `accumulate()` when you also need tool calls and response metadata; `collectText()` consumes the stream into one string.

```dart
import 'dart:io';

import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final stream = client.responses.createStream(
      const CreateResponseRequest(
        model: 'gpt-6.2-sol',
        input: ResponseInput.text('Tell me a short story.'),
      ),
    );
    await for (final text in stream.textDeltas()) {
      stdout.write(text);
    }
  } finally {
    client.close();
  }
}
```

→ [Full example](example/responses_example.dart)

</details>

<details>
<summary><b>How do I inspect raw response metadata or add provider options?</b></summary>

Read `response.statusValue` for the original status token and `response.rawJson`
to inspect the original payload. To replay returned items selected for the next
request, pass their `toJson()` results to `ResponseInput.fromOutputItems`.
Their JSON retains provider-specific fields and unfamiliar item types.

```dart
final history = ResponseInput.fromOutputItems(
  response.output.map((item) => item.toJson()).toList(),
);
```

Responses creation methods also accept `extraBody` for top-level provider
options. An extra field replaces the equivalent typed field, including when
its value is null. The resource manages the `stream` key.

A compatible host can omit `created_at` or a message `id`. Check
`response.createdAt` and `message.id` for null. Creation times retain fractional
Unix seconds when present. An omitted `output` gives
an empty list. Use `response.rawJson.containsKey('output')` to check whether
the host sent it.

If your adapter already builds and parses JSON, pass the full request map
to `createRaw` or `createStreamRaw`. Omit `stream` from the map.

```dart
final body = {'model': 'gpt-6.2-sol', 'input': 'Hello'};
final reply = await client.responses.createRaw(body);
print(reply['output']);

// For a separate streaming request
await for (final event in client.responses.createStreamRaw(body)) {
  print(event['type']);
}
```

The streaming method yields each JSON object, including inline error events.
It skips SSE blocks without data and stops at `[DONE]`. An explicit empty
`data:` field on its own fails JSON decoding with `FormatException`.
HTTP errors throw `ApiException`.
Both methods accept `beta` and `abortTrigger`. The client timeout covers a
buffered attempt, stream startup, and idle gaps between response bytes.
After successful headers, each non-empty chunk resets the timer, including
SSE comments. Pausing the subscription suspends the idle timer.

[Responses example](example/responses_example.dart)

</details>

<details>
<summary><b>How do I ask Responses about an audio clip?</b></summary>

Use a user message with GPT-6.3 Astra. Upload audio with the Files API using
`user_data` and pass its file ID, or use `InputAudioContent.bytes` for inline
audio. Inline clips use base64 data URLs.

```dart
final response = await client.responses.create(
  CreateResponseRequest(
    model: 'gpt-6.3-astra',
    input: ResponseInput.items([
      MessageItem.user([
        const InputAudioContent.file('file-audio'),
        const InputContent.text('What sounds can you hear?'),
      ]),
    ]),
  ),
);
print(response.outputText);
```

Function and custom tool results may mix text, files, images and audio.
Use `FunctionCallOutputContent([InputAudioContent.file(fileId)])` as the
output. Submit these results via HTTP or WebSocket create, input token
counts, compaction or beta WebSocket injection. Direct Conversations writes,
steering and temporary buffer references in tool results are unsupported.
Returned recordings expose the original JSON through `ReturnedInputAudioContent`.

For chunked audio over a persistent Responses WebSocket, send a
`ResponsesAudioBufferEvent.create`, then send `appendBytes` commands after each
acknowledgement. Include an `InputAudioBufferReference` in a user message on
the same lane. Acceptance consumes the buffer. Delete unused buffers explicitly
or close the connection.

See the [audio understanding example](example/responses_audio_example.dart).

</details>

<details>
<summary><b>How do I ask Responses to inspect a video?</b></summary>

For hosted reads, upload the video with the Files API and use
`InputVideoReferenceContent(ResponsesVideoReference.hosted(fileId))` in a
user message. Add `VideoReadTool(execution: VideoExecution.server)` to the
request. The service samples the video and returns its calls and results.

For a local video, use `ResponsesVideoReference.client(videoId)` with
`VideoExecution.client`. Handle each `VideoToolOutputItem` and return a
`VideoToolInputItem` with metadata, frames, or audio. For stored HTTP,
continue with `previousResponseId`, the same model and tools, and only the
new tool results. For stateless HTTP, set `store: false`, include
`Include.reasoningEncryptedContent`, and replay earlier input and output
items in order. A WebSocket continuation uses the same connection.
Use `CompactResponseRequest.tools` to configure the video tool for standalone compaction.

See the [hosted video example](example/responses_video_example.dart).

</details>

<a id="how-do-i-run-a-response-in-the-background"></a>
<details>
<summary><b>How do I run a response in the background?</b></summary>

Set `background: true` and retrieve the response by ID to check its status.
To reconnect to a stored streaming response, start with `createStream` and
save the response ID and the last processed sequence number. Call
`client.responses.retrieveStream(responseId, startingAfter: sequenceNumber)`
with the same beta selection. A resumed stream can start partway through
a message. Keep the earlier events if you need to reconstruct the full text.

→ [Offline stream retrieval example](example/resume_stream_example.dart)
For eligible models, pass `BackgroundOptions(completionWindow: BackgroundCompletionWindow.twoHours)`
or choose `eightHours` for discounted processing. These windows require a
nonstreaming HTTP request on Standard. Use `ServiceTier.defaultTier` to
select Standard explicitly.

→ [Offline example](example/responses_background_example.dart) · [Background guide](https://developers.openai.com/api/docs/guides/background)

</details>

<details>
<summary><b>How do I use persistent reasoning?</b></summary>

GPT-6.3 Astra supports persistent reasoning in beta. Enable the hosted clock
and choose the 24-hour turn deadline. Leave fixed reasoning effort unset.

```dart
final job = await client.responses.create(
  const CreateResponseRequest(
    model: 'gpt-6.3-astra',
    input: ResponseInput.text('Investigate this change and verify the result.'),
    background: true,
    reasoning: ReasoningConfig(
      experimental: ExperimentalReasoning(
        persistent: PersistentReasoning.hours24(),
      ),
    ),
    tools: [ClockTool()],
  ),
);
final latest = await client.responses.retrieve(job.id);
print(latest.status);
```

Supply `ClockTool` and `VideoReadTool` in the top-level `tools` list.
Typed history rejects those tools inside `AdditionalToolsItemParam` and
tool search results. For a top-level function, the request serializer
sends null for unset `strict` and `parameters`. Namespace members can
omit those fields. When replaying computer calls, malformed coordinates
and non-string keys raise `FormatException` during decoding.

Use `client.responses.cancel(job.id)` to stop a background job. Inspect
`ReasoningTimingOutputItem` for deadline and clock events. When the deadline
expires, the response is incomplete with reason `reasoning_deadline_exceeded`.
Repeat the reasoning settings and hosted clock on each continuation. In
stateless HTTP, request encrypted reasoning content and preserve timing items
when replaying the output. Mid-turn WebSocket steering keeps the active
deadline. Persistent reasoning excludes Conversations, input truncation, and
beta multi-agent mode.

See the [persistent reasoning example](example/responses_persistent_reasoning_example.dart)
and [OpenAI's guide](https://developers.openai.com/api/docs/guides/persistent-reasoning).

</details>

<a id="how-do-i-continue-a-conversation"></a>
<details>
<summary><b>How do I continue a conversation?</b></summary>

Pass the previous response ID with the next input. For separately managed conversation history, use `client.conversations`.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final first = await client.responses.create(
      const CreateResponseRequest(
        model: 'gpt-5.5',
        input: ResponseInput.text('My name is Alice.'),
      ),
    );
    final next = await client.responses.create(
      CreateResponseRequest(
        model: 'gpt-5.5',
        previousResponseId: first.id,
        input: const ResponseInput.text('What is my name?'),
      ),
    );
    print(next.outputText);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/responses_example.dart) · [Conversations example](example/conversations_example.dart)

</details>

<a id="how-do-i-get-structured-json-output"></a>
<details>
<summary><b>How do I get structured JSON output?</b></summary>

Set `TextConfig.format` to `JsonSchemaFormat` to request output matching your schema. Check for refusals and incomplete responses before decoding the text.

```dart
import 'dart:convert';

import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final response = await client.responses.create(
      const CreateResponseRequest(
        model: 'gpt-5.5',
        input: ResponseInput.text('Extract the name from: Alice is a doctor.'),
        text: TextConfig(
          format: JsonSchemaFormat(
            name: 'person',
            strict: true,
            schema: {
              'type': 'object',
              'properties': {
                'name': {'type': 'string'},
              },
              'required': ['name'],
              'additionalProperties': false,
            },
          ),
        ),
      ),
    );
    if (response.status == ResponseStatus.completed &&
        response.outputText.isNotEmpty) {
      print(jsonDecode(response.outputText));
    }
  } finally {
    client.close();
  }
}
```

→ [Responses example](example/responses_example.dart)

</details>

<a id="how-do-i-use-tool-calling"></a>
<details>
<summary><b>How do I use tool calling?</b></summary>

Define a function with JSON Schema parameters. Your application executes the requested function and returns its result with the original `callId`; the client does not execute tools for you.

```dart
import 'dart:convert';

import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final response = await client.responses.create(
      CreateResponseRequest(
        model: 'gpt-5.5',
        input: const ResponseInput.text(
          'Use the add tool to calculate 123 + 456.',
        ),
        tools: [
          ResponseTool.function(
            name: 'add',
            description: 'Add two numbers',
            parameters: {
              'type': 'object',
              'properties': {
                'a': {'type': 'number'},
                'b': {'type': 'number'},
              },
              'required': ['a', 'b'],
              'additionalProperties': false,
            },
          ),
        ],
      ),
    );
    final results = <Item>[];
    for (final call in response.functionCalls) {
      if (call.name != 'add') throw StateError('Unknown tool: ${call.name}');
      final args = jsonDecode(call.arguments) as Map<String, dynamic>;
      final sum = (args['a'] as num) + (args['b'] as num);
      results.add(
        FunctionCallOutputItem.string(
          callId: call.callId,
          output: sum.toString(),
        ),
      );
    }
    if (results.isNotEmpty) {
      final finalResponse = await client.responses.create(
        CreateResponseRequest(
          model: 'gpt-5.5',
          previousResponseId: response.id,
          input: ResponseInput.items(results),
        ),
      );
      print(finalResponse.outputText);
    } else {
      print(response.outputText);
    }
  } finally {
    client.close();
  }
}
```

→ [Responses example](example/responses_example.dart) · [Async tool results](example/async_tools_example.dart)

</details>

<a id="how-do-i-analyze-images"></a>
<details>
<summary><b>How do I analyze images?</b></summary>

Include text and image content in a Responses input message. Images can be supplied as a public URL, a data URL, or an uploaded file ID.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final response = await client.responses.create(
      const CreateResponseRequest(
        model: 'gpt-5.5',
        input: ResponseInput.items([
          MessageItem(
            role: MessageRole.user,
            content: [
              InputContent.text('What is in this image?'),
              InputContent.imageUrl('https://example.com/image.jpg'),
            ],
          ),
        ]),
      ),
    );
    print(response.outputText);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/responses_example.dart) · [Chat vision example](example/vision_example.dart)

</details>

<a id="how-do-i-search-the-web"></a>
<details>
<summary><b>How do I search the web?</b></summary>

Add `ResponseTool.webSearch()` to let the model search for current information. The full examples also show location hints, domain filters, sources, and image results.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final response = await client.responses.create(
      CreateResponseRequest(
        model: 'gpt-5.5',
        input: const ResponseInput.text(
          'What are the latest developments in AI?',
        ),
        tools: [ResponseTool.webSearch()],
      ),
    );
    print(response.outputText);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/web_search_example.dart) · [Search controls](example/web_search_controls_example.dart)

</details>

<a id="how-do-i-count-input-tokens"></a>
<details>
<summary><b>How do I count input tokens?</b></summary>

Use `client.responses.inputTokens.count` to estimate input size before generating a response.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final count = await client.responses.inputTokens.count(
      model: 'gpt-5.5',
      input: const ResponseInput.text('Hello, how are you?'),
    );
    print(count.inputTokens);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/input_tokens_example.dart)

</details>

<a id="which-model-ids-and-account-settings-can-i-use"></a>
<details>
<summary><b>Which model IDs and account settings can I use?</b></summary>

Model IDs are open strings, including `gpt-6.1-terra`. GPT-6 Rosalind requires trusted access for authorized internal research; an ID does not grant access. See the [model catalog](https://developers.openai.com/api/docs/models) and [API changelog](https://developers.openai.com/api/docs/changelog).

Paid usage tiers **Build, Launch, and Grow**, project service-tier permissions, and subscription API credits are managed by OpenAI. They are separate from a request's `serviceTier`. Review [rate limits](https://developers.openai.com/api/docs/guides/rate-limits) and [credit eligibility](https://developers.openai.com/api/docs/guides/chatgpt-api-credits); the client does not change account entitlements.

→ [Responses model-call example](example/responses_example.dart)

</details>

### Other model APIs

<a id="how-do-i-use-chat-completions"></a>
<details>
<summary><b>How do I use chat completions?</b></summary>

Use `client.chat.completions.create` for applications built around Chat messages. Read the first choice with `response.text`; new applications can start with the Responses examples above.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final response = await client.chat.completions.create(
      ChatCompletionCreateRequest(
        model: 'gpt-5.5',
        messages: [
          ChatMessage.system('You are a helpful assistant.'),
          ChatMessage.user('What is the capital of France?'),
        ],
      ),
    );
    print(response.text);
  } finally {
    client.close();
  }
}
```

Set `store: true` to request storage for later retrieval or `store: false`
to opt out for this request. Omission follows your project's logging settings.
Use `list` with optional model and metadata filters, `retrieve` for one
completion, and `listMessages` for the original messages and media parts.
Use `update` to change metadata and `delete` to remove a stored completion.

```dart
final chat = client.chat.completions;
final page = await chat.list(limit: 10, order: PageOrder.desc);
for (final completion in page.data) {
  final id = completion.id;
  if (id == null) continue;
  final messages = await chat.listMessages(id);
  print(messages.data.map((message) => message.role));
}
```

For free-form Chat tools, use `Tool.custom` with a
`ChatCustomToolDefinition`. Check `call.custom` before using `call.function`.
A custom call carries raw text. Validate the name and input before dispatch.
The accumulator supports indexed custom fragments on providers that emit
them. See the [offline Chat custom tool example](example/chat_custom_tool_example.dart).

→ [Full example](example/chat_example.dart)

For an OpenAI-compatible provider, pass provider-specific fields using the per-call `extraBody` argument on `create`, `createStream`, or `createStreamWithAccumulator`.

```dart
final response = await client.chat.completions.create(
  ChatCompletionCreateRequest(
    model: 'qwen3.8-flash',
    messages: [ChatMessage.user('Summarize this text...')],
  ),
  extraBody: {'enable_thinking': false},
);
```

Extra fields become top-level JSON keys. On a collision, the extra value replaces the full serialized value. The `stream` key is reserved for the SDK.

If the provider uses an unexpected type for `created`, `system_fingerprint`,
`service_tier` or `provider`, read the original value from
`completion.additionalProperties` or `event.additionalProperties`. The typed
field returns null. This also applies to stored completion `metadata` with
non-string values.

On assistant messages and streamed deltas, `annotations` contains the objects
from the provider's array. Use `rawAnnotations` for the original value,
including non-object entries. Replaying a message omits response annotations.

</details>

<a id="how-do-i-stream-chat-completions"></a>
<details>
<summary><b>How do I stream chat completions?</b></summary>

Use `client.chat.completions.createStream` with `textDeltas()` or `ChatStreamAccumulator`. Set `StreamOptions(includeUsage: true)` for final usage; the usage-only chunk can have no choices.

→ [Full example](example/streaming_example.dart)

</details>

<a id="how-do-i-classify-or-score-shared-input"></a>
<details>
<summary><b>How do I classify or score shared input?</b></summary>

Use `client.decisions.create` for typed predicate, choice, and score questions. Answers can include refusals. Shared input supports text, JSON, images, and conversation/tool history; each request accepts up to 400 questions. Use `DecisionInstructions.parts` with the `*WithInstructions` question factories for question-specific text, images, and JSON. Optional cache controls apply to shared input only; Decisions supports a `30m` TTL.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final decision = await client.decisions.create(
      DecisionRequest(
        model: 'gpt-6-luna',
        input: DecisionInput.text('The screen arrived broken.'),
        questions: [
          DecisionQuestion.predicate(
            name: 'damaged',
            instructions: 'Does the customer report a damaged item?',
          ),
        ],
      ),
    );
    for (final answer in decision.answers) {
      if (answer case PredicateDecisionAnswer(:final probability)) {
        print('Damage probability: $probability');
      } else if (answer is RefusalDecisionAnswer) {
        print('The question was refused.');
      }
    }
  } finally {
    client.close();
  }
}
```

→ [Full example](example/decisions_example.dart) · [GA inputs and caching (offline)](example/decisions_ga_example.dart) · [Image input example](example/decision_image_urls_example.dart)

</details>

<a id="how-do-i-create-embeddings"></a>
<details>
<summary><b>How do I create embeddings?</b></summary>

Use `client.embeddings.create` to generate text vectors. Set `dimensions` when you need a smaller vector.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final response = await client.embeddings.create(
      EmbeddingRequest(
        model: 'text-embedding-3-small',
        input: EmbeddingInput.text('Hello, world!'),
        dimensions: 256,
      ),
    );
    print(response.firstEmbedding);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/embeddings_example.dart)

</details>

<a id="images-audio-and-video"></a>

### Images and audio

<a id="how-do-i-generate-and-edit-images-with-gpt-image-25"></a>
<details>
<summary><b>How do I generate and edit images with GPT Image 2.6?</b></summary>

Use `client.images.generate` or `edit` with an explicit model. Use `editJson` for URL, data URL, or file-ID inputs; generation and editing also have streaming variants.

```dart
import 'dart:convert';
import 'dart:io';

import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final response = await client.images.generate(
      const ImageGenerationRequest(
        model: ImageModels.gptImage26Flare,
        prompt: 'A cute robot holding a flower',
        size: ImageSize.size1024x1024,
      ),
    );
    final image = response.data.first.b64Json;
    if (image != null) {
      await File('robot.png').writeAsBytes(base64Decode(image));
    }
  } finally {
    client.close();
  }
}
```

Set `complexity` to control planning effort independently of quality. Select `ImageOutputFormat.gif` with optional `frameCount` and `frameDurationMs`, or `ImageOutputFormat.svg` with optional `SvgOptions` if your project can select an SVG author. Read author token counts from `response.svgUsage`.

Standalone GIF and SVG requests use buffered output. The general image guide describes SVG generation only. For SVG edits with an eligible model and project, follow the endpoint reference as implemented by the official SDKs. With a Responses GIF tool, lifecycle events can still stream without partial frames. [Image edit reference](https://developers.openai.com/api/reference/resources/images/methods/edit)

GPT Image 1 retired on October 23, 2026. `gpt-image-1.5`, `gpt-image-1.5-2025-12-16`, `gpt-image-1-mini` and `chatgpt-image-latest` retired on December 1, 2026. `gpt-image-2` and `gpt-image-2-2026-04-21` retire on February 10, 2027. Use GPT Image 2.6 Sunburst or Flare. [Deprecation schedule](https://developers.openai.com/api/docs/deprecations)

→ [Full example](example/images_example.dart) · [Model selection](example/image_model_selection_example.dart)

Set `moderation: ImageModerationLevel.auto` on GPT Image edits for
standard filtering. Read the actual model ID from `response.model` or from
the completed image stream event when the server reports it.

</details>

<a id="how-do-i-guide-an-image-edit-with-markup"></a>
<details>
<summary><b>How do I guide an image edit with markup?</b></summary>

Set `ImageEditRequest.markup` to PNG bytes for multipart uploads, or `ImageEditJsonRequest.markup` to an `ImageReference` for JSON edits. The overlay must include transparent pixels and match the first input image's dimensions after orientation. Markup and `mask` are mutually exclusive; the service validates image contents and model support.

Pass a stable, privacy-preserving `safetyIdentifier` of at most 128 characters on each image request. A nonempty identifier takes precedence over deprecated `user`; omission, null, or an empty string leaves that fallback to the service. Ordinary responses and completed image events expose the effective identifier.

Responses image-tool calls retain `ImageGenerationCallStatus.failed`/`.generating` and optional `error.moderationDetails`, including the stage and public categories. Use supported explicit image models; `gpt-image-1` shut down October 23, 2026.

When stored edits are enabled, eligible first edits on `gpt-image-2.6-sunburst`
and edits with a previous request ID are saved by default.
For eligible JSON edits, set `store: true`, then pass the returned
`ImageResponse.requestId` to `ImageEditJsonRequest(previousRequestId: id,
prompt: 'Brighten the sky')`. Omit images to reuse the saved inputs.
The ID comes from the HTTP `x-request-id` header on buffered calls. A browser
proxy must expose that header. Your organization needs stored-edit access. Use IDs in the same project. IDs expire
30 days after the first saved edit. Set `store: false` to opt out. With Zero
Data Retention, supply images on every request because storage and previous
IDs are ignored.

If `GeneratedImage.encryptedEditState` is present, preserve the original
image and state together. Send that image first and pass its state unchanged
as `encryptedEditState` on a JSON or multipart edit. Keep the opaque state
private. For multipart edits pass up to fifteen more `ImageEditFile` values
in `additionalImages`. The primary image always goes first. The streaming completion schema does not promise a state field.

→ [Offline continuation, markup and safety-identifier example](example/image_markup_example.dart)

</details>

<a id="how-do-i-use-audio"></a>
<details>
<summary><b>How do I use audio?</b></summary>

Use `client.audio.speech.create` for speech bytes, `createWithResponse` for buffered audio with HTTP status and headers, `createByteStream` for audio chunks, and `createStream` for typed speech events. Read `SpeechResponse.contentType` for the server’s media type, including parameters. Transcription and translation are available through `client.audio.transcriptions` and `client.audio.translations`.

```dart
import 'dart:io';

import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final bytes = await client.audio.speech.create(
      const SpeechRequest(
        model: 'gpt-4o-mini-tts',
        input: 'Hello! How are you today?',
        voice: SpeechVoice.marin,
        responseFormat: SpeechResponseFormat.mp3,
      ),
    );
    await File('speech.mp3').writeAsBytes(bytes);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/audio_example.dart) · [Streaming speech](example/speech_streaming_example.dart) · [Transcription and translation](example/existing_audio_example.dart)

</details>

<a id="how-do-i-generate-replay-and-stream-chat-audio"></a>
<details>
<summary><b>How do I generate, replay, and stream Chat audio?</b></summary>

Request Chat audio through `client.chat.completions` and choose a built-in or custom voice. Replay the returned audio ID in later messages; accumulate streamed audio before decoding it.

→ [Full example](example/chat_audio_example.dart)

</details>

<a id="how-do-i-manage-voice-consent-recordings"></a>
<details>
<summary><b>How do I manage voice consent recordings?</b></summary>

Use `client.audio.voiceConsents` to upload and manage consent recordings before creating custom voices.

→ [Full example](example/voice_consents_example.dart)

</details>

<a id="how-do-i-create-a-custom-voice"></a>
<details>
<summary><b>How do I create a custom voice?</b></summary>

Create a saved voice with `PromptVoiceCreateRequest(name: ..., prompt: ...)`, then select its ID with `LiveVoice.custom(id: voice.id)` at Live startup. Prompt voices work only in Live. Delete a saved voice explicitly with `client.audio.voices.delete(voice.id)`.

For a recording-based voice, keep using `CustomVoiceCreateRequest` with a consent ID and audio sample. Prompt requests default to JSON; set `encoding: VoiceCreateEncoding.multipart` when needed.

→ [Prompt create/use/delete example](example/prompt_voices_example.dart) · [Consented sample example](example/voices_example.dart)

</details>

### Files, batches, and model evaluation

<a id="how-do-i-upload-and-wait-for-vector-store-files"></a>
<details>
<summary><b>How do I upload and wait for vector store files?</b></summary>

Use `client.vectorStores.files.uploadAndPoll` for one file. For a batch,
supply named records containing filenames and byte lists. Existing IDs
come first, followed by newly uploaded files in input order.

```dart
final batch = await client.vectorStores.fileBatches.uploadAndPoll(
  storeId,
  files: [(filename: 'notes.txt', bytes: bytes)],
  maxConcurrency: 3,
  maxWait: const Duration(minutes: 2),
);
print(batch.fileCounts.failed);
```

Check the returned status and counts. Keep byte buffers unchanged during
upload. A timeout limits polling after attachment. It skips new reads and
allows in-flight reads to finish. Already uploaded files remain available
if another upload fails. Use `createAndPoll` for existing file IDs.

→ [Offline search example](example/vector_stores_example.dart)

</details>

<a id="how-do-i-search-vector-stores"></a>
<details>
<summary><b>How do I search vector stores?</b></summary>

Use `client.vectorStores` for direct semantic search or provide the store
ID to the Responses file search tool. For existing file IDs, call
`fileBatches.create` with a `CreateVectorStoreFileBatchRequest`. Use
`.files(...)` on the request constructor to configure files individually.
Pass up to 2,000 files per batch. Bound the wait with `abortTrigger: Future<void>.delayed(const Duration(minutes: 5))`. The client checks server polling hints unless you pass `pollInterval`. Inspect
`fileCounts.failed` even after a terminal status.

```dart
final matches = await client.vectorStores.search(
  storeId,
  VectorStoreSearchRequest(query: 'delivery', maxNumResults: 5),
);
for (final match in matches.data) {
  print(match.filename);
}
```

Read parsed text with `files.content` and replace attributes using
`files.update`. Search results and parsed content expose `nextPage`
when returned. The current API declares no continuation parameter on
these two methods. For store and file lists pass `lastId` to `after`.

→ [Offline search example](example/vector_stores_example.dart)

</details>

<a id="how-do-i-manage-files"></a>
<details>
<summary><b>How do I manage files?</b></summary>

Use `client.files` to upload, list, retrieve, and delete files. Use `client.uploads` for large multipart uploads.

```dart
import 'dart:io';

import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final file = await client.files.upload(
      bytes: await File('records.jsonl').readAsBytes(),
      filename: 'records.jsonl',
      purpose: FilePurpose.userData,
      expiresAfter: FileExpirationAfter(seconds: 86400),
    );
    print(file.id);
  } finally {
    client.close();
  }
}
```

For binary files use `await client.files.content(id)`. For text use
`retrieveContent`. Both buffer the whole file. The `bytes` key must be present. Its value
can be null when the size is unknown. Use `waitForProcessing` when a backend reports processing status,
then check the returned status for failure or deletion. Pass a list page's
`lastId` to `after` if `hasMore == true`. Files and completed uploads
accept a creation-relative expiration from one hour to thirty days.

For a byte stream, pass a `CreateUploadRequest` with the exact size to
`client.uploads.uploadFileChunked(request, data: stream)`. The helper
uploads up to 64 MiB per part in sequence. It attempts cancellation if
the source or a part fails. Use a stream that starts on subscription.
Apply a timeout to the source if it can stall. Use the individual
create, addPart and complete methods when you need the pending upload ID.

→ [Full example](example/files_example.dart) · [Large uploads](example/uploads_example.dart)

</details>

<a id="how-do-i-use-batch-processing"></a>
<details>
<summary><b>How do I use batch processing?</b></summary>

Upload a JSONL file with `FilePurpose.batch`, then submit its ID to
`client.batches.create`. Set `CreateBatchRequest.outputExpiresAfter` to
`FileExpirationAfter(seconds: 86400)` to retain each output or error file
for one day from its creation. This setting leaves the input file unchanged.

Use `client.batches.retrieve(id)` to check `batch.statusValue` and the output
file ID. When available, `batch.model` identifies the processing model.
`batch.usage` includes input, cached, output, reasoning and total token counts.
Older jobs can omit usage. Use `batch.additionalProperties` to inspect
unrecognized fields from compatible providers.

→ [Full example](example/batches_example.dart)

</details>

<a id="how-do-i-fine-tune-a-model"></a>
<details>
<summary><b>How do I fine-tune a model?</b></summary>

OpenAI shut down self-serve fine-tuning on December 15, 2026. Job history,
checkpoint permissions, standalone graders and training limits return HTTP 410.
Existing permissions remain in effect. Use `client.models.list()` to find
accessible models. You can run inference until the base model shuts down.
The job methods on `client.fineTuning` remain available for compatible backends.
[Service changes](https://developers.openai.com/api/docs/deprecations#update-to-openais-self-serve-fine-tuning)

→ [Historical example](example/fine_tuning_example.dart)

</details>

### Webhooks and safety

<a id="how-do-i-receive-signed-webhooks"></a>
<details>
<summary><b>How do I receive signed webhooks?</b></summary>

Verify the original request bytes and headers with `WebhookVerifier.unwrapBytes` before reading an event. `WebhookVerifier.fromEnvironment()` reads `OPENAI_WEBHOOK_SECRET` without an API key; handle invalid signatures, acknowledge receipt, and deduplicate deliveries in your receiver.

→ [Full example](example/webhooks_example.dart)

Environment notifications are typed for `agent.environment.ready`, `failed`, `suspended` and `expired`. Subscribe with the corresponding `WebhookEventType.agentEnvironment*` choices, verify the original delivery bytes, and retrieve the environment using the typed payload’s `id`. Ready/failed concern prewarm setup; suspended may resume from a snapshot, while expired cannot. Receivers own acknowledgment and deduplication.

→ [Offline environment notification example](example/agent_environment_webhooks_example.dart)

</details>

<a id="how-do-i-manage-webhook-endpoints"></a>
<details>
<summary><b>How do I manage webhook endpoints?</b></summary>

Use `client.webhooks` to create, list, update, delete, rotate, and test project endpoints, and `client.webhooks.eventTypes.list()` to discover webhook event types. Save signing secrets returned by creation or rotation securely; `test` sends a real delivery.

→ [Full example](example/webhook_endpoints_example.dart)

</details>

<a id="how-do-i-moderate-content"></a>
<details>
<summary><b>How do I moderate content?</b></summary>

Use `client.moderations.create` to check text against content policies.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final result = await client.moderations.create(
      ModerationRequest(input: ModerationInput.text('Check this text')),
    );
    print(result.results.first.flagged);
  } finally {
    client.close();
  }
}
```

→ [Full example](example/moderation_example.dart)

Organizations approved for OpenAI's [image classifier](https://developers.openai.com/api/docs/guides/csam-classifier)
can use `client.moderations.classifyImage(imageUrl)` with one still image URL
or base64 image data URL from their approved workflow. Read the overall flag
and the category maps from the response's `result`. Missing categories stay
absent, and the maps preserve additional category keys returned by the API.

→ [Offline classifier example](example/image_classifier_example.dart)

</details>

<a id="how-do-i-investigate-verified-safety-notifications"></a>
<details>
<summary><b>How do I investigate verified safety notifications?</b></summary>

Use `client.safety.alerts` for project alerts and `client.safety.cases` for organization cases. Retrieve IDs from verified notices using credentials for the correct scope.

→ [Full example](example/safety_example.dart) · [Full example](example/safety_explanations_example.dart)

</details>

<a id="how-do-i-inspect-monitoring-failures"></a>
<details>
<summary><b>How do I inspect monitoring failures?</b></summary>

Inspect typed monitoring details on HTTP exceptions, failed Responses, and WebSocket errors. These details describe the failure; they do not automatically resume work or execute suggested actions.

→ [Full example](example/monitoring_errors_example.dart)

</details>

<a id="how-do-i-check-content-provenance"></a>
<details>
<summary><b>How do I check content provenance?</b></summary>

Use `client.contentProvenanceChecks.create` to inspect an image or audio file for C2PA and SynthID signals. Dispatch on the returned result type.

→ [Full example](example/content_provenance_checks_example.dart)

</details>

### Advanced Responses workflows

<a id="how-do-i-use-persistent-responses-websockets"></a>
<details>
<summary><b>How do I use persistent Responses WebSockets?</b></summary>

Use `client.responses.connect()` for persistent requests. Add an opt-in session to route parallel lanes and collect final responses within explicit local budgets. Browser connections require an authenticated backend proxy because WebSockets cannot send API-key headers.

```dart
final connection = await client.responses.connect();
final session = ResponsesWebSocketSession(
  connection,
  limits: const ResponsesWebSocketLimits(
    maxLanes: 4,
    maxEventsPerLane: 1024,
    maxEvents: 2048,
    maxBytesPerLane: 4 * 1024 * 1024,
    maxBytes: 8 * 1024 * 1024,
    maxResponseBytes: 8 * 1024 * 1024,
  ),
);
try {
  final planner = session.lane('planner');
  planner.create(const CreateResponseRequest(
    model: 'gpt-6-sol',
    input: ResponseInput.text('Prepare the planner context.'),
  ), generate: false);
  final warmup = await planner.getFinalResponse();
  planner.create(CreateResponseRequest(
    model: 'gpt-6-sol',
    previousResponseId: warmup.id,
    input: const ResponseInput.text('Draft a short plan.'),
  ));
  final response = await planner.getFinalResponse();
  print(response.outputText);
} finally {
  await session.close(); // Detaches the helper.
  await connection.close();
}
```

`streamId` routes a lane; `previousResponseId` selects conversation history. `getFinalResponse()` also returns failed/incomplete responses, so inspect `status`. Use `lane.receive()` for individual events. Cancel a wait with `abortTrigger` and resume on the same lane; `lane.close()` releases its retained state. Detached IDs remain reserved on that connection. Session helpers currently require recovery to be disabled.

To change output format mid-session, include `ConfigurationUpdateItem(text: ConfigurationUpdateText(format: JsonSchemaFormat(...)))` in the next request's input. Use `const ConfigurationUpdateText.plainText()` to reset; omitting `text` leaves it alone. JSON object mode and explicit null updates are unsupported.

→ [Offline session example](example/responses_websocket_session_example.dart): manual tool continuation, fork barrier, and compacted-history replay. [Low-level example](example/responses_websocket_example.dart) retains direct connection use.

</details>

<a id="how-do-i-steer-a-running-responses-request"></a>
<details>
<summary><b>How do I steer a running Responses request?</b></summary>

Use the steering controls to submit input during an active response. Respect pending continuation state so accepted input and completed tool results are not sent twice.

→ [Full example](example/responses_steering_example.dart)

</details>

<a id="how-do-i-recover-a-responses-websocket"></a>
<details>
<summary><b>How do I recover a Responses WebSocket?</b></summary>

Opt into connection recovery and handle queued or unsent requests explicitly. Recovery reconnects the transport without automatically replaying frames already sent to the server.

→ [Full example](example/responses_recovery_example.dart)

</details>

<a id="how-do-i-use-async-function-and-custom-tools"></a>
<details>
<summary><b>How do I use async function and custom tools?</b></summary>

Declare async tools and return results with their original call IDs. Continue from the latest response ID when concurrent jobs complete. Use `ResponseToolChoice.custom(name: 'my_tool')` to select a declared custom tool.

→ [Full example](example/async_tools_example.dart)

</details>

<a id="how-do-i-return-client-discovered-tools"></a>
<details>
<summary><b>How do I return client-discovered tools?</b></summary>

Return complete discovered function or custom-tool definitions with the original tool-search call ID. The example shows discovery and continuation without executing the tools.

→ [Full example](example/tool_search_example.dart)

</details>

<a id="how-do-i-filter-web-search-and-inspect-image-results"></a>
<details>
<summary><b>How do I filter web search and inspect image results?</b></summary>

Configure domain and content-type filters on `ResponseTool.webSearch` and request sources or image results. Search output is available through both ordinary Responses and streamed events.

→ [Full example](example/web_search_controls_example.dart)

</details>

<a id="how-do-i-replay-reasoning-across-tool-calls"></a>
<details>
<summary><b>How do I replay reasoning across tool calls?</b></summary>

Convert completed reasoning output with `ReasoningItem.toInput()` and keep it in the original history order. For a reasoning/function-call turn:

```dart
final history = <Item>[...previousInput];
for (final item in response.output) {
  history.add(switch (item) {
    final ReasoningItem reasoning => reasoning.toInput(),
    final FunctionCallOutputItemResponse call => call.toFunctionCallItem(),
    _ => throw StateError('Handle this output kind before replaying it.'),
  });
}
// After your application executes the requested tool:
history.add(FunctionCallOutputItem.string(
  callId: callId,
  output: toolResult,
));
final next = await client.responses.create(CreateResponseRequest(
  model: model,
  input: ResponseInput.items(history),
));
```

`ReasoningInputItem` also supports direct construction and `Item.fromJson()`, with required `id` and `summary`. It keeps plaintext content, summaries, opaque encrypted state, status and beta agent metadata separate from assistant text. Use finalized streaming items; an added item's encrypted state may be unfinished.

Provider support differs: [DeepSeek](https://api-docs.deepseek.com/guides/responses_api/) supports plaintext reasoning input but does not support summaries or encrypted reasoning. Raw `ResponseInput.fromOutputItems(...)` remains available for provider-specific shapes. This helper preserves returned data; it does not generate or interpret reasoning.

→ [Offline example](example/reasoning_replay_example.dart)

</details>

<a id="how-do-i-change-reasoning-effort-during-a-conversation"></a>
<details>
<summary><b>How do I change reasoning effort during a conversation?</b></summary>

On supported models, change tool availability with an input item. Preserve
the original tool list and earlier input for prompt caching.

```dart
final update = ConfigurationUpdateItem(
  tools: ConfigurationToolUpdate.incremental(
    add: [ConfigurationToolEntry.definition(ApplyPatchTool())],
    remove: [ConfigurationToolRef.function('lookup')],
  ),
);
```

Use `ConfigurationToolUpdate.replace([])` to clear the active set.
Restore a previous definition with `ConfigurationToolEntry.reference`.
Use references for methods of an existing MCP server. Give a reconfigured
server a new label. Treat tool definitions as private. For a returned
`ApplyPatchOutputItem`, review the operation, path and diff in your app
and report the decision with `ApplyPatchItem.result`. The client does
not apply file changes.

Insert a `ConfigurationUpdateItem` before the next user input to change subsequent reasoning effort while preserving the request-level baseline. The full example covers replay and the supported compaction boundaries.

→ [Full example](example/configuration_updates_example.dart)

</details>

<a id="how-do-i-prewarm-the-prompt-cache-and-inspect-diagnostics"></a>
<details>
<summary><b>How do I prewarm the prompt cache and inspect diagnostics?</b></summary>

Use `ResponsePromptCacheOptionsParam` for Responses prewarming, TTL, and comparison diagnostics. Chat uses the narrower `PromptCacheOptionsParam`; returned usage counters report actual cached tokens.

Use `ResponsePromptCacheTtl.hours12` to request 12-hour retention in Responses creation, or set `PromptCacheBreakpointConfig(ttl: PromptCacheBreakpointTtl.hours12)` on a content part. Omit the breakpoint TTL to inherit the request. Chat Completions and Responses compaction use the 30-minute `PromptCacheTtl`; Decisions has separate controls.

Read `response.toolUsage` separately from `response.usage` for hosted image-generation tokens and billable web searches. Missing tool usage or cached counts mean unknown, not zero.

→ [Full example](example/prompt_cache_example.dart) · [Breakpoint TTLs and tool usage (offline)](example/responses_cache_usage_example.dart)

</details>

<a id="how-do-i-configure-an-execution-container"></a>
<details>
<summary><b>How do I configure an execution container?</b></summary>

Use `client.containers` to create a container with a memory tier and network policy, then pass its ID to Code Interpreter. See the [migration guide](MIGRATION.md#19-container-configuration-corrections) for v11 configuration changes.

→ [Full example](example/containers_example.dart)

</details>

<a id="how-do-i-configure-hosted-shell-and-return-local-results"></a>
<details>
<summary><b>How do I configure hosted shell and return local results?</b></summary>

Use the current Responses `shell` tool with a hosted container or an application-managed local environment. The legacy `local_shell` tool was retired with `codex-mini-latest`.

→ [Full example](example/shell_tools_example.dart)

</details>

<a id="how-do-i-observe-compaction-progress"></a>
<details>
<summary><b>How do I observe compaction progress?</b></summary>

Watch typed compaction events in the Responses stream. Progress events are nonterminal; preserve the complete returned compacted output for continuation. The standalone `CompactResponseRequest` can carry
reasoning settings, tool definitions such as `VideoReadTool`, and a safety
identifier. Read the reported service tier from the compaction result.

Set `image: ImageOptions(contextCompression: ImageContextCompression.enabled)` on `CreateResponseRequest` or `CompactResponseRequest` to require image context compression. Read the effective policy from the result's `image?.contextCompression`.

→ [Full example](example/compaction_progress_example.dart)

</details>

<a id="how-do-i-select-and-inspect-an-access-program"></a>
<details>
<summary><b>How do I select and inspect an access program?</b></summary>

Set access-program options explicitly when your account is eligible, and inspect the effective program returned by the service. Selection does not provision access or change account eligibility.

→ [Full example](example/access_programs_example.dart)

</details>

<a id="how-do-i-inject-multi-agent-tool-results"></a>
<details>
<summary><b>How do I inject multi-agent tool results?</b></summary>

Use beta multi-agent injection to return tool results to the owning agent. Track acknowledgments and uncommitted results explicitly rather than rerunning tools after uncertain delivery.

→ [Full example](example/responses_injection_example.dart)

</details>

### Live and Realtime

Live context accepts clock and reasoning history through
`LiveInputTimingItem`. Use `LiveInputWebSearchTool.imageSettings` to
inspect image settings and `LiveInputWebSearchToolCall.results` to read
search results. Compact lifecycle snapshots expose `toolUsage`, `image`
and `inputTransformations` when supplied. Check the corresponding
`hasToolUsage`, `hasImage` and `hasInputTransformations` before using them.

<a id="how-do-i-use-the-realtime-api"></a>
<details>
<summary><b>How do I use the Realtime API?</b></summary>

To replay received events, use `event.toJson()`. It preserves the received
audio and text event names. Check optional rate-limit counters, partial
function names and transcription error details for null. A tool needs its
full definition before it can be used in a request.

For transcription, open `client.realtime.connect(intent: 'transcription')`.
Use `connection.updateTranscriptionSession` with a
`RealtimeTranscriptionSessionCreateRequest`. The current WebSocket API
requires `session.update` with `session.type` set to `transcription` and
rejects the historical flat `transcription_session.update`. Set the model in
`session.audio.input.transcription`. With `gpt-live-transcribe`, pass
`clearTurnDetection: true` to `RealtimeAudioConfigInput` to send an explicit
null `turn_detection`.

Import `openai_dart_realtime.dart` for Realtime WebSocket and WebRTC sessions with audio events. Use `client.realtimeSessions` for ephemeral client secrets and WebRTC calls; your application owns capture, playback, and peer-connection setup.

Use `client.realtimeSessions.calls.createWithResponse(request)` for the
SDP answer and the call ID from the Location header. On transports that
hide this header, `callId` is null. The existing `create` returns the SDP
string. For raw SDP, configure a separate client with the ephemeral
credential and call `calls.createSdp(offer)`. Keep permanent credentials
on your server. Treat SDP, session secrets and MCP credentials as private.


```dart
import 'dart:io';

import 'package:openai_dart/openai_dart_realtime.dart' as realtime;

import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final session = await client.realtime.connect(model: 'gpt-realtime-2.1');
    try {
      session.sendUserMessage('Say hello.', createResponse: false);
      session.createResponse(outputModalities: ['text']);
      await for (final event in session.events) {
        if (event is realtime.ResponseTextDeltaEvent) {
          stdout.write(event.delta);
        } else if (event is realtime.ResponseDoneEvent) {
          break;
        } else if (event is realtime.ErrorEvent) {
          throw StateError('Realtime returned an error.');
        }
      }
    } finally {
      await session.close();
    }
  } finally {
    client.close();
  }
}
```

Listen for `ConversationItemDoneEvent` when an item is final. To fetch its
audio, call `connection.retrieveItem(itemId)` and handle
`ConversationItemRetrievedEvent`. Target an out-of-band response with
`connection.cancelResponse(responseId: id)`. WebRTC and SIP clients can
then send `OutputAudioBufferClearCommand().toJson()` over their control
channel. WebSocket applications manage their own playback.

Use the typed MCP discovery, progress and argument events to track remote
tools. DTMF applies to SIP. Keep audio, keypad events, argument text and
historical session secrets out of logs.

→ [Full example](example/realtime_example.dart) · [Decode MCP fragments offline](example/realtime_notifications_example.dart)

</details>

<a id="how-do-i-select-realtime-response-input-and-noise-strength"></a>
<details>
<summary><b>How do I select Realtime response input and noise strength?</b></summary>

Pass `RealtimeResponseInputItem` values to `connection.createResponse(input: ...)` to reference existing items or supply typed message/function-call history. Setting `input` creates a context for that response; `input: []` clears its context. References use existing server item IDs. Set `conversation: 'none'` to keep the response output out of the default conversation.

Set `AudioInputNoiseReduction.strength` between 0 and 1. Omit strength on an update to preserve the current value; clearing the wrapper's noise reduction disables filtering. Use `RealtimeAudioConfigOutput.voiceSelection` for an audio-sample custom voice, or keep `voice` for a named voice. Prompt-generated custom voices support Live only.

→ [Offline response input example](example/realtime_input_example.dart)

</details>

<a id="how-do-i-stream-realtime-translation"></a>
<details>
<summary><b>How do I stream Realtime translation?</b></summary>

Use `client.realtime.connectTranslation(model: 'gpt-realtime-translate')` and consume typed source/output transcript and audio events. Translation runs continuously from raw 24 kHz PCM16 mono input; configure language, source transcription and noise reduction with `RealtimeTranslationSessionUpdateRequest`. Request `closeSession()` and keep reading through `RealtimeTranslationSessionClosedEvent` before local cleanup.

Create scoped credentials with `client.realtimeSessions.translations.createClientSecret(...)`. Native/server WebSockets can use them; browsers use WebRTC or an authenticated backend proxy because browser WebSockets cannot set authentication headers. Your application owns audio capture and playback.

→ [Offline translation example](example/realtime_translation_example.dart)

</details>

<a id="which-audio-models-need-migration"></a>
<details>
<summary><b>Which audio models need migration?</b></summary>

The announced audio shutdowns require choosing the replacement workflow as well as a model:

| Shutdown | Existing family or endpoint | Replacement |
| --- | --- | --- |
| January 6, 2027 | `tts-1`, `tts-1-hd`, `gpt-4o-mini-tts` | Realtime speech generation with `gpt-realtime-2.1-mini` |
| January 20, 2027 | Legacy Realtime and audio families | `gpt-realtime-2.1` / `gpt-realtime-2.1-mini`, or Chat audio with `gpt-audio-1.5` |
| February 26, 2027 | Legacy Whisper/transcribe families; `/audio/translations` | `gpt-transcribe` / `gpt-live-transcribe`, or Realtime translation |

See the [official deprecation schedule](https://developers.openai.com/api/docs/deprecations) for affected snapshots and route-specific migration guidance. Realtime beta was already removed on May 12, 2026; its retained codecs are for compatibility, and new sessions use GA. Model identifiers remain open strings.

→ [Realtime connection example](example/realtime_example.dart)

</details>

<a id="how-do-i-recover-live-and-realtime-websockets"></a>
<details>
<summary><b>How do I recover Live and Realtime WebSockets?</b></summary>

Enable `LiveReconnectOptions` or `RealtimeReconnectOptions` explicitly. Both default to rejecting sends during recovery; set `maxQueueBytes` to retain new, never-attempted frames. After reconnecting, restore application state and call `connection.flushPending()`, or retrieve frames with `connection.takePending()`.

Live primary and fork connections require a fresh explicit `start(...)` acknowledgment before pending work can flush. Realtime and Translation configuration, history, and audio are never restored automatically. Finalize only while the session is connected. Attempted writes are never replayed; inspect `connection.recovery!.done` for the final unsent report.

Browser WebSockets reject custom headers. Use WebRTC or an authenticated backend proxy.

→ [Local example, no API charges](example/websocket_recovery_example.dart)

</details>

<a id="how-do-i-signal-live-sessions-and-control-calls"></a>
<details>
<summary><b>How do I signal Live sessions and control calls?</b></summary>

Use `client.live` for WebRTC/SIP signaling, explicit call controls, and recordings. The full example also handles verified incoming-call notices.

→ [Full example](example/live_http_example.dart)

</details>

<a id="how-do-i-use-primary-and-sideband-live-websockets"></a>
<details>
<summary><b>How do I use primary and sideband Live WebSockets?</b></summary>

Connect primary or sideband Live WebSockets to observe typed events and control a session. Your application handles media and tool delegation, and awaits graceful finalization.

→ [Full example](example/live_websocket_example.dart)

</details>

<details>
<summary><b>How do I give a Live Responses session MCP tools?</b></summary>

Set `LiveResponsesDelegationParam.responses.tools` to `LiveMCPTool` values. Use `allowedCallers` to select direct or programmatic calls and `requireApproval` to require approval by default or by tool filter. Supply MCP credentials on startup or update. Received session snapshots omit `authorization` and `headers`.

At startup, `LiveSpeechEagerness.low` gives the caller more time to speak.
The default is medium. High can interrupt someone who pauses. Set
`LiveInitialSessionAudioOutputParam.gainDb` between −12 and +12 dB before
recording and encoding. The default is 0. Voice, gain and eagerness are
fixed at startup. Set `includeInputAudio: true` on Responses delegation
settings only when an audio-capable backend should receive the latest
user recording alongside its transcript. It defaults to false.

For GPT-Live-1.2 camera input, include audio and a video media section
with H.264 enabled in the initial WebRTC offer. Add a sending camera track. The application owns capture and negotiation. When
`LiveDelegationCreated.delegation.videoFrameCount` is present, collect
`LiveDelegationVideoDelta` events by delegation and frame index. Join all
base64 fragments in chunk index order before decoding a frame. Keep media
private and bound incomplete buffers. Read `connection.latestUsage` for the
latest cumulative snapshot. Video seconds overlap the audio duration and
are charged separately. Never sum successive snapshots.

Set a stable, privacy-preserving `safetyIdentifier` at session startup or SIP accept. Subscribe to `WebhookEventType.liveTransportConnected` for WebRTC activation. Verify the webhook signature, then use `LiveTransportConnectedWebhookEvent.data.sessionId` with `client.live.attach`. Activated Instant Connect tickets can carry private application metadata in `event.data.app`.

For Live Responses history, `LiveInputItem` preserves GIF and SVG image calls, SVG author usage, and function output namespaces up to 128 characters. Compact Responses events preserve the applied 12-hour cache TTL and per-TTL write counts when returned.

→ [Offline Responses delegation example](example/live_responses_delegation_example.dart)

</details>

<details>
<summary><b>How do I put Live inference on standby?</b></summary>

On a GPT-Live-1 or GPT-Live-1.1 WebRTC or SIP session, configure a speech
wake policy and provide an idle timeout from 5 through 60 seconds.

```dart
final session = LiveMediaSessionCreateParams(
  model: 'gpt-live-1.1',
  wakePolicy: const LiveSpeechWakePolicy(),
  idleTimeoutSeconds: 15,
);
```

Read `LiveSessionPaused` and `LiveSessionResumed` from the sideband
connection. Usage events may include active and paused billable seconds.
For outbound SIP, set `LiveSIPTrunk.audioCodecPreferences` to an ordered
list such as `[LiveSipAudioCodec.opus, LiveSipAudioCodec.pcmu]`.

See the [Live HTTP example](example/live_http_example.dart).

</details>

<a id="how-do-i-connect-live-to-decisions"></a>
<details>
<summary><b>How do I connect Live to Decisions?</b></summary>

Configure `LiveDecisionsDelegationParam` for native delegation, or add input/output transcript triggers with `LiveDecisionTriggerInputParam`. Live question groups allow up to 64 questions; use `LiveDecisionQuestion` for their distinct content rules.

Append shared context with `LiveDecisionItemCreateParam`, evaluate explicitly with a unique `LiveDecisionCreateParam.eventId`, and read `LiveDecisionEvent.typedDecision`. Wait for configuration/item acknowledgments before using new state. Trigger results identify their source transcript delta and can arrive out of order; your application decides which result to apply and performs any actions. When filtering WebRTC events, allow `decision.event` and each configured source transcript event.

→ [Offline delegation and transcript-trigger example](example/live_decisions_example.dart)

</details>

<a id="how-do-i-play-live-audio-fixtures-and-send-sip-dtmf"></a>
<details>
<summary><b>How do I play Live audio fixtures and send SIP DTMF?</b></summary>

Send `LiveOutputAudioFixturePlayParam.fromBytes(...)` with up to 30 seconds of raw mono PCM16 little-endian audio at 24 kHz. Wait for `LiveOutputAudioFixturePlaying` (accepted), then `LiveOutputAudioFixturePlayed` (server mixer drained); transport audio may still be buffered. Input is dropped and instruction/thinking/commentary appends are rejected during playback. Independent input mute remains separate.

For SIP calls, send one key with `LiveTransportDTMFSendParam(event: '#', eventId: ...)` on the server sideband. `LiveTransportDTMFSent` confirms sending to the SIP trunk; `LiveTransportDTMFReceived` carries caller keypresses. Match optional client correlation IDs and handle server errors explicitly.

→ [Offline audio fixture and DTMF example](example/live_media_example.dart)

</details>

<a id="how-do-i-fork-stored-live-sessions-and-group-captions"></a>
<details>
<summary><b>How do I fork stored Live sessions and group captions?</b></summary>

Fork a stored Live session and use transcript helpers to group captions. The example covers inherited state and caller-owned channel cleanup.

→ [Full example](example/live_workflows_example.dart)

</details>

### Agents and Vaults

<a id="how-do-i-save-and-update-an-agent-configuration"></a>
<details>
<summary><b>How do I save and update an agent configuration?</b></summary>

Use `client.agents` to save reusable model, instruction, and tool configuration. Creating an agent stores configuration without starting a session; updates preserve omitted fields, while `clearX` flags reset nullable settings.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    final agent = await client.agents.create(
      CreateAgentRequest(model: 'gpt-5.5', name: 'Research assistant'),
    );
    try {
      final updated = await client.agents.update(
        agent.id,
        UpdateAgentRequest(name: 'Updated research assistant'),
      );
      print(updated.name);
    } finally {
      await client.agents.delete(agent.id);
    }
  } finally {
    client.close();
  }
}
```

Set `defaultEnvironment` to `AgentDefaultEnvironment.none()` or pass hosted
settings to `AgentDefaultEnvironment.hosted`. Omit the session environment to
inherit the saved default. Supply an override on the session or its inline
agent, never both. Use `clearDefaultEnvironment: true` to reset a saved
default. Same-type overrides inherit omitted settings. An explicit environment
variable map replaces the saved map, including hidden values. For a one-session edit, supply the agent ID with an override
configuration. A complete edited GET value carries its own ID and object,
so omit the separate agent ID in that form.

→ [Full example](example/saved_agents_example.dart)

</details>

<details>
<summary><b>How do I track Managed Agent outcomes?</b></summary>

Supply a set-outcome command before the initial message. Send the message
as input or as the second event. Keep the two forms mutually exclusive.
Choose an iteration limit from 1 to 10. Evaluation follows successful root turns.
Use `UpdateAgentSessionRequest(clearAccessPrograms: true)` to restore model
defaults, or supply `AccessProgramsUpdateParam` to change later turns. Read
`session.outcome` for remaining iterations. Use
`client.agents.sessions.evaluations.list(sessionId, outcomeId)` and
`retrieve(sessionId, outcomeId, evaluationId)` for the evaluation history.
Use the page's last ID as the next cursor. To stop evaluation, submit
`AgentSessionInput.clearOutcome()` through session events.

Evaluation heartbeats and budget percentages are progress. Wait for the
run's idle boundary before consuming its result. Verify webhook signatures
before using asynchronous function call identifiers. Project subscriptions
also accept `agent.fleet.finished`. Its payload remains opaque. Apply
`fleetId` to the sessions list to fetch members.

→ [Offline outcome example](example/agent_outcomes_example.dart)

</details>

<details>
<summary><b>How do I configure session inactivity expiry?</b></summary>

Set `expiresAfter: AgentSessionExpiration(minutes: 120)` when creating or
updating an Agent session. Set `clearExpiresAfter: true` to explicitly disable
expiry where the server supports it. Leave both unset when expiration is
unavailable. The event stream ends with `AgentSessionExpiredEvent` and the run
helper reports `AgentSessionRunResultReason.sessionExpired` if it is waiting
for a result.

Use `UpdateAgentSessionRequest(vaultIds: [...])` to replace the attached
vaults or pass an empty list to clear them. Session usage includes subagent
tokens. A subagent's own usage subtotal can be absent or null.

[Agent session run example](example/agent_session_run_example.dart)

</details>

<details>
<summary><b>How do I share history or memory across Agent sessions?</b></summary>

Create a project store through `client.agents.historyStores` or
`client.agents.memoryStores`. Attach it to a reusable agent with
`AgentHistoryTool(storeId: ...)` or `AgentMemoryTool(storeId: ...)`. The
session-scoped equivalents are `AgentSessionHistoryTool` and
`AgentSessionMemoryTool`.

List indexed sessions from the history store. For memory stores, list or read
notes through `memoryStores.notes`. To edit or delete a note, send the revision
from the last read so a concurrent write can surface as a conflict.

See the [Agent stores example](example/agent_stores_example.dart).

</details>


<a id="durable-agent-sessions"></a>
<details>
<summary><b>Durable agent sessions</b></summary>

Use `client.agents.sessions` to create sessions, observe events, and submit function results or cancellation. Cancelling a local event subscription stops observation only; cancel durable work explicitly through session inputs.

→ [Full example](example/agent_sessions_example.dart)

For reconnecting observers, subscribe with `events.stream(..., onReady: ...)`, buffer updates, restore current session/history by item ID, then resume live handling. There is no replay cursor. Refresh `requiredActions` before an explicit browser decision; authentication values use only dedicated typed inputs with automatic retries disabled. An empty HTTP 202 confirms acceptance, so continue observing current state.

Use `AgentSessionStreamOptions(includeObfuscation: false)` for streamed creation or `events.stream(sessionId, includeObfuscation: false)` for a GET observer. Typed `AgentSessionErrorEvent` values arrive alongside lifecycle events. A managed run surfaces a spending pause as `AgentSessionBudgetReachedEvent`.

→ Offline [browser actions](example/agent_browser_actions_example.dart) and [current-state recovery](example/agent_session_recovery_example.dart) examples

When a session requires MCP tool-call approval, show its typed request to the reviewer. Submit an explicit `approve`, `deny` or `cancel` decision with `AgentSessionInput.mcpApprovalRequestResult`. A webhook identifies the session and action kind. Retrieve the session for the approval details.

→ [Offline MCP approval example](example/agent_mcp_approvals_example.dart)

</details>

<a id="how-do-i-configure-agent-context-and-action-review"></a>
<details>
<summary><b>How do I configure Agent context and action review?</b></summary>

Agent context compaction blocks. The API accepts the legacy `async` switch for compatibility and ignores it. Use `AgentExperimentalConfig(timeAwareness: true)` for periodic current-time reminders. Experimental updates merge supplied keys, preserving omitted values. Request `AgentServiceTierParam.ultrafast` with a supported model when appropriate.

Set session `review` to `SessionReviewParam.autoReview` to review eligible actions automatically, or `.none` for existing execution behavior. Updates apply to new root turns; existing turns and their subagents keep their mode. Action review is independent of spending limits. Replace session tools through `AgentSessionAgentUpdate`; omission keeps them, while null or `[]` clears them. Function/MCP changes apply on the next model call, and built-in changes by the next turn.

Set `AgentSessionSpendControlConfig(limit: 500)` for a 500-cent session cap. Omit the option on update to retain it, or use `clearSpendControl: true` to remove it. Use `AgentSessionPromptCacheConfig(ttl: AgentSessionPromptCacheTtl.hours12)` to set the default for future turns and inspect each turn's `promptCacheOptions` for the recorded lifetime.

Set `async: true` on a saved or inline Agent function declaration to let the service continue before the function result arrives. The optional local dispatch helper still invokes registered callbacks sequentially.

Filter session lists with `metadata: {'project': 'demo'}`; all pairs must match, and updates may take time to appear in filtered results. Keep the same filters when advancing a cursor.

→ [Offline settings and metadata-filter example](example/agent_settings_example.dart)

</details>

<a id="how-do-i-schedule-work-with-agent-automations"></a>
<details>
<summary><b>How do I schedule work with Agent automations?</b></summary>

Use `client.agents.automations` for one-time or cron schedules targeting a new session or an existing conversation. Creating, updating, pausing, and resuming a schedule do not invoke it immediately; call `.invocations.create(automationId)` explicitly for a manual delivery, including while paused.

Inspect `.invocations.list` or `.retrieve` for delivery status and the session ID. A completed delivery means the session accepted the input; follow session events for the Agent's result. Pausing or deleting a schedule leaves accepted session work running. Enable `AgentTool.automations()` or `AgentSessionTool.automations()` to let an Agent schedule follow-ups itself.

Read `pauseReason` on the schedule to see why the service paused it.

→ [Offline schedule and invocation example](example/agent_automations_example.dart)

</details>

<a id="follow-one-turn-on-an-idle-agent-session"></a>
<details>
<summary><b>Follow one turn on an idle Agent session</b></summary>

Use this lazy helper with one application input writer. It retrieves idle state, subscribes before input, then observes the selected root turn through its terminal event and session idle. Raw `sessions.events` remains available for active-session steering and manual actions.

```dart
final run = client.agents.sessions.stream(
  sessionId,
  input: AgentSessionInitialInput.text('Continue the task.'),
);
try {
  await for (final event in run.events) {
    print(event.type);
  }
} finally {
  await run.close();
}
```

For sequential pulls that pause and continue, use `run.nextEvent()` instead of the Stream adapter. Stream break/close/abort stops only local observation; backend cancellation is a separate explicit raw input. Progress queues have bounded count/byte retention and fail on overflow.

→ [Offline idle-run example](example/agent_session_run_example.dart)

</details>

<details>
<summary><b>Handle local functions during an Agent turn</b></summary>

Keep canonical tool definitions in the saved Agent or creation request, then opt
into local implementations separately. The original call event arrives before
its handler runs; advancing the same cursor executes registered calls sequentially.

```dart
final run = client.agents.sessions.stream(
  sessionId,
  input: AgentSessionInitialInput.text('Double 2.'),
  toolHandlers: {
    'double_number': (args) => {'answer': (args['number']! as int) * 2},
  },
);
try {
  await for (final event in run.events) {
    // Render progress; unknown functions stay manual.
  }
} finally {
  await run.close();
}
```

Use `sessions.createRun(request, toolHandlers: ...)` for lazy streamed creation;
explicit `stream: false` rejects locally. Callbacks stay out of wire JSON. Calls
are deduplicated for the entire run, with a configurable 1,024-call budget that
fails on overflow. Arguments must be JSON objects; failures send only
`Tool handler failed.`. Optional `onToolError` receives private local details.
Closing or aborting stops further submission; application side effects already
performed are not undone. No executor, browser authentication or sandbox is added.

→ [Offline local-tools example](example/agent_local_tools_example.dart), with `--create` for creation

</details>

<details>
<summary><b>Collect or validate a completed Agent answer</b></summary>

`finalResult()` on a fresh run drains the same observation and returns completed
root-turn messages. To render some progress first, enable collection before
consumption and use the controlled cursor:

```dart
final run = client.agents.sessions.stream(
  sessionId,
  input: AgentSessionInitialInput.text('Summarize the task.'),
).withResultCollection();
try {
  final firstEvent = await run.nextEvent();
  final result = await run.finalResult();
  print(result.outputText);
} on AgentSessionRunResultException catch (error) {
  // Inspect error.reason, partial turn/messages/actions and cause explicitly.
} finally {
  await run.close();
}
```

Collection defaults to 1,024 final messages and 4 MiB of retained snapshots;
overflow fails explicitly. Default progress retains no collector history. A
Stream break closes observation; `nextEvent()` supports partial continuation.
Failed/cancelled turns, unresolved actions and incomplete observation return
private typed errors. After a manual action, available canonical clearing events
can be drained; HTTP 202 alone does not prove the action finished.

Use `run.withOutput(AgentSessionOutputBinding(format: ..., parse: ...))` before
starting for typed output. Supply an Agents JSON schema and a synchronous local
validator. Creation binds `agent.text.format`; follow-ups change no session
configuration. Every completed text block must validate, and a parse failure
preserves the successful raw result. Parsed application values remain owned by
the parser. Result Futures cache success and failure without replaying work.

→ [Offline raw/typed result example](example/agent_session_result_example.dart), including creation and parse failure

</details>

<a id="session-history-and-traces"></a>
<details>
<summary><b>Session history and traces</b></summary>

Read session items, turns, and published OTLP traces through `client.agents.sessions`. Trace reads require organization export settings and permissions; a page contains only traces published when it is read.

→ [Full example](example/agent_session_history_example.dart)

</details>

<a id="agent-session-subagents"></a>
<details>
<summary><b>Agent session subagents</b></summary>

Inspect child state and item/turn history through `client.agents.sessions.subagents`. These read-only methods do not create, resume, or interrupt child agents.

→ [Full example](example/agent_subagents_example.dart)

</details>

<a id="agent-environments-and-templates"></a>
<details>
<summary><b>Agent environments and templates</b></summary>

Use `client.agents.environments` and `.templates` to save hosted setup and prewarm eligible environments. Environment and session lifetimes are independent; deleting a template does not stop a session. Eligible hosted sandboxes include the Artifact SDK and document skills inside the environment; prewarming uses the existing environment creation flow.

→ [Full example](example/agent_environments_example.dart)

</details>

<a id="how-do-i-upload-agent-inputs-and-download-result-files"></a>
<details>
<summary><b>How do I upload Agent inputs and download result files?</b></summary>

Use `AgentFiles(client).prepare(selected)` to upload explicit bytes or streams with `purpose=user_data`, then pass `prepared.files` to `AgentSessionEnvironment.openaiHosted(files: ...)`. Use `.stage(environmentId, selectedFile)` to copy one upload into an existing connected environment.

Bind downloads to a completed run result and an explicit binary sink:

```dart
final result = await run.withResultCollection().finalResult();
final artifacts = AgentResultArtifacts(client: client, result: result);
await artifacts.downloadTo(
  '/workspace/outputs/report.pdf',
  sink: (bytes) => outputSink.add(bytes),
);
```

The helper finds one exact session/turn/path match across every page. Callers own sink flush/close and upload cleanup; a failed preparation exposes observed IDs in `AgentFilePreparationException.prepared`. Streams are materialized one file at a time within a configurable local budget (64 MiB by default).

For explicit local files, import `package:openai_dart/openai_dart_agent_files_io.dart`. `AgentFileSystem` accepts paths beneath a stable application-owned directory and creates new output files only; it rejects overwrites and symlinks. Metadata checks cannot prove identity against same-metadata replacement, so this adapter requires stable directories.

→ Offline [portable upload/result/download example](example/agent_file_helpers_example.dart) · [Optional local-file example](example/agent_files_io_example.dart)

</details>

<a id="agent-environment-files-and-published-artifacts"></a>
<details>
<summary><b>Agent environment files and published artifacts</b></summary>

Use `client.agents.environments.files` for live workspace files and `client.agents.sessions.artifacts` for published outputs. Download artifacts to retain them before deleting a session; use `downloadStream` for incremental bytes.

→ [Full example](example/agent_files_artifacts_example.dart)

</details>

<a id="vaults-and-write-only-credentials"></a>
<details>
<summary><b>Vaults and write-only credentials</b></summary>

Use `client.vaults` and `.credentials` to store or rotate OAuth, bearer, and hosted environment secrets. Credentials are write-only; deleting a stored credential does not revoke its provider token or cancel running work.

→ [Full example](example/vaults_example.dart)

</details>

<details>
<summary><b>How do I manage reusable skills?</b></summary>

Use `client.skills.list(limit: 10)` to find a skill and
`client.skills.versions.list(skillId)` to inspect its versions.
Download the selected archive with `retrieveContent`. Review the contents
before changing the default version for other callers.
For creation, pass one ZIP filename for an archive or up to 500 directory
entries with relative paths. Both skill and version uploads use `files[]`
for directory entries and `files` for a single ZIP.

→ [Skills example](example/skills_example.dart)

</details>

<a id="how-do-i-start-a-chatkit-session"></a>
<details>
<summary><b>How do I start a ChatKit session?</b></summary>

Create the session on your server with a deployed workflow ID and your
authenticated user's ID. Give the ephemeral client secret only to that
user. Keep API keys on the server and exclude session payloads from logs.
The client sends the `chatkit_beta=v1` header automatically.

```dart
final session = await client.chatkit.sessions.create(
  CreateChatSessionRequest(
    user: userId,
    workflow: WorkflowParam(id: workflowId),
    expiresAfter: 300,
  ),
);
final threads = await client.chatkit.threads.list(user: userId);
```

Pass a lifetime of 1 to 600 seconds. Use `client.chatkit.threads.items.list(threadId)`
to inspect messages, widget definitions, client tool calls and tasks.
Older unprefixed items still expose the original JSON and category helpers.
Read an unfamiliar session status through `session.unrecognizedStatus`.
Page readers check the continuation cursor whenever more rows are promised.
Use `copyWith` for local edits. For example, `thread.copyWith(title: null)`
clears the title and retains unrelated fields.

→ [ChatKit example](example/chatkit_example.dart)

</details>

### Organization administration

<details>
<summary><b>How do I manage projects, membership and spending limits?</b></summary>

Use `admin.organization` with an Admin key. Start with `projects.list()`.
The Admin client never reads a project key. Access to these endpoints depends
on organization permissions. Keep one-time keys, signing secrets, certificate
material and audit data out of logs, including serialized JSON.

| Task | Resource under `admin.organization` |
| --- | --- |
| Create, update or archive projects | `projects` |
| Manage people and groups | `users`, `invites`, `groups`, `groupUsers`, `projects.users`, `projects.groups` |
| Manage roles and assignments | `roles`, `groupRoles`, `userRoles` and their counterparts on `projects` |
| Inspect credentials and expiry | `adminApiKeys`, `apiKeyExpiryPolicy`, `projects.apiKeyExpiryPolicy`, `projects.serviceAccounts`, `projects.apiKeys` |
| Configure access | `projects.modelPermissions`, `projects.hostedToolPermissions`, `projects.rateLimits` |
| Review and change policies | `auditLogs`, `certificates`, `dataRetention`, `projects.certificates`, `projects.dataRetention` |
| Set hard limits in USD cents | `spendLimit`, `projects.spendLimit` |

For project-scoped methods supply the project ID first. Read the effective
key lifetime before choosing an expiration. The organization can impose a
shorter lifetime. On project updates send access programs and external key
changes separately. Changing a program requires authorization.

```dart
final admin = OpenAIAdminClient.fromEnvironment();
try {
  final projects = admin.organization.projects;
  final page = await projects.list(limit: 20);
  if (page.data.isNotEmpty) {
    final policy = await projects.apiKeyExpiryPolicy.retrieve(page.data.first.id);
    print(policy.effectiveMaxExpirySeconds?.value);
  }
} finally {
  admin.close();
}
```

Pass a page's `lastId` or `next` to `after` where available. For usage reports
pass `nextPage` to `page`. Keep filters and grouping unchanged. Use
`usage.audioSpeeches`, `audioTranscriptions`, `embeddings`, `moderations`,
`images`, `vectorStores`, `codeInterpreterSessions`, `fileSearchCalls`
and `webSearchCalls` for their corresponding activity. Costs and completions
support `apiSource` values `agents_api` and `unlabeled`. Unlabeled activity
can include unknown or historical sources. Filter costs by `modelFamily`
or a nonempty `modelFamilies` list. Group by `model_family` for labels.
Use `amountOrNull` for dimension-only rows with no billed amount.
The optional `listAmount` includes signed adjustments before discounts
and is unavailable for buckets before December 17, 2026 UTC.

→ [Offline project policy example](example/admin_management_example.dart)

</details>

<details>
<summary><b>How do I test an organization webhook?</b></summary>

Use `admin.organization.webhookEndpoints.listEventTypes()` to discover
organization event names. Use `create` with an HTTPS URL, `list`, `retrieve`,
`update`, `rotateSecret`, `test` or `delete` with that same resource.
Save the full secret at creation or rotation. Later reads return only a hint.
Set the rotation overlap explicitly if needed. The default depends on the event.
A successful test dispatch can still produce a receiver error. Inspect
`receiverSucceeded` and `statusCode`. Project webhook subscriptions use
the separate project client.

→ [Offline example for expiry and webhook testing](example/admin_management_example.dart)

</details>

<details>
<summary><b>How do I use Admin keys, storage, service tiers, and Decisions usage?</b></summary>

Use a separate `OpenAIAdminClient`. `fromEnvironment()` reads **`OPENAI_ADMIN_KEY`**; project client credentials and defaults are never inherited. Admin credentials are used only by this bounded administration namespace. Custom providers supply a Bearer Authorization header; configure organization/routing headers explicitly in `OpenAIAdminConfig`.

```dart
final admin = OpenAIAdminClient.fromEnvironment();
try {
  final usage = await admin.organization.usage.decisions(
    startTime: 1793404800,
    groupBy: [DecisionsUsageGroupBy.model, DecisionsUsageGroupBy.apiSource],
  );
  // Pass usage.nextPage as page explicitly when usage.hasMore is true.
  print(usage.data.length);
} finally {
  admin.close();
}
```

The client supports AWS, Azure, GCP and OCI external keys and storage, project API-key scope and relative-expiry updates, project service-tier settings, and Decisions usage. Empty key scopes grant **All permissions** within the owner's effective access. Redirects are disabled, and diagnostics redact key metadata, IDs, and filters.

Use `admin.organization.projects.serviceTierSettings` to read and update processing tiers. Pass `ProjectEnabledServiceTiers.all()` to permit all additional tiers or `ProjectEnabledServiceTiers.selected([])` to allow Standard only. Organization policy and project eligibility still apply.

The Admin models are also available through `package:openai_dart/openai_dart_admin.dart`. [Offline Admin example](example/admin_example.dart)

</details>

<details>
<summary><b>How do I manage Health Alerts and retrieve cost and completion reports?</b></summary>

Use `admin.organization.health` for organization-wide rules and
`admin.organization.projects.health(projectId)` for project rules. Each
scope exposes rule listing, creation, retrieval, updates and deletion. Use
`retrieveAlert(alertId)` to read a notification. Decode `health.alert.triggered`
and `health.alert.resolved` with `WebhookEvent.fromJson` after verifying
the webhook signature.

```dart
final admin = OpenAIAdminClient.fromEnvironment();
try {
  await admin.organization.projects.health('proj_example').create(
    CreateHealthAlertRuleRequest(
      name: 'Elevated server error rate',
      condition: HealthAlertCondition.errorRate(
        threshold: 0.05,
        windowSeconds: 300,
        statusClass: '5xx',
      ),
      notifications: HealthAlertNotifications(webhookEnabled: true),
    ),
  );
  final costs = await admin.organization.usage.costs(startTime: 1793404800);
  final completions = await admin.organization.usage.completions(
    startTime: 1793404800,
  );
  print('Cost buckets: ${costs.data.length}');
  print('Completion buckets: ${completions.data.length}');
} finally {
  admin.close();
}
```

Read `bucket.allResults` to iterate mixed usage rows in server order.
The endpoint-specific `bucket.results` getter throws on a mixed bucket
to prevent incomplete totals.

[Offline alert and reporting example](example/admin_alerts_example.dart)

</details>

<details>
<summary><b>How do I set a project key spend limit or configure spend alerts?</b></summary>

Pass `UpdateProjectApiKeyRequest(spendLimit: ProjectKeySpendLimit(thresholdAmount: 10000))`
to `admin.organization.projects.apiKeys.update` for a monthly USD 100 cap.
Set `clearSpendLimit: true` to remove it. List keys with `status: 'all'`
or retrieve a disabled key with `includeDisabled: true`.

Use `admin.organization.spendAlerts` or
`admin.organization.projects.spendAlerts(projectId)` for monthly email alerts.
To register custom HTTPS storage, use `CustomEndpointStorageProviderParams`.
Only creation returns the signing secret. Keep it private and use the hint
from subsequent reads to identify the secret.

[Offline alert and reporting example](example/admin_alerts_example.dart)

</details>

<details>
<summary><b>How do I change organization policies or text watermarking?</b></summary>

Use an Admin key to manage organization settings, including the profile, optional service tiers,
and API-key creation through `admin.organization`. Where text watermarking is
enabled, set the organization defaults or restore inheritance on a project. Use
`model (ultrafast)` to select the ultrafast variant in watermarking settings.
A bare model ID covers its other tiers.

```dart
final admin = OpenAIAdminClient.fromEnvironment();
try {
  await admin.organization.textWatermarking.update(
    UpdateOrganizationTextWatermarkingRequest(
      enabledModelIds: ['gpt-6.3-astra'],
    ),
  );
  await admin.organization.projects.textWatermarking.update(
    'proj_example',
    const UpdateProjectTextWatermarkingRequest.inherit(),
  );
} finally {
  admin.close();
}
```

[Offline Admin example](example/admin_example.dart)

</details>


<a id="how-do-i-manage-workload-identity-federation"></a>
<details>
<summary><b>How do I manage workload identity federation?</b></summary>

Use `admin.organization.workloadIdentityProviders` to manage OIDC providers.
Use its `federationRules` resource to map selected identity attributes to
project service accounts. Provider and rule lists expose cursor pages.

For inference, a Dart `AuthProvider` can supply a current bearer token to
`OpenAIClient`. Obtain and refresh that token in your application using your
identity provider and OpenAI's token exchange.

→ [Offline Admin example](example/workload_identity_example.dart) · [Workload identity guide](https://developers.openai.com/api/docs/guides/workload-identity-federation)

</details>

### Legacy and retiring APIs

<details>
<summary><b>Can I keep using a legacy Completions backend?</b></summary>

The `client.completions.create` and `createStream` bindings remain available
for compatible providers. Confirm model availability with your provider.
For new hosted applications, start with `client.responses.create`.

→ [Legacy Completions example](example/completions_example.dart)

</details>

<a id="upcoming-openai-retirements"></a>
<details>
<summary><b>Which models and APIs are retiring?</b></summary>

Use `client.models.list(limit: 100, order: PageOrder.desc)`. While
`page.hasMore == true`, pass `after: page.lastId` and keep the same order.
Legacy servers may omit pagination. When listing or retrieval returns
a shutdown date, read it from
`Model.shutdownDate` in `YYYY-MM-DD` format. If a compatible provider sends
`shutdown_date`, `created` or `owned_by` with an unexpected type, the typed
field is null. You can still read the original value from
`model.additionalProperties`, and `model.toJson()` preserves it.

- Reusable prompt objects and Agent Builder retired on November 30, 2026.
  Move prompt content into application code and follow the Agent Builder
  migration guide for existing workflows. ChatKit remains available.
  [Prompt migration](https://developers.openai.com/api/docs/guides/prompting/migrate-from-prompt-object) · [Agent Builder migration](https://developers.openai.com/api/docs/guides/agent-builder/migrate-from-agent-builder)
- `gpt-5.5-cyber-preview` retires on February 1, 2027. Access to its
  replacements depends on the project. [Retirement schedule](https://developers.openai.com/api/docs/deprecations)

→ [Model listing and retrieval example](example/models_example.dart)

</details>

<a id="how-do-i-generate-videos"></a>
<details>
<summary><b>What remains of the Videos API?</b></summary>

The Videos API and Sora 2 shut down on September 24, 2026. Retained types and this example are historical compatibility references. See the [official deprecation schedule](https://developers.openai.com/api/docs/deprecations).

→ [Historical example](example/videos_example.dart)

</details>

<a id="how-do-i-evaluate-models"></a>
<details>
<summary><b>What is the Evals retirement timeline?</b></summary>

Evals became read-only on October 31 and shut down on November 30, 2026. The retained example documents the historical API. [Promptfoo migration guide](https://developers.openai.com/cookbook/examples/evaluation/moving-from-openai-evals-to-promptfoo)

→ [Historical example](example/evals_example.dart)

</details>

## Error Handling

<details>
<summary><b>Handle API errors and retries</b></summary>

Catch typed exceptions such as `RateLimitException`, or `ApiException` for HTTP failures. `OpenAIException` also covers client and transport failures.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    await client.responses.create(
      const CreateResponseRequest(
        model: 'gpt-5.5',
        input: ResponseInput.text('Hello!'),
      ),
    );
  } on RateLimitException catch (error) {
    print('Rate limit: ${error.message}; retry hint: ${error.retryAfter}');
  } on ApiException catch (error) {
    print('HTTP ${error.statusCode}: ${error.message}');
  } on OpenAIException catch (error) {
    print('Client error: ${error.message}');
  } finally {
    client.close();
  }
}
```

Cloneable requests retry transient HTTP 429 responses. Spending-limit failures
such as `api_key_spend_limit_exceeded` surface immediately with their error
code. Server and transport retries require an idempotent method. Multipart
requests and streams use a single attempt. Server retry hints are exposed as
`retryAfter`. Set `maxRetries: 0` to disable automatic retries.
A server stop header (`x-should-retry: false`) prevents replay, including
when a buffered read ends early. The configured timeout covers each
buffered attempt and the SSE handshake through any HTTP error body.
Active streams can run longer than the timeout. A gap without response bytes
for the configured duration ends the stream with `RequestTimeoutException`. Configure the final
API URL directly because automatic HTTP redirects are disabled.

→ [Full example](example/error_handling_example.dart) · [Retry and quota example](example/retry_guidance_example.dart)

</details>

## Examples

Complete runnable workflows are in [example/](example/). Examples marked **offline** use local or mock transports; other examples can make paid API calls. Start with [responses_example.dart](example/responses_example.dart).

<details>
<summary><b>Responses, Chat, Decisions, and embeddings</b></summary>

| Example | Description |
| --- | --- |
| [vertex_responses_example.dart](example/vertex_responses_example.dart) | **Offline.** injected Google tokens, exact Vertex root and all six Responses lifecycle paths |
| [runtime_config_example.dart](example/runtime_config_example.dart) | **Offline.** configuration snapshots, refreshed handles and request-local credential rotation |
| [responses_example.dart](example/responses_example.dart) | Responses API with built-in tools |
| [resume_stream_example.dart](example/resume_stream_example.dart) | **Offline.** Resume from an event sequence number |
| [responses_background_example.dart](example/responses_background_example.dart) | **Offline.** Schedule a background response and inspect completed metadata |
| [openai_dart_example.dart](example/openai_dart_example.dart) | Quick-start overview |
| [web_search_example.dart](example/web_search_example.dart) | Web search with Responses API |
| [input_tokens_example.dart](example/input_tokens_example.dart) | Input token counting |
| [conversations_example.dart](example/conversations_example.dart) | Conversations API for state management |
| [chat_example.dart](example/chat_example.dart) | Chat completions, multi-turn conversations, and legacy cache retention |
| [streaming_example.dart](example/streaming_example.dart) | Content streaming, detailed final usage, and obfuscation controls |
| [chat_custom_tool_example.dart](example/chat_custom_tool_example.dart) | Offline Chat custom grammar, streamed raw input and validated lookup |
| [tool_calling_example.dart](example/tool_calling_example.dart) | Function calling with tool definitions |
| [vision_example.dart](example/vision_example.dart) | Image analysis with vision models |
| [decisions_example.dart](example/decisions_example.dart) | Typed Decisions questions, refusals, usage, and inline images |
| [decisions_ga_example.dart](example/decisions_ga_example.dart) | Offline JSON evidence, tool history, multimodal questions, and shared-input caching |
| [decision_image_urls_example.dart](example/decision_image_urls_example.dart) | **Offline.** HTTP(S)/data image references, exact mixed input and one mock POST |
| [embeddings_example.dart](example/embeddings_example.dart) | Text embeddings with dimension control |

</details>

<details>
<summary><b>Images, audio, video, and live sessions</b></summary>

| Example | Description |
| --- | --- |
| [images_example.dart](example/images_example.dart) | GPT Image generation |
| [image_model_selection_example.dart](example/image_model_selection_example.dart) | Local generation/multipart/JSON-edit model contracts without API calls |
| [image_markup_example.dart](example/image_markup_example.dart) | **Offline.** Stored edit continuation, PNG overlays, safety identifiers and completed events |
| [audio_example.dart](example/audio_example.dart) | Text-to-speech and transcription |
| [speech_streaming_example.dart](example/speech_streaming_example.dart) | **Offline.** buffered/byte/SSE speech, voice references and usage |
| [existing_audio_example.dart](example/existing_audio_example.dart) | **Offline.** modern file fields, verbose/raw translation, open/custom Chat voices and AAC |
| [chat_audio_example.dart](example/chat_audio_example.dart) | Chat audio output, ID-only replay, and partial stream accumulation |
| [videos_example.dart](example/videos_example.dart) | Historical Videos API reference; endpoint retired |
| [realtime_notifications_example.dart](example/realtime_notifications_example.dart) | Decode Realtime MCP argument fragments offline |
| [realtime_example.dart](example/realtime_example.dart) | Realtime API (WebSocket and WebRTC) |
| [realtime_input_example.dart](example/realtime_input_example.dart) | **Offline.** acknowledged history references, typed new input and out-of-band response output |
| [realtime_translation_example.dart](example/realtime_translation_example.dart) | **Offline.** scoped translation secret, noise strength, typed audio/transcripts and flush/close |
| [live_http_example.dart](example/live_http_example.dart) | **Offline.** WebRTC/SIP signaling, explicit call controls, verified incoming notice, WAV downloads and REST fork |
| [live_media_example.dart](example/live_media_example.dart) | **Offline.** raw audio fixture acceptance/drain, independent mute, and SIP DTMF directions |
| [live_websocket_example.dart](example/live_websocket_example.dart) | **Offline.** primary/sideband Live, concurrent event taps, manual delegation and graceful finalization |
| [live_responses_delegation_example.dart](example/live_responses_delegation_example.dart) | **Offline.** typed MCP tool selection and approvals, startup identifier, and WebRTC activation |
| [live_decisions_example.dart](example/live_decisions_example.dart) | **Offline.** native Decisions delegation, shared items, and a correlated transcript trigger |
| [live_workflows_example.dart](example/live_workflows_example.dart) | **Offline.** stored forks, inherited state, compact Responses, caption grouping and borrowed-channel cleanup |
| [voice_consents_example.dart](example/voice_consents_example.dart) | **Offline.** upload/list/retrieve/rename/delete consent lifecycle and explicit pagination |
| [voices_example.dart](example/voices_example.dart) | **Offline.** explicit consent and sample upload, then caller-selected custom voice reference |
| [prompt_voices_example.dart](example/prompt_voices_example.dart) | **Offline.** create a prompt voice, select it for Live, and explicitly delete it |

</details>

<details>
<summary><b>Files, batches, errors, webhooks, and safety</b></summary>

| Example | Description |
| --- | --- |
| [workload_exchange_example.dart](example/workload_exchange_example.dart) | **Offline.** Native service account authentication with a mock issuer |
| [vector_stores_example.dart](example/vector_stores_example.dart) | **Offline.** Search files by attribute and read matches |
| [files_example.dart](example/files_example.dart) | File upload and management |
| [uploads_example.dart](example/uploads_example.dart) | Sequential multipart uploads from a byte stream |
| [batches_example.dart](example/batches_example.dart) | Batch expiry, model and token usage for async jobs |
| [fine_tuning_example.dart](example/fine_tuning_example.dart) | Legacy fine-tuning job management |
| [evals_example.dart](example/evals_example.dart) | Legacy Evals reference for compatible backends |
| [models_example.dart](example/models_example.dart) | Model listing, retrieval and announced shutdown dates |
| [moderation_example.dart](example/moderation_example.dart) | Content moderation |
| [image_classifier_example.dart](example/image_classifier_example.dart) | **Offline.** Image classifier response decoding |
| [content_provenance_checks_example.dart](example/content_provenance_checks_example.dart) | Content provenance (C2PA/SynthID) detection |
| [error_handling_example.dart](example/error_handling_example.dart) | Exception handling patterns |
| [retry_guidance_example.dart](example/retry_guidance_example.dart) | Local transient, permanent-quota, and long-hint scenarios without API calls |
| [agent_environment_webhooks_example.dart](example/agent_environment_webhooks_example.dart) | **Offline.** environment subscriptions, signed notifications, repeated-ID handling and safe retrieval |
| [webhooks_example.dart](example/webhooks_example.dart) | **Offline.** signed receiver, acknowledgment and caller-owned deduplication |
| [webhook_endpoints_example.dart](example/webhook_endpoints_example.dart) | **Offline.** project endpoint lifecycle, pagination, discovery, rotation and test status |
| [safety_example.dart](example/safety_example.dart) | **Offline.** verified notifications and separately scoped alert/case retrieval |
| [safety_explanations_example.dart](example/safety_explanations_example.dart) | **Offline.** project alert explanation presence, copy/clear and private diagnostics |
| [monitoring_errors_example.dart](example/monitoring_errors_example.dart) | **Offline.** typed HTTP/SSE monitoring failures and explicit scoped investigation |

</details>

<details>
<summary><b>Advanced Responses workflows</b></summary>

| Example | Description |
| --- | --- |
| [responses_websocket_example.dart](example/responses_websocket_example.dart) | **Offline.** low-level warmup, two persistent lanes and incremental continuation |
| [responses_websocket_session_example.dart](example/responses_websocket_session_example.dart) | **Offline.** bounded sessions, manual tool continuation, fork barrier and compact replay |
| [responses_steering_example.dart](example/responses_steering_example.dart) | **Offline.** steer a running Responses request |
| [responses_recovery_example.dart](example/responses_recovery_example.dart) | **Offline.** recover a Responses WebSocket |
| [websocket_recovery_example.dart](example/websocket_recovery_example.dart) | **Local peer.** reconcile a Realtime session before flushing pending work |
| [async_tools_example.dart](example/async_tools_example.dart) | Local async function/custom jobs, original call IDs and latest-response continuation |
| [tool_search_example.dart](example/tool_search_example.dart) | **Offline.** client tool-search continuation with the original call ID and complete discovered definitions |
| [web_search_controls_example.dart](example/web_search_controls_example.dart) | Local GA filters, image results, sources, and REST/SSE parsing without API calls |
| [reasoning_replay_example.dart](example/reasoning_replay_example.dart) | **Offline.** typed reasoning and function history replay with opaque state and original ordering |
| [responses_conversation_example.dart](example/responses_conversation_example.dart) | **Offline.** count input tokens, continue a conversation and filter MCP tools and approvals |
| [configuration_updates_example.dart](example/configuration_updates_example.dart) | **Offline.** change reasoning effort and tools during a conversation |
| [prompt_cache_example.dart](example/prompt_cache_example.dart) | Responses prewarming, comparison diagnostics, and narrow Chat cache options |
| [responses_cache_usage_example.dart](example/responses_cache_usage_example.dart) | Offline 30m/12h cache boundaries and separate hosted-tool usage |
| [containers_example.dart](example/containers_example.dart) | Container memory/network configuration, Code Interpreter IDs, and files |
| [shell_tools_example.dart](example/shell_tools_example.dart) | **Offline.** hosted configuration, synthetic local continuation, and typed shell stream events |
| [compaction_progress_example.dart](example/compaction_progress_example.dart) | **Offline.** nonterminal compaction progress and opaque final output preservation |
| [access_programs_example.dart](example/access_programs_example.dart) | **Offline.** access-program selection, server defaults and effective returned metadata |
| [responses_injection_example.dart](example/responses_injection_example.dart) | **Offline.** inject multi-agent tool results |

</details>

<details>
<summary><b>Agents, Vaults, and other resources</b></summary>

| Example | Description |
| --- | --- |
| [saved_agents_example.dart](example/saved_agents_example.dart) | **Offline.** saved-agent CRUD, tool configuration, pagination, replacement and clear/reset |
| [agent_settings_example.dart](example/agent_settings_example.dart) | **Offline.** compaction, time awareness, session review/tools, ultrafast and exact metadata filters |
| [agent_automations_example.dart](example/agent_automations_example.dart) | **Offline.** once/cron schedules, new/existing session targets, pause/resume, explicit invocation and delivery history |
| [agent_mcp_approvals_example.dart](example/agent_mcp_approvals_example.dart) | **Offline.** Async function configuration and manual MCP approval decisions |
| [agent_sessions_example.dart](example/agent_sessions_example.dart) | **Offline.** durable sessions, persistent observation, manual function result and explicit cancellation |
| [agent_browser_actions_example.dart](example/agent_browser_actions_example.dart) | **Offline.** explicit origin decisions, private authentication and observed acceptance |
| [agent_session_recovery_example.dart](example/agent_session_recovery_example.dart) | **Offline.** subscribe/buffer, current-state/history reconciliation and local observer cleanup |
| [agent_outcomes_example.dart](example/agent_outcomes_example.dart) | **Offline.** configure evaluation and inspect a feedback result |
| [agent_session_run_example.dart](example/agent_session_run_example.dart) | **Offline.** lazy idle follow-up, selected root boundary, controlled pulls and separate cancellation |
| [agent_local_tools_example.dart](example/agent_local_tools_example.dart) | **Offline.** opt-in sequential function dispatch for streamed creation or idle follow-up |
| [agent_session_result_example.dart](example/agent_session_result_example.dart) | **Offline.** raw/typed completed results, partial cursor continuation and local parse failure |
| [agent_session_history_example.dart](example/agent_session_history_example.dart) | **Offline.** root/turn history and published OTLP trace pagination |
| [agent_subagents_example.dart](example/agent_subagents_example.dart) | **Offline.** Agent session subagents |
| [agent_environments_example.dart](example/agent_environments_example.dart) | **Offline.** template CRUD and owned hosted environment prewarming, pagination and safe inspection |
| [agent_file_helpers_example.dart](example/agent_file_helpers_example.dart) | **Offline.** selected bytes, explicit staging, completed run identity and binary artifact sink |
| [agent_files_io_example.dart](example/agent_files_io_example.dart) | **Local only.** explicit regular-file selection beneath an application-owned directory; no API calls |
| [agent_files_artifacts_example.dart](example/agent_files_artifacts_example.dart) | **Offline.** Agent environment files and published artifacts |
| [admin_management_example.dart](example/admin_management_example.dart) | **Offline.** Effective key expiration and webhook delivery status |
| [admin_example.dart](example/admin_example.dart) | **Offline.** Admin credentials, project service tiers, external keys and storage, API-key updates, and Decisions usage |
| [workload_identity_example.dart](example/workload_identity_example.dart) | **Offline.** workload identity providers, service account mappings, and paginated federation rules |
| [vaults_example.dart](example/vaults_example.dart) | **Offline.** Vault CRUD and write-only credential create/rotate with safe inspection |
| [chatkit_example.dart](example/chatkit_example.dart) | ChatKit sessions and threads |
| [skills_example.dart](example/skills_example.dart) | Skills management |
| [assistants_example.dart](example/assistants_example.dart) | Historical Assistants reference; endpoint retired |
| [completions_example.dart](example/completions_example.dart) | Legacy completions API |

</details>

## API Coverage

<details>
<summary><b>Supported APIs and remaining gaps</b></summary>

| API | Support |
| --- | --- |
| Responses | HTTP, SSE, stored stream resumption, conversations, configuration updates, tool results, WebSockets, steering, recovery and beta injection |
| Chat Completions | Generation, streaming and stored completion management |
| Decisions | Predicate, choice and score questions |
| Embeddings | Text vectors with dimension control |
| Images | Generation, JSON and multipart edits, edit continuation and streaming |
| Audio | Speech, transcription, translation, voice consents, custom voice creation and deletion |
| Videos | Compatibility types for the service that shut down September 24, 2026 |
| Realtime | WebSocket and WebRTC sessions, translation sockets, transcription updates, item retrieval, typed notifications and opt-in recovery |
| Live | HTTP call controls, recordings, WebSockets, Responses and Decisions delegation, camera fragments, usage, SIP DTMF, forks and recovery |
| Files and Uploads | Binary downloads, processing waits, expiry and multipart uploads |
| Batches | Asynchronous batch processing |
| Models | Cursor-based listing and retrieval |
| Moderations | Text and image moderation, plus model-specific image classification |
| Fine-tuning | Compatibility bindings for self-serve endpoints that shut down December 15, 2026 |
| Evals | Compatibility bindings for the service that shut down November 30, 2026 |
| Conversations | Conversation and item management |
| Containers | Memory, network policy, skills and files |
| Content Provenance Checks | C2PA and SynthID inspection |
| Webhooks | Local signed verification, project endpoints and separate organization subscriptions |
| Safety | Read-only project alerts, organization cases and typed monitoring details |
| Agents | Saved agents, environments, durable sessions, outcomes and evaluations, scheduled automations, action review, subagent history, files and artifacts |
| Vaults | Vault management and write-only credentials |
| Organization Admin | Separate Admin credentials for projects, membership, roles, keys, federation, storage, policies, certificates, audit logs, spending limits, usage and costs |
| ChatKit Beta and Skills | Sessions, typed thread items and skill versions |
| Assistants, Threads, Messages and Runs | Historical types through a separate import |
| Vector Stores | Semantic search, attributes, file content and batch ingestion |
| Completions | Legacy compatibility API. Prefer Responses for new applications. |

Access depends on the account and project. Applications supply the current
voice consent phrase and manage WebRTC media. Workload identity exchange
supports native HTTP and SSE. Fleet completion subscriptions are available,
but deliveries use the unknown-event fallback until a receive schema is
published. Some retired operations have no binding. See the
[December verification and remaining limits](https://github.com/davidmigloz/ai_clients_dart/blob/main/packages/openai_dart/specs/api-alignment-2026-12-25/verification.md).

</details>

## Official Documentation

- [API reference](https://pub.dev/documentation/openai_dart/latest/)
- [OpenAI API docs](https://platform.openai.com/docs/api-reference)
- [OpenAI Python SDK](https://github.com/openai/openai-python)
- [OpenAI Node.js SDK](https://github.com/openai/openai-node)

## Sponsor

If these packages are useful to you or your company, please consider [sponsoring the project](https://github.com/sponsors/davidmigloz). Your support helps maintain the packages and fund API integration tests for the Dart and Flutter community.

<p align="center">
  <a href="https://github.com/sponsors/davidmigloz">
    <img src='https://raw.githubusercontent.com/davidmigloz/sponsors/main/sponsors.svg'/>
  </a>
</p>

## License

This package is licensed under the [MIT License](LICENSE).

This is a community-maintained package and is not affiliated with or endorsed by OpenAI.
