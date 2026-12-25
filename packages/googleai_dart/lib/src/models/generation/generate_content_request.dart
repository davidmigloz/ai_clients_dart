import '../common/service_tier.dart';
import '../content/content.dart';
import '../copy_with_sentinel.dart';
import '../safety/safety_setting.dart';
import '../tools/tool.dart';
import '../tools/tool_config.dart';
import 'generation_config.dart';

/// Request to generate content.
class GenerateContentRequest {
  /// Developer API cache write policy. Omit to use the project default.
  final RequestCacheControl? cacheControl;

  /// The content to send to the model.
  final List<Content> contents;

  /// Optional list of tools the model may use.
  final List<Tool>? tools;

  /// Tool configuration.
  final ToolConfig? toolConfig;

  /// Safety settings.
  final List<SafetySetting>? safetySettings;

  /// System instruction.
  final Content? systemInstruction;

  /// Generation configuration.
  final GenerationConfig? generationConfig;

  /// User-defined request metadata.
  ///
  /// Available in the Gemini Developer API `v1beta` discovery contract and
  /// Vertex AI. Keys and values follow Google Cloud label requirements.
  final Map<String, String>? labels;

  /// Cached content name.
  final String? cachedContent;

  /// Optional. Controls whether this request and its generated content
  /// are stored for logging and monitoring, overriding the project-level
  /// logging configuration.
  final bool? store;

  /// Optional. The service tier of the request.
  final ServiceTier? serviceTier;

  /// Opaque token from a previous response candidate for manual long decode.
  ///
  /// Send the latest token with the original request contents, instructions,
  /// tools, and generation configuration. Keep the partial output for the
  /// final response and leave it out of [contents] on continuation requests.
  /// Supported for long-decode models, including Gemini 4. On Vertex AI,
  /// use API version `v1beta1`.
  final String? continuationToken;

  /// Creates a [GenerateContentRequest].
  const GenerateContentRequest({
    this.cacheControl,
    required this.contents,
    this.tools,
    this.toolConfig,
    this.safetySettings,
    this.systemInstruction,
    this.generationConfig,
    this.cachedContent,
    this.labels,
    this.store,
    this.serviceTier,
    this.continuationToken,
  });

  /// Creates a [GenerateContentRequest] from JSON.
  factory GenerateContentRequest.fromJson(Map<String, dynamic> json) =>
      GenerateContentRequest(
        cacheControl: json['cacheControl'] == null
            ? null
            : RequestCacheControl.fromJson(
                json['cacheControl'] as Map<String, dynamic>,
              ),
        contents: ((json['contents'] as List?) ?? [])
            .map((e) => Content.fromJson(e as Map<String, dynamic>))
            .toList(),
        tools: json['tools'] != null
            ? (json['tools'] as List)
                  .map((e) => Tool.fromJson(e as Map<String, dynamic>))
                  .toList()
            : null,
        toolConfig: json['toolConfig'] != null
            ? ToolConfig.fromJson(json['toolConfig'] as Map<String, dynamic>)
            : null,
        safetySettings: json['safetySettings'] != null
            ? (json['safetySettings'] as List)
                  .map((e) => SafetySetting.fromJson(e as Map<String, dynamic>))
                  .toList()
            : null,
        systemInstruction: json['systemInstruction'] != null
            ? Content.fromJson(
                json['systemInstruction'] as Map<String, dynamic>,
              )
            : null,
        generationConfig: json['generationConfig'] != null
            ? GenerationConfig.fromJson(
                json['generationConfig'] as Map<String, dynamic>,
              )
            : null,
        cachedContent: json['cachedContent'] as String?,
        labels: (json['labels'] as Map?)?.cast<String, String>(),
        store: json['store'] as bool?,
        serviceTier: json['serviceTier'] != null
            ? serviceTierFromString(json['serviceTier'] as String)
            : null,
        continuationToken: json['continuationToken'] as String?,
      );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'cacheControl': ?cacheControl?.toJson(),
    'contents': contents.map((e) => e.toJson()).toList(),
    if (tools != null) 'tools': tools!.map((e) => e.toJson()).toList(),
    if (toolConfig != null) 'toolConfig': toolConfig!.toJson(),
    if (safetySettings != null)
      'safetySettings': safetySettings!.map((e) => e.toJson()).toList(),
    if (systemInstruction != null)
      'systemInstruction': systemInstruction!.toJson(),
    if (generationConfig != null)
      'generationConfig': generationConfig!.toJson(),
    if (cachedContent != null) 'cachedContent': cachedContent,
    if (labels != null) 'labels': labels,
    if (store != null) 'store': store,
    if (serviceTier != null) 'serviceTier': serviceTierToString(serviceTier!),
    if (continuationToken != null) 'continuationToken': continuationToken,
  };

  /// Creates a copy with replaced values.
  GenerateContentRequest copyWith({
    Object? cacheControl = unsetCopyWithValue,
    Object? contents = unsetCopyWithValue,
    Object? tools = unsetCopyWithValue,
    Object? toolConfig = unsetCopyWithValue,
    Object? safetySettings = unsetCopyWithValue,
    Object? systemInstruction = unsetCopyWithValue,
    Object? generationConfig = unsetCopyWithValue,
    Object? cachedContent = unsetCopyWithValue,
    Object? labels = unsetCopyWithValue,
    Object? store = unsetCopyWithValue,
    Object? serviceTier = unsetCopyWithValue,
    Object? continuationToken = unsetCopyWithValue,
  }) {
    return GenerateContentRequest(
      cacheControl: cacheControl == unsetCopyWithValue
          ? this.cacheControl
          : cacheControl as RequestCacheControl?,
      contents: contents == unsetCopyWithValue
          ? this.contents
          : contents! as List<Content>,
      tools: tools == unsetCopyWithValue ? this.tools : tools as List<Tool>?,
      toolConfig: toolConfig == unsetCopyWithValue
          ? this.toolConfig
          : toolConfig as ToolConfig?,
      safetySettings: safetySettings == unsetCopyWithValue
          ? this.safetySettings
          : safetySettings as List<SafetySetting>?,
      systemInstruction: systemInstruction == unsetCopyWithValue
          ? this.systemInstruction
          : systemInstruction as Content?,
      generationConfig: generationConfig == unsetCopyWithValue
          ? this.generationConfig
          : generationConfig as GenerationConfig?,
      cachedContent: cachedContent == unsetCopyWithValue
          ? this.cachedContent
          : cachedContent as String?,
      labels: labels == unsetCopyWithValue
          ? this.labels
          : labels as Map<String, String>?,
      store: store == unsetCopyWithValue ? this.store : store as bool?,
      serviceTier: serviceTier == unsetCopyWithValue
          ? this.serviceTier
          : serviceTier as ServiceTier?,
      continuationToken: continuationToken == unsetCopyWithValue
          ? this.continuationToken
          : continuationToken as String?,
    );
  }
}

/// Request-level cache write policy for GenerateContent.
enum RequestCacheControl {
  /// Disable cache writes, retaining cache reads.
  off;

  /// Reads the Developer API wire representation.
  factory RequestCacheControl.fromJson(Map<String, dynamic> json) {
    if (json['mode'] != 'OFF') {
      throw const FormatException('Unsupported cache mode');
    }
    return off;
  }

  /// Serializes the Developer API cache policy.
  Map<String, dynamic> toJson() => const {'mode': 'OFF'};
}
