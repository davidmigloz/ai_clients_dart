import 'package:meta/meta.dart';

import '../common/auto_or_value.dart';
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import 'realtime_audio_config.dart';
import 'realtime_enums.dart';
import 'realtime_reasoning.dart';
import 'realtime_tracing_config.dart';
import 'realtime_truncation.dart';

// =============================================================================
// RealtimeTool
// =============================================================================

/// A tool for realtime sessions.
@immutable
class RealtimeTool {
  /// Creates a [RealtimeTool].
  const RealtimeTool({
    required this.type,
    required this.name,
    this.description,
    this.parameters,
    this.additionalProperties = const {},
  }) : _mcp = null;

  const RealtimeTool._server(this.name, this._mcp)
    : additionalProperties = const {},
      type = 'mcp',
      description = null,
      parameters = null;

  /// Configures an MCP server. Supply filters, headers or other server options
  /// in [options]. Specify exactly one destination using the named parameters.
  /// Treat returned JSON as private.
  factory RealtimeTool.mcp({
    required String serverLabel,
    String? serverUrl,
    String? connectorId,
    String? tunnelId,
    Map<String, dynamic> options = const {},
  }) {
    final extra = freezeFiniteJsonObject(options, 'MCP options');
    if (extra.keys.any(
      const {
        'type',
        'server_label',
        'server_url',
        'connector_id',
        'tunnel_id',
        'name',
      }.contains,
    )) {
      throw const FormatException(
        'MCP identity and destination require named arguments',
      );
    }
    return RealtimeTool._server(
      serverLabel,
      Map.unmodifiable({
        ...extra,
        'type': 'mcp',
        'server_label': serverLabel,
        'server_url': ?serverUrl,
        'connector_id': ?connectorId,
        'tunnel_id': ?tunnelId,
      }),
    ).._validateServer();
  }

  static bool _validFilter(Object? value) {
    if (value is! Map<String, dynamic>) return false;
    return value.keys.every(const {'read_only', 'tool_names'}.contains) &&
        (!value.containsKey('read_only') || value['read_only'] is bool) &&
        (!value.containsKey('tool_names') || _strings(value['tool_names']));
  }

  static bool _strings(Object? value) =>
      value is List && value.every((Object? item) => item is String);

  void _validateServer() {
    final fields = _mcp!;
    const invalid = FormatException(
      'Invalid Realtime MCP server configuration',
    );
    if ((name?.trim().isEmpty ?? true) ||
        fields.containsKey('name') ||
        const [
              'server_url',
              'connector_id',
              'tunnel_id',
            ].where(fields.containsKey).length !=
            1) {
      throw invalid;
    }
    if (fields.containsKey('server_url')) {
      final url = fields['server_url'];
      final uri = url is String ? Uri.tryParse(url) : null;
      if (uri == null ||
          !const {'http', 'https'}.contains(uri.scheme) ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          uri.hasFragment ||
          url is! String ||
          RegExp(r'[\s\\]').hasMatch(url)) {
        throw invalid;
      }
    }
    if (fields.containsKey('connector_id') &&
        !const {
          'connector_dropbox',
          'connector_gmail',
          'connector_googlecalendar',
          'connector_googledrive',
          'connector_microsoftteams',
          'connector_outlookcalendar',
          'connector_outlookemail',
          'connector_sharepoint',
        }.contains(fields['connector_id'])) {
      throw invalid;
    }
    if (fields.containsKey('tunnel_id')) {
      final tunnel = fields['tunnel_id'];
      if (tunnel is! String ||
          !RegExp(r'^tunnel_[a-z0-9]{32}$').hasMatch(tunnel)) {
        throw invalid;
      }
    }
    for (final key in ['authorization', 'server_description']) {
      if (fields.containsKey(key) && fields[key] is! String) throw invalid;
    }
    final headers = fields['headers'];
    if (headers != null &&
        (headers is! Map<String, dynamic> ||
            headers.values.any((v) => v is! String))) {
      throw invalid;
    }
    final tools = fields['allowed_tools'];
    if (tools != null && !_strings(tools) && !_validFilter(tools)) {
      throw invalid;
    }
    final callers = fields['allowed_callers'];
    if (callers != null &&
        (callers is! List ||
            callers.isEmpty ||
            !callers.every(const {'direct', 'programmatic'}.contains))) {
      throw invalid;
    }
    final approval = fields['require_approval'];
    if (approval != null &&
        approval != 'always' &&
        approval != 'never' &&
        (approval is! Map<String, dynamic> ||
            !approval.keys.every(const {'always', 'never'}.contains) ||
            !approval.values.every(_validFilter))) {
      throw invalid;
    }
    if (fields.containsKey('defer_loading') &&
        fields['defer_loading'] is! bool) {
      throw invalid;
    }
  }

  /// Validates outgoing tools even when copied from a partial server response.
  Map<String, dynamic> toRequestJson() {
    if (_mcp != null) {
      _validateServer();
    } else if (type != 'function' || (name?.trim().isEmpty ?? true)) {
      throw const FormatException('Expected a function or an MCP server');
    }
    return _mcp == null ? _functionJson() : toJson();
  }

  /// Unmodeled function fields available on replay only.
  final Map<String, dynamic> additionalProperties;
  final Map<String, dynamic>? _mcp;

  /// Server configuration for MCP, including any private fields.
  Map<String, dynamic>? get mcpServer => _mcp;

  /// Creates a [RealtimeTool] from JSON.
  factory RealtimeTool.fromJson(Map<String, dynamic> json) {
    if (json['type'] == 'mcp') {
      return RealtimeTool._server(
        requireJsonString(json['server_label'], 'server_label'),
        freezeFiniteJsonObject(json, 'MCP server'),
      );
    }
    return RealtimeTool(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {
                'type',
                'name',
                'description',
                'parameters',
              }.contains(e.key) ||
              e.key == 'description' && e.value is! String ||
              e.key == 'parameters' && e.value == null)
            e.key: e.value,
      }),
      type: optionalJsonString(json, 'type', 'RealtimeTool'),
      name: optionalJsonString(json, 'name', 'RealtimeTool'),
      description: json['description'] is String
          ? json['description'] as String
          : null,
      parameters: json['parameters'] == null
          ? null
          : freezeJsonObject(
              requireJsonObject(json['parameters'], 'RealtimeTool.parameters'),
            ),
    );
  }

  /// The tool type, function or mcp.
  final String? type;

  /// The function name or MCP server label.
  final String? name;

  /// The function description.
  final String? description;

  /// The function parameters as JSON schema.
  final Map<String, dynamic>? parameters;

  /// Converts to JSON.
  Map<String, dynamic> toJson() =>
      _mcp == null ? {...additionalProperties, ..._functionJson()} : {..._mcp};
  Map<String, dynamic> _functionJson() => {
    'type': ?type,
    'name': ?name,
    if (description != null) 'description': description,
    if (parameters != null) 'parameters': parameters,
  };

  /// Returns a copy with the given fields replaced.
  ///
  /// Pass `null` for [description] or [parameters] to clear the existing value.
  RealtimeTool copyWith({
    String? type,
    String? name,
    Object? description = unsetCopyWithValue,
    Object? parameters = unsetCopyWithValue,
  }) {
    if (_mcp != null) {
      if ((type != null && type != 'mcp') ||
          !identical(description, unsetCopyWithValue) ||
          !identical(parameters, unsetCopyWithValue)) {
        throw ArgumentError('Function fields are unavailable for MCP servers');
      }
      return RealtimeTool._server(
        name ?? this.name,
        Map.unmodifiable({..._mcp, 'server_label': name ?? this.name}),
      );
    }
    return RealtimeTool(
      additionalProperties: Map.unmodifiable({
        for (final e in additionalProperties.entries)
          if ((e.key != 'description' ||
                  identical(description, unsetCopyWithValue)) &&
              (e.key != 'parameters' ||
                  identical(parameters, unsetCopyWithValue)))
            e.key: e.value,
      }),
      type: type ?? this.type,
      name: name ?? this.name,
      description: identical(description, unsetCopyWithValue)
          ? this.description
          : description as String?,
      parameters: identical(parameters, unsetCopyWithValue)
          ? this.parameters
          : parameters as Map<String, dynamic>?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTool &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          name == other.name &&
          description == other.description &&
          mapsDeepEqual(parameters, other.parameters) &&
          mapsDeepEqual(_mcp, other._mcp);

  @override
  int get hashCode => Object.hash(
    type,
    name,
    description,
    mapDeepHashCode(parameters),
    mapDeepHashCode(_mcp),
  );

  @override
  String toString() => 'RealtimeTool(<redacted>)';
}

// =============================================================================
// RealtimeSession
// =============================================================================

/// Configuration for a Realtime session.
///
/// The Realtime API enables real-time audio conversations with the model
/// using WebSockets. Audio configuration is nested under [audio]
/// (`audio.input.*` / `audio.output.*`), output modalities are configured
/// via [outputModalities], and the maximum output token cap is set on
/// [maxOutputTokens].
///
/// Historical saved prompt references remain available in [rawJson].
@immutable
class RealtimeSession {
  /// Original received session, including historical settings and partial
  /// tools. Use the GA projection in [toJson] when sending updates.
  final Map<String, dynamic> rawJson;

  /// Creates a [RealtimeSession].
  const RealtimeSession({
    this.id,
    this.object,
    this.type,
    this.model,
    this.expiresAt,
    this.audio,
    this.outputModalities,
    this.instructions,
    this.tools,
    this.toolChoice,
    this.maxOutputTokens,
    this.parallelToolCalls,
    this.reasoning,
    this.tracing,
    this.truncation,
    this.include,
  }) : rawJson = const {};
  const RealtimeSession._received({
    required this.rawJson,

    this.id,
    this.object,
    this.type,
    this.model,
    this.expiresAt,
    this.audio,
    this.outputModalities,
    this.instructions,
    this.tools,
    this.toolChoice,
    this.maxOutputTokens,
    this.parallelToolCalls,
    this.reasoning,
    this.tracing,
    this.truncation,
    this.include,
  });

  /// Creates a [RealtimeSession] from JSON.
  ///
  /// All fields are optional per the spec — server payloads include
  /// the relevant subset for the session shape (realtime vs.
  /// transcription) and partial frames omit metadata that hasn't been
  /// resolved yet.
  factory RealtimeSession.fromJson(Map<String, dynamic> source) {
    final json = freezeJsonObject(source);
    final tools = json['tools'] == null
        ? null
        : responseRows(
            json['tools'],
            'RealtimeSession.tools',
            freezeJsonObject,
          );
    return RealtimeSession._received(
      rawJson: json,
      id: json['id'] as String?,
      object: json['object'] as String?,
      type: json['type'] as String?,
      model: json['model'] is String ? json['model'] as String : null,
      expiresAt: json['expires_at'] is int ? json['expires_at'] as int : null,
      audio: json['audio'] != null
          ? RealtimeAudioConfig.fromJson(json['audio'] as Map<String, dynamic>)
          : null,
      outputModalities: _stringList(
        json['output_modalities'],
        'output_modalities',
      ),
      instructions: json['instructions'] is String
          ? json['instructions'] as String
          : null,
      tools: tools == null
          ? null
          : List.unmodifiable(tools.map(RealtimeTool.fromJson)),
      toolChoice: json['tool_choice'] != null
          ? RealtimeToolChoice.fromJson(json['tool_choice'] as Object)
          : null,
      maxOutputTokens: json['max_output_tokens'] != null
          ? InfOrInt.fromJson(json['max_output_tokens'] as Object)
          : null,
      parallelToolCalls: json['parallel_tool_calls'] as bool?,
      reasoning: json['reasoning'] != null
          ? RealtimeReasoning.fromJson(
              json['reasoning'] as Map<String, dynamic>,
            )
          : null,
      tracing: json['tracing'] != null
          ? RealtimeTracingConfig.fromJson(json['tracing'] as Object)
          : null,
      truncation: json['truncation'] != null
          ? RealtimeTruncation.fromJson(json['truncation'] as Object)
          : null,
      include: _stringList(json['include'], 'include'),
    );
  }

  static List<String>? _stringList(Object? value, String field) {
    if (value == null) return null;
    if (value is! List) {
      throw FormatException('RealtimeSession.$field: expected a list');
    }
    return List.unmodifiable([
      for (final (i, entry) in value.indexed)
        requireJsonString(entry, 'RealtimeSession.$field[$i]'),
    ]);
  }

  /// The session identifier (`sess_…`). Optional on partial frames.
  final String? id;

  /// The object type (e.g. `'realtime.session'`). Optional on partial frames.
  final String? object;

  /// The session type (`'realtime'` or `'transcription'`). Optional on
  /// partial frames.
  final String? type;

  /// The model identifier. Always present for realtime sessions; omitted
  /// for transcription sessions (which don't carry a top-level model).
  final String? model;

  /// Expiration timestamp (Unix epoch seconds). May be `null` on partial
  /// frames before the session is fully provisioned.
  final int? expiresAt;

  /// Nested audio configuration.
  final RealtimeAudioConfig? audio;

  /// Output modalities (e.g. `['audio']` or `['text']`). Defaults to
  /// `['audio']`. The server only accepts a single modality at a time.
  final List<String>? outputModalities;

  /// System instructions.
  final String? instructions;

  /// Tools available to the model.
  final List<RealtimeTool>? tools;

  /// Tool choice setting.
  final RealtimeToolChoice? toolChoice;

  /// Maximum output tokens (`'inf'` or a specific integer).
  final InfOrInt? maxOutputTokens;

  /// Whether the model may call multiple tools in parallel. Only supported by
  /// reasoning Realtime models such as `gpt-realtime-2`.
  final bool? parallelToolCalls;

  /// Reasoning configuration. Only supported by reasoning models.
  final RealtimeReasoning? reasoning;

  /// Tracing configuration.
  final RealtimeTracingConfig? tracing;

  /// Truncation configuration.
  final RealtimeTruncation? truncation;

  /// Additional fields to include in server outputs (e.g.
  /// `'item.input_audio_transcription.logprobs'`).
  final List<String>? include;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    if (object != null) 'object': object,
    if (type != null) 'type': type,
    if (model != null) 'model': model,
    if (expiresAt != null) 'expires_at': expiresAt,
    if (audio != null) 'audio': audio!.toJson(),
    if (outputModalities != null) 'output_modalities': outputModalities,
    if (instructions != null) 'instructions': instructions,
    if (tools != null) 'tools': tools!.map((t) => t.toJson()).toList(),
    if (toolChoice != null) 'tool_choice': toolChoice!.toJson(),
    if (maxOutputTokens != null) 'max_output_tokens': maxOutputTokens!.toJson(),
    if (parallelToolCalls != null) 'parallel_tool_calls': parallelToolCalls,
    if (reasoning != null) 'reasoning': reasoning!.toJson(),
    if (tracing != null) 'tracing': tracing!.toJson(),
    if (truncation != null) 'truncation': truncation!.toJson(),
    if (include != null) 'include': include,
  };

  /// Returns a copy of this [RealtimeSession] with the given fields replaced.
  ///
  /// Pass `null` for any nullable field to clear the existing value.
  RealtimeSession copyWith({
    Object? id = unsetCopyWithValue,
    Object? object = unsetCopyWithValue,
    Object? type = unsetCopyWithValue,
    Object? model = unsetCopyWithValue,
    Object? expiresAt = unsetCopyWithValue,
    Object? audio = unsetCopyWithValue,
    Object? outputModalities = unsetCopyWithValue,
    Object? instructions = unsetCopyWithValue,
    Object? tools = unsetCopyWithValue,
    Object? toolChoice = unsetCopyWithValue,
    Object? maxOutputTokens = unsetCopyWithValue,
    Object? parallelToolCalls = unsetCopyWithValue,
    Object? reasoning = unsetCopyWithValue,
    Object? tracing = unsetCopyWithValue,
    Object? truncation = unsetCopyWithValue,
    Object? include = unsetCopyWithValue,
  }) {
    final changed = <String>{
      if (!identical(id, unsetCopyWithValue)) 'id',
      if (!identical(object, unsetCopyWithValue)) 'object',
      if (!identical(type, unsetCopyWithValue)) 'type',
      if (!identical(model, unsetCopyWithValue)) 'model',
      if (!identical(expiresAt, unsetCopyWithValue)) 'expires_at',
      if (!identical(audio, unsetCopyWithValue)) 'audio',
      if (!identical(outputModalities, unsetCopyWithValue)) 'output_modalities',
      if (!identical(instructions, unsetCopyWithValue)) 'instructions',
      if (!identical(tools, unsetCopyWithValue)) 'tools',
      if (!identical(toolChoice, unsetCopyWithValue)) 'tool_choice',
      if (!identical(maxOutputTokens, unsetCopyWithValue)) 'max_output_tokens',
      if (!identical(parallelToolCalls, unsetCopyWithValue))
        'parallel_tool_calls',
      if (!identical(reasoning, unsetCopyWithValue)) 'reasoning',
      if (!identical(tracing, unsetCopyWithValue)) 'tracing',
      if (!identical(truncation, unsetCopyWithValue)) 'truncation',
      if (!identical(include, unsetCopyWithValue)) 'include',
    };
    return RealtimeSession._received(
      rawJson: Map.unmodifiable({
        for (final e in rawJson.entries)
          if (!changed.contains(e.key)) e.key: e.value,
      }),
      id: identical(id, unsetCopyWithValue) ? this.id : id as String?,
      object: identical(object, unsetCopyWithValue)
          ? this.object
          : object as String?,
      type: identical(type, unsetCopyWithValue) ? this.type : type as String?,
      model: identical(model, unsetCopyWithValue)
          ? this.model
          : model as String?,
      expiresAt: identical(expiresAt, unsetCopyWithValue)
          ? this.expiresAt
          : expiresAt as int?,
      audio: identical(audio, unsetCopyWithValue)
          ? this.audio
          : audio as RealtimeAudioConfig?,
      outputModalities: identical(outputModalities, unsetCopyWithValue)
          ? this.outputModalities
          : outputModalities as List<String>?,
      instructions: identical(instructions, unsetCopyWithValue)
          ? this.instructions
          : instructions as String?,
      tools: identical(tools, unsetCopyWithValue)
          ? this.tools
          : tools as List<RealtimeTool>?,
      toolChoice: identical(toolChoice, unsetCopyWithValue)
          ? this.toolChoice
          : toolChoice as RealtimeToolChoice?,
      maxOutputTokens: identical(maxOutputTokens, unsetCopyWithValue)
          ? this.maxOutputTokens
          : maxOutputTokens as InfOrInt?,
      parallelToolCalls: identical(parallelToolCalls, unsetCopyWithValue)
          ? this.parallelToolCalls
          : parallelToolCalls as bool?,
      reasoning: identical(reasoning, unsetCopyWithValue)
          ? this.reasoning
          : reasoning as RealtimeReasoning?,
      tracing: identical(tracing, unsetCopyWithValue)
          ? this.tracing
          : tracing as RealtimeTracingConfig?,
      truncation: identical(truncation, unsetCopyWithValue)
          ? this.truncation
          : truncation as RealtimeTruncation?,
      include: identical(include, unsetCopyWithValue)
          ? this.include
          : include as List<String>?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeSession &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          object == other.object &&
          type == other.type &&
          model == other.model &&
          expiresAt == other.expiresAt &&
          audio == other.audio &&
          listsEqual(outputModalities, other.outputModalities) &&
          instructions == other.instructions &&
          listsEqual(tools, other.tools) &&
          toolChoice == other.toolChoice &&
          maxOutputTokens == other.maxOutputTokens &&
          parallelToolCalls == other.parallelToolCalls &&
          reasoning == other.reasoning &&
          tracing == other.tracing &&
          truncation == other.truncation &&
          listsEqual(include, other.include);

  @override
  int get hashCode => Object.hash(
    id,
    object,
    type,
    model,
    expiresAt,
    audio,
    listHash(outputModalities),
    instructions,
    listHash(tools),
    toolChoice,
    maxOutputTokens,
    parallelToolCalls,
    reasoning,
    tracing,
    truncation,
    listHash(include),
  );

  @override
  String toString() =>
      'RealtimeSession(id: $id, model: $model, expiresAt: $expiresAt, '
      'audio: $audio, outputModalities: $outputModalities, '
      'instructions: $instructions, tools: $tools, toolChoice: $toolChoice, '
      'maxOutputTokens: $maxOutputTokens, '
      'parallelToolCalls: $parallelToolCalls, reasoning: $reasoning, '
      'tracing: $tracing, truncation: $truncation, include: $include)';
}
