/// Unofficial Dart client for the Google AI Gemini Developer API and Vertex AI Gemini API with unified interface.
///
/// Note: Google's "Vertex AI name changes" list several Vertex AI products and features
/// (e.g. Vertex AI Platform, Generative AI on Vertex AI) under the Gemini Enterprise Agent
/// Platform brand. The API and SDKs still use the Vertex AI name, so this library keeps it
/// (e.g. `GoogleAIConfig.vertexAI(...)`), matching Google's REST API and official SDKs.
/// See the [Vertex AI name changes](https://docs.cloud.google.com/gemini-enterprise-agent-platform/vertex-ai-name-changes).
library;

// Auth
export 'src/auth/auth_provider.dart';
// Client
export 'src/client/config.dart'
    show ApiMode, ApiVersion, GoogleAIConfig, RetryPolicy;
export 'src/client/googleai_client.dart';
// Errors
export 'src/errors/exceptions.dart';
// Extensions (convenience helpers)
export 'src/extensions/candidate_extensions.dart';
export 'src/extensions/content_extensions.dart';
export 'src/extensions/generate_content_response_extensions.dart';
export 'src/extensions/interaction_extensions.dart';
// Live API
export 'src/genie/genie_auth_token.dart';
export 'src/genie/genie_events.dart';
export 'src/genie/genie_session.dart';
export 'src/genie/genie_webrtc_peer.dart';
export 'src/live/live_client.dart';
export 'src/live/live_music_client.dart';
export 'src/live/live_session.dart';
export 'src/live_interactions/options.dart';
export 'src/live_interactions/session.dart';
// Models - Auth Tokens
export 'src/models/auth/auth_token.dart';
// Models - Batch API
export 'src/models/batch/batch_state.dart';
export 'src/models/batch/batch_stats.dart';
export 'src/models/batch/embed_content_batch.dart';
export 'src/models/batch/embed_content_batch_output.dart';
export 'src/models/batch/embed_content_batch_stats.dart';
export 'src/models/batch/generate_content_batch.dart';
export 'src/models/batch/generate_content_batch_output.dart';
export 'src/models/batch/inlined_embed_content_request.dart';
export 'src/models/batch/inlined_embed_content_requests.dart';
export 'src/models/batch/inlined_embed_content_response.dart';
export 'src/models/batch/inlined_embed_content_responses.dart';
export 'src/models/batch/inlined_request.dart';
export 'src/models/batch/inlined_requests.dart';
export 'src/models/batch/inlined_response.dart';
export 'src/models/batch/inlined_responses.dart';
export 'src/models/batch/input_config.dart';
export 'src/models/batch/input_embed_content_config.dart';
export 'src/models/batch/list_batches_response.dart';
export 'src/models/batch/status.dart';
// Models - Caching API
export 'src/models/caching/cached_content.dart';
export 'src/models/caching/cached_content_usage_metadata.dart';
export 'src/models/caching/list_cached_contents_response.dart';
// Models - Common
export 'src/models/common/google_search.dart';
export 'src/models/common/grounding_chunk_custom_metadata.dart';
export 'src/models/common/grounding_chunk_string_list.dart';
export 'src/models/common/image.dart';
export 'src/models/common/image_search.dart';
export 'src/models/common/interval.dart';
export 'src/models/common/model_stage.dart';
export 'src/models/common/model_status.dart';
export 'src/models/common/register_files_request.dart';
export 'src/models/common/register_files_response.dart';
export 'src/models/common/search_types.dart';
export 'src/models/common/service_tier.dart';
export 'src/models/common/speech_config.dart';
export 'src/models/common/voice_config.dart';
export 'src/models/common/web_search.dart';
// Models - Content
export 'src/models/content/blob.dart';
export 'src/models/content/candidate.dart';
export 'src/models/content/citation_metadata.dart';
export 'src/models/content/content.dart';
export 'src/models/content/file_data.dart';
export 'src/models/content/logprobs_result.dart';
export 'src/models/content/media_metadata.dart';
export 'src/models/content/media_resolution.dart';
export 'src/models/content/part.dart';
export 'src/models/content/speech_metadata.dart';
// Models - Corpus API
export 'src/models/corpus/corpus.dart';
export 'src/models/corpus/document.dart';
export 'src/models/corpus/document_state.dart';
export 'src/models/corpus/list_corpora_response.dart';
export 'src/models/corpus/list_documents_response.dart';
// Models - Decisions API
export 'src/models/credentials/credentials.dart';
export 'src/models/decisions/create_decision_request.dart';
export 'src/models/decisions/create_decision_response.dart';
export 'src/models/decisions/decision_answer.dart';
export 'src/models/decisions/decision_input.dart';
export 'src/models/decisions/decision_prompt_feedback.dart';
export 'src/models/decisions/decision_question.dart';
// Models - Embeddings
export 'src/models/embeddings/batch_embed_contents_request.dart';
export 'src/models/embeddings/batch_embed_contents_response.dart';
export 'src/models/embeddings/content_embedding.dart';
export 'src/models/embeddings/embed_content_config.dart';
export 'src/models/embeddings/embed_content_request.dart';
export 'src/models/embeddings/embed_content_response.dart';
export 'src/models/embeddings/embedding_usage_metadata.dart';
export 'src/models/embeddings/task_type.dart';
// Models - Files API
export 'src/models/files/chunking_config.dart';
export 'src/models/files/file.dart';
export 'src/models/files/file_search_custom_metadata.dart';
export 'src/models/files/file_search_store.dart';
export 'src/models/files/file_source.dart';
export 'src/models/files/file_state.dart';
export 'src/models/files/generated_file.dart';
export 'src/models/files/import_file_request.dart';
export 'src/models/files/import_file_response.dart';
export 'src/models/files/list_file_search_stores_response.dart';
export 'src/models/files/list_files_response.dart';
export 'src/models/files/list_generated_files_response.dart';
export 'src/models/files/upload_to_file_search_store_request.dart';
export 'src/models/files/upload_to_file_search_store_response.dart';
export 'src/models/files/video_metadata.dart';
export 'src/models/files/white_space_config.dart';
// Models - Generation
export 'src/models/generation/answer_style.dart';
export 'src/models/generation/attribution_source_id.dart';
export 'src/models/generation/audio_transcription_config.dart';
export 'src/models/generation/block_reason.dart';
export 'src/models/generation/compute_tokens_response.dart';
export 'src/models/generation/condition.dart';
export 'src/models/generation/count_tokens_request.dart';
export 'src/models/generation/count_tokens_response.dart';
export 'src/models/generation/generate_answer_request.dart';
export 'src/models/generation/generate_answer_response.dart';
export 'src/models/generation/generate_content_request.dart';
export 'src/models/generation/generate_content_response.dart';
export 'src/models/generation/generation_config.dart';
export 'src/models/generation/grounding_attribution.dart';
export 'src/models/generation/grounding_passage.dart';
export 'src/models/generation/grounding_passage_id.dart';
export 'src/models/generation/grounding_passages.dart';
export 'src/models/generation/image_config.dart';
export 'src/models/generation/input_feedback.dart';
export 'src/models/generation/metadata_filter.dart';
export 'src/models/generation/prompt_feedback.dart';
export 'src/models/generation/response_formats/audio_response_format.dart';
export 'src/models/generation/response_formats/image_response_format.dart';
export 'src/models/generation/response_formats/response_format_config.dart';
export 'src/models/generation/response_formats/text_response_format.dart';
export 'src/models/generation/response_modality.dart';
export 'src/models/generation/schema.dart';
export 'src/models/generation/semantic_retriever_chunk.dart';
export 'src/models/generation/semantic_retriever_config.dart';
export 'src/models/generation/thinking_config.dart';
export 'src/models/generation/thinking_level.dart';
export 'src/models/generation/translation_config.dart';
// Models - Interactions API (Experimental)
export 'src/models/interactions/agent_config.dart';
export 'src/models/interactions/agents/agent.dart';
export 'src/models/interactions/agents/agent_template.dart';
export 'src/models/interactions/agents/list_agent_templates_response.dart';
export 'src/models/interactions/agents/list_agents_response.dart';
export 'src/models/interactions/allowed_tools.dart';
export 'src/models/interactions/content/content.dart';
export 'src/models/interactions/deltas/deltas.dart';
export 'src/models/interactions/environments/environments.dart';
export 'src/models/interactions/events/events.dart';
export 'src/models/interactions/function_result_subcontent.dart';
export 'src/models/interactions/generation_config.dart';
export 'src/models/interactions/grounding_tool_count.dart';
export 'src/models/interactions/image_config.dart';
export 'src/models/interactions/interaction.dart';
export 'src/models/interactions/interaction_input.dart';
export 'src/models/interactions/interaction_review_snippet.dart';
export 'src/models/interactions/interaction_status.dart';
export 'src/models/interactions/list_interactions_response.dart';
export 'src/models/interactions/media_processing.dart';
export 'src/models/interactions/media_resolution.dart';
export 'src/models/interactions/modality_tokens.dart';
export 'src/models/interactions/response_formats/response_formats.dart';
export 'src/models/interactions/response_modality.dart';
export 'src/models/interactions/safety_setting.dart';
export 'src/models/interactions/speech_config.dart';
export 'src/models/interactions/step_delta_metadata.dart';
export 'src/models/interactions/steps/steps.dart';
export 'src/models/interactions/structured_speech_config.dart';
export 'src/models/interactions/thinking_level.dart';
export 'src/models/interactions/thinking_summaries.dart';
export 'src/models/interactions/thought_summary_content.dart';
export 'src/models/interactions/tool_choice.dart';
export 'src/models/interactions/tool_choice_type.dart';
export 'src/models/interactions/tool_result.dart';
export 'src/models/interactions/tools/exa_ai_search_config.dart';
export 'src/models/interactions/tools/parallel_ai_search_config.dart';
export 'src/models/interactions/tools/rag_store_config.dart';
export 'src/models/interactions/tools/tools.dart';
export 'src/models/interactions/tools/vertex_ai_search_config.dart';
export 'src/models/interactions/transcription_config.dart';
export 'src/models/interactions/transcription_mode.dart';
export 'src/models/interactions/triggers/triggers.dart';
export 'src/models/interactions/usage.dart';
export 'src/models/interactions/video_config.dart';
export 'src/models/interactions/webhook_config.dart';
// Models - Live API
export 'src/models/live/config/audio_transcription_config.dart';
export 'src/models/live/config/automatic_activity_detection.dart';
export 'src/models/live/config/context_window_compression_config.dart';
export 'src/models/live/config/history_config.dart';
export 'src/models/live/config/live_avatar_config.dart';
export 'src/models/live/config/live_config.dart';
export 'src/models/live/config/live_generation_config.dart';
export 'src/models/live/config/proactivity_config.dart';
export 'src/models/live/config/realtime_input_config.dart';
export 'src/models/live/config/session_resumption_config.dart';
export 'src/models/live/config/sliding_window.dart';
export 'src/models/live/config/transcription.dart';
export 'src/models/live/enums/activity_handling.dart';
export 'src/models/live/enums/end_sensitivity.dart';
export 'src/models/live/enums/start_sensitivity.dart';
export 'src/models/live/enums/turn_coverage.dart';
export 'src/models/live/messages/client/client_message.dart';
export 'src/models/live/messages/server/live_usage_metadata.dart';
export 'src/models/live/messages/server/live_voice_activity.dart';
export 'src/models/live/messages/server/server_message.dart';
export 'src/models/live/music/live_music_generation_config.dart';
export 'src/models/live/music/live_music_server_message.dart';
// Models - Metadata
export 'src/models/metadata/finish_reason.dart';
export 'src/models/metadata/grounding_chunk.dart';
export 'src/models/metadata/grounding_metadata.dart';
export 'src/models/metadata/grounding_support.dart';
export 'src/models/metadata/lat_lng.dart';
export 'src/models/metadata/maps.dart';
export 'src/models/metadata/modality_token_count.dart';
export 'src/models/metadata/place_answer_sources.dart';
export 'src/models/metadata/retrieval_config.dart';
export 'src/models/metadata/retrieval_metadata.dart';
export 'src/models/metadata/retrieved_context.dart';
export 'src/models/metadata/review_snippet.dart';
export 'src/models/metadata/search_entry_point.dart';
export 'src/models/metadata/segment.dart';
export 'src/models/metadata/usage_metadata.dart';
export 'src/models/metadata/web.dart';
// Models - Models API
export 'src/models/models/dataset.dart';
export 'src/models/models/hyperparameters.dart';
export 'src/models/models/list_models_response.dart';
export 'src/models/models/list_operations_response.dart';
export 'src/models/models/list_tuned_models_response.dart';
export 'src/models/models/model.dart';
export 'src/models/models/operation.dart';
export 'src/models/models/tuned_model.dart';
export 'src/models/models/tuning_task.dart';
export 'src/models/permissions/grantee_type.dart';
export 'src/models/permissions/list_permissions_response.dart';
// Models - Permissions API
export 'src/models/permissions/permission.dart';
export 'src/models/permissions/permission_role.dart';
export 'src/models/permissions/transfer_ownership_request.dart';
// Models - Prediction (Video Generation)
export 'src/models/prediction/media.dart';
export 'src/models/prediction/predict_long_running_generated_video_response.dart';
export 'src/models/prediction/predict_long_running_metadata.dart';
export 'src/models/prediction/predict_long_running_operation.dart';
export 'src/models/prediction/predict_long_running_request.dart';
export 'src/models/prediction/predict_long_running_response.dart';
export 'src/models/prediction/predict_request.dart';
export 'src/models/prediction/predict_response.dart';
// Models - Safety
export 'src/models/safety/harm_category.dart';
export 'src/models/safety/harm_probability.dart';
export 'src/models/safety/safety_rating.dart';
export 'src/models/safety/safety_setting.dart';
// Models - Tools
export 'src/models/tools/code_execution.dart';
export 'src/models/tools/code_execution_result.dart';
export 'src/models/tools/computer_use.dart';
export 'src/models/tools/computer_use_environment.dart';
export 'src/models/tools/computer_use_safety_policy.dart';
export 'src/models/tools/dynamic_retrieval_config.dart';
export 'src/models/tools/dynamic_retrieval_mode.dart';
export 'src/models/tools/executable_code.dart';
export 'src/models/tools/file_search.dart';
export 'src/models/tools/function_call.dart';
export 'src/models/tools/function_calling_config.dart';
export 'src/models/tools/function_declaration.dart';
export 'src/models/tools/function_response.dart';
export 'src/models/tools/google_maps.dart';
export 'src/models/tools/google_search_retrieval.dart';
export 'src/models/tools/mcp_server.dart';
export 'src/models/tools/streamable_http_transport.dart';
export 'src/models/tools/tool.dart';
export 'src/models/tools/tool_call.dart';
export 'src/models/tools/tool_config.dart';
export 'src/models/tools/tool_response.dart';
export 'src/models/tools/tool_type.dart';
export 'src/models/tools/url_context.dart';
// Models - Voices API
export 'src/models/voices/voice.dart';
// Models - Webhooks API (Experimental)
export 'src/models/webhooks/webhooks.dart';
export 'src/resources/agents_resource.dart';
export 'src/resources/credentials_resource.dart';
export 'src/resources/decisions_resource.dart';
export 'src/resources/environments_resource.dart' show EnvironmentFilesResource;
export 'src/resources/genie_resource.dart';
export 'src/resources/voices_resource.dart';
// Utilities
export 'src/utils/lro_poller.dart';
export 'src/utils/paginator.dart';
