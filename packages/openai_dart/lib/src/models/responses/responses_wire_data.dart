import 'package:meta/meta.dart';

import '../common/equality_helpers.dart';

/// Holds original JSON and the keys explicitly edited on one model.
///
/// Each model owns its snapshot so the metadata follows the value across
/// isolates and through otherwise unrelated copies.
@internal
class ResponsesWireSnapshot {
  /// Records a recursively immutable original wire object.
  const ResponsesWireSnapshot(
    this.original, {
    this.declaredKeys,
    this.replaced = const {},
  });

  final Map<String, dynamic> original;
  final Set<String> replaced;
  final Set<String>? declaredKeys;
}

/// Base for models that can retain their original wire object.
abstract class ResponsesWireData {
  /// Creates a model with optional wire data owned by the package decoder.
  const ResponsesWireData({this._wire});

  final ResponsesWireSnapshot? _wire;

  /// The original immutable wire object, when captured by the decoder.
  Map<String, dynamic> get rawJson => _wire?.original ?? const {};
}

/// Value semantics for response models that compare by serialized content.
mixin ResponsesWireValue on ResponsesWireData {
  /// The effective JSON value used for serialization and equality.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponsesWireValue &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(toJson(), other.toJson());

  @override
  int get hashCode => mapDeepHashCode(toJson());
}

/// Carries the original snapshot to a copy and records fields it replaces.
ResponsesWireSnapshot? editResponsesWire(
  ResponsesWireData original,
  Set<String> replaced,
) {
  final wire = original._wire;
  if (wire == null || replaced.isEmpty) return wire;
  return ResponsesWireSnapshot(
    wire.original,
    declaredKeys: wire.declaredKeys,
    replaced: {...wire.replaced, ...replaced},
  );
}

/// Serializes an edited object, letting each replacement own its JSON subtree.
///
/// Concrete decoders that accept missing or conflicting discriminators supply
/// their fixed [type] here. The original token stays available in rawJson.
Map<String, dynamic> responsesWireJson(
  ResponsesWireData value,
  Map<String, dynamic> Function() typedJson, {
  String? type,
}) {
  final wire = value._wire;
  if (wire == null) {
    return type == null ? typedJson() : {'type': type, ...typedJson()};
  }
  if (wire.replaced.isEmpty) return {...wire.original, 'type': ?type};
  final typed = typedJson();
  return {
    for (final entry in wire.original.entries)
      if (!wire.replaced.contains(entry.key)) entry.key: entry.value,
    for (final key in wire.replaced)
      if (typed.containsKey(key)) key: typed[key],
    'type': ?type,
  };
}

/// A valid discriminator for which a typed decoder is unavailable.
///
/// Returned-item decoders can keep the enclosing object opaque. Strict
/// request decoders continue to report this as a [FormatException].
class UnsupportedResponsesDiscriminator extends FormatException {
  /// Identifies the decoder that encountered the unsupported discriminator.
  const UnsupportedResponsesDiscriminator(String context)
    : super('$context: unsupported type');
}

/// Reads a nonempty string discriminator without exposing arbitrary wire data.
String requireResponsesType(Map<String, dynamic> json, String context) {
  final type = json['type'];
  if (type is! String || type.isEmpty) {
    throw FormatException('$context.type: expected a nonempty string');
  }
  return type;
}

/// Takes an immutable snapshot of an optional decoded list.
List<T>? snapshotNullableResponsesList<T>(Iterable<T>? values) =>
    values == null ? null : List<T>.unmodifiable(values);

/// Decodes all children so a future variant cannot mask a malformed sibling.
List<T> decodeResponsesChildren<S, T>(
  Iterable<S> values,
  T Function(S) decode,
) {
  final decoded = <T>[];
  UnsupportedResponsesDiscriminator? unsupported;
  for (final value in values) {
    try {
      decoded.add(decode(value));
    } on UnsupportedResponsesDiscriminator catch (error) {
      unsupported ??= error;
    }
  }
  if (unsupported != null) throw unsupported;
  return List.unmodifiable(decoded);
}

/// Returns an individual field without serializing the rest of the model.
Object? responsesWireField(ResponsesWireData model, String key, Object? typed) {
  final wire = model._wire;
  return wire == null || wire.replaced.contains(key)
      ? typed
      : wire.original[key];
}

/// Known wire keys of a response event, when recorded by its decoder.
Set<String>? responsesWireDeclaredKeys(ResponsesWireData value) =>
    value._wire?.declaredKeys;
