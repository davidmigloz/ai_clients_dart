import 'package:meta/meta.dart';

import '../common/json_helpers.dart';
import 'responses_wire_data.dart';

/// An existing conversation to which the server appends the completed turn.
///
/// Use [ConversationParam.id] for the short form or [ConversationParam.reference]
/// for an object. Do not combine either with a previous response ID.
@immutable
final class ConversationParam {
  /// Sends the ID as a string.
  const ConversationParam.id(this.id) : _reference = null, _object = false;

  /// Sends a conversation object containing the ID.
  const ConversationParam.reference(this.id)
    : _reference = null,
      _object = true;

  ConversationParam._(ResponseConversation reference)
    : id = reference.id,
      _reference = reference,
      _object = true;

  /// Parses either supported form, preserving object extensions.
  factory ConversationParam.fromJson(Object? value) => value is String
      ? ConversationParam.id(value)
      : ConversationParam._(
          ResponseConversation.fromJson(
            requireJsonObject(value, 'ConversationParam'),
          ),
        );

  /// The ID in either form.
  final String id;
  final ResponseConversation? _reference;
  final bool _object;

  /// Encodes the original reference form.
  Object toJson() =>
      _object ? (_reference ?? ResponseConversation(id: id)).toJson() : id;

  /// Changes the ID while keeping the reference form.
  ConversationParam copyWith({String? id}) => _object
      ? ConversationParam._(
          (_reference ?? ResponseConversation(id: this.id)).copyWith(id: id),
        )
      : ConversationParam.id(id ?? this.id);

  @override
  bool operator ==(Object other) =>
      other is ConversationParam &&
      id == other.id &&
      _object == other._object &&
      (!_object ||
          (_reference ?? ResponseConversation(id: id)) ==
              (other._reference ?? ResponseConversation(id: other.id)));

  @override
  int get hashCode => Object.hash(id, _object);
  @override
  String toString() => 'ConversationParam([REDACTED])';
}

/// The conversation that received this response's input and output items.
@immutable
final class ResponseConversation extends ResponsesWireData
    with ResponsesWireValue {
  /// Creates a reference to an existing conversation.
  const ResponseConversation({required this.id});

  ResponseConversation._(this.id, ResponsesWireSnapshot? wire)
    : super(wire: wire);

  /// Reads the reference and retains future fields on unrelated edits.
  factory ResponseConversation.fromJson(Map<String, dynamic> json) =>
      ResponseConversation._(
        requireJsonString(json['id'], 'ResponseConversation.id'),
        ResponsesWireSnapshot(
          freezeFiniteJsonObject(json, 'ResponseConversation'),
        ),
      );

  /// The conversation ID.
  final String id;

  /// Changes only the supplied fields.
  ResponseConversation copyWith({String? id}) => ResponseConversation._(
    id ?? this.id,
    editResponsesWire(this, {if (id != null) 'id'}),
  );

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, () => {'id': id});

  @override
  String toString() => 'ResponseConversation([REDACTED])';
}
