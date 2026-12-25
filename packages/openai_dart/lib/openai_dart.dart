/// Dart client for the OpenAI API.
///
/// This is the main entry point providing access to modern APIs including:
/// - Chat Completions (GPT-4, GPT-4o, etc.)
/// - Responses API (recommended unified API with built-in tools)
/// - Decisions API (typed classification and scoring from text or images)
/// - Embeddings, Images, Audio, Files, Batches, Fine-tuning, Moderations
///
/// For deprecated Assistants API, import `package:openai_dart/openai_dart_assistants.dart`.
/// For Realtime API, import `package:openai_dart/openai_dart_realtime.dart`.
///
/// ## Quick Start
///
/// ```dart
/// import 'package:openai_dart/openai_dart.dart';
///
/// final client = OpenAIClient.fromEnvironment();
///
/// final response = await client.chat.completions.create(
///   ChatCompletionCreateRequest(
///     model: 'gpt-4o',
///     messages: [ChatMessage.user('Hello!')],
///   ),
/// );
///
/// print(response.text);
/// ```
library;

export 'openai_dart_admin.dart';
// Auth
export 'src/auth/auth_provider.dart';
export 'src/auth/workload_identity_client.dart';
// Client
export 'src/client/config.dart';
export 'src/client/data_residency.dart';
export 'src/client/interceptor_chain.dart';
export 'src/client/openai_client.dart';
export 'src/client/retry_wrapper.dart';
// Errors
export 'src/errors/exceptions.dart';
// Extensions
export 'src/extensions/extensions.dart';
// Agents file helpers
export 'src/helpers/agents/agent_file_inputs.dart';
export 'src/helpers/agents/agent_file_preparation.dart';
export 'src/helpers/agents/agent_files.dart';
export 'src/helpers/agents/agent_result_artifacts.dart';
// Durable Agent session helpers
export 'src/helpers/agents/agent_session_run.dart';
// Live transcript helpers
export 'src/helpers/live/live_transcript_grouper.dart';
export 'src/helpers/live/live_transcript_grouping.dart';
export 'src/helpers/live/live_transcript_values.dart';
// Interceptors
export 'src/interceptors/auth_interceptor.dart';
export 'src/interceptors/error_interceptor.dart';
export 'src/interceptors/interceptor.dart';
export 'src/interceptors/logging_interceptor.dart';
// Models - Saved Agents
export 'src/models/agents/agents.dart';
// Models - Vector store chunking
export 'src/models/assistants/tool_resources.dart'
    show AutoChunkingStrategy, ChunkingStrategy, StaticChunkingStrategy;
// Models - Audio
export 'src/models/audio/audio.dart';
// Models - Batches
export 'src/models/batches/batches.dart';
// Models - Chat
export 'src/models/chat/chat.dart';
// Models - Chatkit
export 'src/models/chatkit/chatkit.dart';
// Models - Common
export 'src/models/common/common.dart';
// Models - Completions (Legacy)
export 'src/models/completions/completions.dart';
// Models - Containers
export 'src/models/containers/containers.dart';
// Models - Content Provenance Checks
export 'src/models/content_provenance_checks/content_provenance_checks.dart';
// Models - Conversations
export 'src/models/conversations/conversations.dart';
// Models - Decisions
export 'src/models/decisions/decisions.dart';
// Models - Embeddings
export 'src/models/embeddings/embeddings.dart';
// Models - Evals
export 'src/models/evals/evals.dart';
// Models - Files
export 'src/models/files/files.dart';
// Models - Fine-tuning
export 'src/models/fine_tuning/fine_tuning.dart';
// Models - Images
export 'src/models/images/images.dart';
// Models - Live
export 'src/models/live/live.dart';
// Models - Models (metadata)
export 'src/models/models/models.dart';
// Models - Moderations
export 'src/models/moderations/moderations.dart';
// Models - Responses
export 'src/models/responses/responses.dart';
// Models - Safety
export 'src/models/safety/safety.dart';
// Models - Skills
export 'src/models/skills/skills.dart';
// Models - Streaming
export 'src/models/streaming/streaming.dart';
// Models - Tools
export 'src/models/tools/tools.dart';
export 'src/models/vaults/vault_models.dart';
export 'src/models/vector_stores/vector_stores.dart';
// Models - Videos
export 'src/models/videos/videos.dart';
export 'src/models/webhooks/webhook_endpoint.dart';
// Webhook received events
export 'src/models/webhooks/webhook_event.dart';
// Providers
export 'src/providers/vertex_provider.dart';
// Resources
export 'src/resources/resources.dart';
export 'src/resources/websocket_recovery.dart';
// Utils
export 'src/utils/json_helpers.dart';
export 'src/utils/request_id.dart';
export 'src/utils/streaming_parser.dart';
