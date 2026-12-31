import 'package:meta/meta.dart';

import '../../common/equality_helpers.dart';
import '../../common/json_helpers.dart';
import '../responses_wire_data.dart';
import '../tools/response_tool.dart';

/// Selects an active tool for removal or restoration without redeclaring it.
@immutable
final class ConfigurationToolRef {
  const ConfigurationToolRef._(
    this.type,
    this.name,
    this.namespace,
    this.serverLabel,
  );

  /// Selects a named function, optionally inside a namespace.
  factory ConfigurationToolRef.function(String name, {String? namespace}) =>
      ConfigurationToolRef.fromJson({
        'type': 'function',
        'name': name,
        'namespace': ?namespace,
      });

  /// Selects a custom tool, optionally inside a namespace.
  factory ConfigurationToolRef.custom(String name, {String? namespace}) =>
      ConfigurationToolRef.fromJson({
        'type': 'custom',
        'name': name,
        'namespace': ?namespace,
      });

  /// Selects a complete namespace.
  factory ConfigurationToolRef.namespace(String name) =>
      ConfigurationToolRef.fromJson({'type': 'namespace', 'name': name});

  /// Selects a server, or just [name] on that server.
  factory ConfigurationToolRef.mcp(String serverLabel, {String? name}) =>
      ConfigurationToolRef.fromJson({
        'type': 'mcp',
        'server_label': serverLabel,
        'name': ?name,
      });

  /// Selects a hosted tool by its exact wire type.
  factory ConfigurationToolRef.hosted(String type) {
    if (!_hosted.contains(type)) {
      throw const FormatException('Unknown hosted tool');
    }
    return ConfigurationToolRef._(type, null, null, null);
  }

  static const _hosted = {
    'code_interpreter',
    'programmatic_tool_calling',
    'clock',
    'tool_search',
    'file_search',
    'web_search',
    'web_search_preview',
    'web_search_preview_2025_03_11',
    'web_search_2025_08_26',
    'image_generation',
    'computer',
    'computer_use_preview',
    'shell',
    'apply_patch',
  };

  /// Parses one closed reference. Definition fields are not legal in a reference.
  factory ConfigurationToolRef.fromJson(Map<String, dynamic> json) {
    final type = requireJsonString(json['type'], 'reference.type');
    final name = optionalJsonString(json, 'name', 'reference');
    final namespace = optionalJsonString(json, 'namespace', 'reference');
    final label = optionalJsonString(json, 'server_label', 'reference');
    final valid = switch (type) {
      'function' ||
      'custom' => name != null && !json.containsKey('server_label'),
      'namespace' => name != null && json.length == 2,
      'mcp' =>
        label != null &&
            label.length <= 128 &&
            RegExp(r'^[A-Za-z][A-Za-z0-9_-]*$').hasMatch(label) &&
            !json.containsKey('namespace'),
      _ when _hosted.contains(type) => json.length == 1,
      _ => throw const UnsupportedResponsesDiscriminator(
        'ConfigurationToolRef',
      ),
    };
    if (!valid ||
        name == '' ||
        namespace == '' ||
        json.keys.any(
          (key) => !const {
            'type',
            'name',
            'namespace',
            'server_label',
          }.contains(key),
        )) {
      throw const FormatException('Invalid tool reference');
    }
    return ConfigurationToolRef._(type, name, namespace, label);
  }

  /// Wire discriminator, including dated hosted variants.
  final String type;

  /// Function, custom tool, namespace or MCP method.
  final String? name;

  /// Namespace containing the function or custom tool.
  final String? namespace;

  /// Existing MCP server selected by this reference.
  final String? serverLabel;

  /// Encodes the selector without supplying defaults.
  Map<String, dynamic> toJson() => {
    'type': type,
    'name': ?name,
    'namespace': ?namespace,
    'server_label': ?serverLabel,
  };

  @override
  bool operator ==(Object other) =>
      other is ConfigurationToolRef &&
      type == other.type &&
      name == other.name &&
      namespace == other.namespace &&
      serverLabel == other.serverLabel;

  @override
  int get hashCode => Object.hash(type, name, namespace, serverLabel);
}

/// One definition or reference in an add or replace list.
@immutable
final class ConfigurationToolEntry {
  const ConfigurationToolEntry._(this._json);

  /// Declares a supported Responses tool. The wire value is snapshotted.
  factory ConfigurationToolEntry.definition(ResponseTool tool) =>
      ConfigurationToolEntry.fromJson({'definition': tool.toRequestJson()});

  /// Restores a previously declared tool.
  factory ConfigurationToolEntry.reference(ConfigurationToolRef ref) =>
      ConfigurationToolEntry._(freezeJsonObject({'reference': ref.toJson()}));

  /// Decodes a closed entry and retains optional fields on its definition.
  factory ConfigurationToolEntry.fromJson(Map<String, dynamic> json) {
    if (json.length != 1) {
      throw const FormatException('Expected one definition or reference');
    }
    if (json.containsKey('reference')) {
      return ConfigurationToolEntry.reference(
        ConfigurationToolRef.fromJson(
          requireJsonObject(json['reference'], 'reference'),
        ),
      );
    }
    final definition = requireJsonObject(json['definition'], 'definition');
    if (definition['type'] == 'local_shell') {
      throw const FormatException('Local shell is not a configuration tool');
    }
    ResponseTool.fromJson(definition);
    return ConfigurationToolEntry._(
      freezeFiniteJsonObject(json, 'configuration entry'),
    );
  }

  final Map<String, dynamic> _json;

  /// Typed definition if this entry declares a tool.
  ResponseTool? get definition => _json['definition'] == null
      ? null
      : ResponseTool.fromJson(
          requireJsonObject(_json['definition'], 'definition'),
        );

  /// Typed selector if this entry restores an existing tool.
  ConfigurationToolRef? get reference => _json['reference'] == null
      ? null
      : ConfigurationToolRef.fromJson(
          requireJsonObject(_json['reference'], 'reference'),
        );

  bool _selects(ConfigurationToolRef target) {
    final selector = reference;
    if (selector != null) return selector == target;
    final tool = requireJsonObject(_json['definition'], 'definition');
    if (tool['type'] != target.type) return false;
    return switch (target.type) {
      'function' ||
      'custom' ||
      'namespace' => tool['name'] == target.name && target.namespace == null,
      'mcp' =>
        tool['server_label'] == target.serverLabel && target.name == null,
      _ => true,
    };
  }

  Map<String, dynamic> _toRequestJson() {
    final value = _json['definition'];
    if (value is Map<String, dynamic> && value['type'] == 'file_search') {
      definition!.toRequestJson();
    }
    if (value is Map<String, dynamic> &&
        (value['type'] == 'web_search_preview' ||
            value['type'] == 'web_search_preview_2025_03_11')) {
      return {
        'definition': {...value}..remove('search_content_types'),
      };
    }
    return _json;
  }

  /// Original entry. May contain private tool credentials.
  Map<String, dynamic> toJson() => _json;

  @override
  bool operator ==(Object other) =>
      other is ConfigurationToolEntry && mapsDeepEqual(_json, other._json);

  @override
  int get hashCode => mapDeepHashCode(_json);
}

/// Changes tools from this input item onward without rewriting the prompt prefix.
@immutable
final class ConfigurationToolUpdate {
  /// Replaces all active tools. An empty list clears them.
  ConfigurationToolUpdate.replace(List<ConfigurationToolEntry> entries)
    : replace = List.unmodifiable(entries),
      add = null,
      remove = null;

  /// Adds or restores entries and/or disables existing tools.
  /// Use distinct targets. Server-side resolution accounts for earlier items.
  ConfigurationToolUpdate.incremental({
    List<ConfigurationToolEntry>? add,
    List<ConfigurationToolRef>? remove,
  }) : replace = null,
       add = add == null ? null : List.unmodifiable(add),
       remove = remove == null ? null : List.unmodifiable(remove) {
    if (add == null && remove == null) {
      throw const FormatException('Expected add or remove');
    }
    if (add != null &&
        remove != null &&
        add.any((entry) => remove.any(entry._selects))) {
      throw const FormatException('Cannot add and remove the same tool');
    }
  }

  /// Parses one of the mutually exclusive update shapes.
  factory ConfigurationToolUpdate.fromJson(Map<String, dynamic> json) {
    List<T> read<T>(String key, T Function(Map<String, dynamic>) decode) {
      final values = json[key];
      if (values is! List<dynamic>) {
        throw FormatException('Expected a list for $key');
      }
      return values
          .map((value) => decode(requireJsonObject(value, key)))
          .toList();
    }

    if (json.containsKey('replace') && json.length == 1) {
      return ConfigurationToolUpdate.replace(
        read('replace', ConfigurationToolEntry.fromJson),
      );
    }
    if (json.keys.any((key) => key != 'add' && key != 'remove')) {
      throw const FormatException('Invalid tool update');
    }
    return ConfigurationToolUpdate.incremental(
      add: json.containsKey('add')
          ? read('add', ConfigurationToolEntry.fromJson)
          : null,
      remove: json.containsKey('remove')
          ? read('remove', ConfigurationToolRef.fromJson)
          : null,
    );
  }

  /// Entire replacement set or null for incremental changes.
  final List<ConfigurationToolEntry>? replace;

  /// Newly active entries.
  final List<ConfigurationToolEntry>? add;

  /// References to disable.
  final List<ConfigurationToolRef>? remove;

  /// Excludes preview search fields supplied only by the service.
  Map<String, dynamic> toRequestJson() => {
    'replace': ?replace?.map((e) => e._toRequestJson()).toList(),
    'add': ?add?.map((e) => e._toRequestJson()).toList(),
    'remove': ?remove?.map((e) => e.toJson()).toList(),
  };

  /// Encodes only the requested operations, retaining empty lists.
  Map<String, dynamic> toJson() => {
    'replace': ?replace?.map((e) => e.toJson()).toList(),
    'add': ?add?.map((e) => e.toJson()).toList(),
    'remove': ?remove?.map((e) => e.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      other is ConfigurationToolUpdate &&
      listsEqual(add, other.add) &&
      listsEqual(remove, other.remove) &&
      listsEqual(replace, other.replace);

  @override
  int get hashCode =>
      Object.hash(listHash(add), listHash(remove), listHash(replace));
}
