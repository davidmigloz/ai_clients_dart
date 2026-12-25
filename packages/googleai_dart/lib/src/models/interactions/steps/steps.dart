import '../../../utils/media_wire_options.dart';
import '../../batch/status.dart';
import '../../copy_with_sentinel.dart';
import '../content/content.dart';
import '../interaction_review_snippet.dart';
import '../thought_summary_content.dart';
import '../tool_result.dart';
import '../tools/tools.dart';

part 'code_execution_call_step.dart';
part 'code_execution_result_step.dart';
part 'file_search_call_step.dart';
part 'file_search_result_step.dart';
part 'function_call_step.dart';
part 'function_result_step.dart';
part 'google_maps_call_step.dart';
part 'google_maps_result_step.dart';
part 'google_search_call_step.dart';
part 'google_search_result_step.dart';
part 'mcp_server_tool_call_step.dart';
part 'mcp_server_tool_result_step.dart';
part 'model_output_step.dart';
part 'processing_call_step.dart';
part 'processing_result_step.dart';
part 'system_input_step.dart';
part 'thought_step.dart';
part 'tool_search_call_step.dart';
part 'tool_search_result_step.dart';
part 'unknown_step.dart';
part 'url_context_call_step.dart';
part 'url_context_result_step.dart';
part 'user_input_step.dart';

/// A step in an interaction.
///
/// Input and output variants include [SystemInputStep], [UserInputStep], [ModelOutputStep], and
/// [ThoughtStep]. Tool call and result variants include [FunctionCallStep],
/// [FunctionResultStep], [CodeExecutionCallStep], [CodeExecutionResultStep],
/// [UrlContextCallStep], [UrlContextResultStep], [GoogleSearchCallStep],
/// [GoogleSearchResultStep], [GoogleMapsCallStep], [GoogleMapsResultStep],
/// [FileSearchCallStep], [FileSearchResultStep], [McpServerToolCallStep],
/// [McpServerToolResultStep], [ToolSearchCallStep], and [ToolSearchResultStep].
/// [UnknownStep] preserves other step types.
sealed class InteractionStep {
  /// The type discriminator for this step.
  String get type;

  const InteractionStep();

  /// Creates an [InteractionStep] from JSON.
  ///
  /// Unrecognized `type` values are surfaced as [UnknownStep] (raw JSON
  /// preserved) so a new/undocumented step type cannot break parsing of a
  /// `steps` list or a streamed `step.start` event.
  /// Set [partial] when parsing a `step.start` skeleton that will be filled by
  /// subsequent deltas.
  factory InteractionStep.fromJson(
    Map<String, dynamic> json, {
    bool partial = false,
  }) {
    final type = json['type'] as String?;
    return switch (type) {
      'system_input' => SystemInputStep.fromJson(json),
      'user_input' => UserInputStep.fromJson(json),
      'model_output' => ModelOutputStep.fromJson(json),
      'thought' => ThoughtStep.fromJson(json),
      'function_call' => FunctionCallStep.fromJson(json, partial: partial),
      'function_result' => FunctionResultStep.fromJson(json),
      'code_execution_call' => CodeExecutionCallStep.fromJson(json),
      'code_execution_result' => CodeExecutionResultStep.fromJson(json),
      'url_context_call' => UrlContextCallStep.fromJson(json),
      'url_context_result' => UrlContextResultStep.fromJson(json),
      'google_search_call' => GoogleSearchCallStep.fromJson(json),
      'google_search_result' => GoogleSearchResultStep.fromJson(json),
      'google_maps_call' => GoogleMapsCallStep.fromJson(json),
      'google_maps_result' => GoogleMapsResultStep.fromJson(json),
      'file_search_call' => FileSearchCallStep.fromJson(json),
      'file_search_result' => FileSearchResultStep.fromJson(json),
      'mcp_server_tool_call' => McpServerToolCallStep.fromJson(json),
      'mcp_server_tool_result' => McpServerToolResultStep.fromJson(json),
      'processing_call'
          when json['id'] is String &&
              (json['signature'] == null || json['signature'] is String) =>
        ProcessingCallStep.fromJson(json),
      'processing_result'
          when json['call_id'] is String &&
              (json['signature'] == null || json['signature'] is String) =>
        ProcessingResultStep.fromJson(json),
      'tool_search_call' => ToolSearchCallStep.fromJson(json, partial: partial),
      'tool_search_result' => ToolSearchResultStep.fromJson(json),
      _ => UnknownStep.fromJson(json),
    };
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}
