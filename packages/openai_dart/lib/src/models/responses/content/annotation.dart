import 'package:meta/meta.dart';

import '../../common/json_helpers.dart';
import '../responses_wire_data.dart';
import '../websocket/websocket_json_helpers.dart';

/// Annotation for output content (citations, etc.).
///
/// See [UrlCitation], [FileCitation], [ContainerFileCitation], and
/// [FilePathAnnotation].
sealed class Annotation extends ResponsesWireData with ResponsesWireValue {
  /// Creates an [Annotation].
  const Annotation({super.wire});

  /// Creates an [Annotation] from JSON.
  factory Annotation.fromJson(Map<String, dynamic> json) {
    final type = requireResponsesType(json, 'Annotation');
    return switch (type) {
      'url_citation' => UrlCitation.fromJson(json),
      'file_citation' => FileCitation.fromJson(json),
      'container_file_citation' => ContainerFileCitation.fromJson(json),
      'file_path' => FilePathAnnotation.fromJson(json),
      _ => UnknownAnnotation.fromJson(json),
    };
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson();
}

/// URL citation annotation.
@immutable
class UrlCitation extends Annotation {
  /// The start index in the text.
  final int startIndex;

  /// The end index in the text.
  final int endIndex;

  /// The cited URL.
  final String url;

  /// The title of the cited resource.
  final String title;

  /// Creates a [UrlCitation].
  const UrlCitation({
    super.wire,
    required this.startIndex,
    required this.endIndex,
    required this.url,
    required this.title,
  });

  /// Creates a [UrlCitation] from JSON.
  factory UrlCitation.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'UrlCitation');
    return UrlCitation(
      startIndex: json['start_index'] as int,
      endIndex: json['end_index'] as int,
      url: json['url'] as String,
      title: json['title'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'url_citation');

  Map<String, dynamic> _typedJson() => {
    'start_index': startIndex,
    'end_index': endIndex,
    'url': url,
    'title': title,
  };

  @override
  String toString() =>
      'UrlCitation(startIndex: $startIndex, endIndex: $endIndex, url: $url, title: $title)';
}

/// File citation annotation.
@immutable
class FileCitation extends Annotation {
  /// The index in the text where the citation occurs.
  final int index;

  /// The cited file ID.
  final String fileId;

  /// The filename.
  final String filename;

  /// Creates a [FileCitation].
  const FileCitation({
    super.wire,
    required this.index,
    required this.fileId,
    required this.filename,
  });

  /// Creates a [FileCitation] from JSON.
  factory FileCitation.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'FileCitation');
    return FileCitation(
      index: json['index'] as int,
      fileId: json['file_id'] as String,
      filename: json['filename'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'file_citation');

  Map<String, dynamic> _typedJson() => {
    'index': index,
    'file_id': fileId,
    'filename': filename,
  };

  @override
  String toString() =>
      'FileCitation(index: $index, fileId: $fileId, filename: $filename)';
}

/// Container file citation annotation.
@immutable
class ContainerFileCitation extends Annotation {
  /// The container ID.
  final String containerId;

  /// The cited file ID.
  final String fileId;

  /// The start index in the text.
  final int startIndex;

  /// The end index in the text.
  final int endIndex;

  /// The filename.
  final String filename;

  /// Creates a [ContainerFileCitation].
  const ContainerFileCitation({
    super.wire,
    required this.containerId,
    required this.fileId,
    required this.startIndex,
    required this.endIndex,
    required this.filename,
  });

  /// Creates a [ContainerFileCitation] from JSON.
  factory ContainerFileCitation.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ContainerFileCitation');
    return ContainerFileCitation(
      containerId: json['container_id'] as String,
      fileId: json['file_id'] as String,
      startIndex: json['start_index'] as int,
      endIndex: json['end_index'] as int,
      filename: json['filename'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'container_file_citation');

  Map<String, dynamic> _typedJson() => {
    'container_id': containerId,
    'file_id': fileId,
    'start_index': startIndex,
    'end_index': endIndex,
    'filename': filename,
  };

  @override
  String toString() =>
      'ContainerFileCitation(containerId: $containerId, fileId: $fileId, startIndex: $startIndex, endIndex: $endIndex, filename: $filename)';
}

/// File path annotation.
@immutable
class FilePathAnnotation extends Annotation {
  /// The start index in the text.
  final int? startIndex;

  /// The end index in the text.
  final int? endIndex;

  /// The file path.
  final String? filePath;

  /// ID of the generated file, when returned in the Responses API shape.
  final String? fileId;

  /// Position of the file reference, when returned with a file ID.
  final int? index;

  /// Creates a [FilePathAnnotation].
  const FilePathAnnotation({
    super.wire,
    required int this.startIndex,
    required int this.endIndex,
    required String this.filePath,
  }) : fileId = null,
       index = null;

  /// Creates the Responses API form of a file path annotation.
  const FilePathAnnotation.byId({
    required String this.fileId,
    required int this.index,
    super.wire,
  }) : startIndex = null,
       endIndex = null,
       filePath = null;

  /// Creates a [FilePathAnnotation] from JSON.
  factory FilePathAnnotation.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'FilePathAnnotation');
    if (json['file_id'] is String && json['index'] is int) {
      return FilePathAnnotation.byId(
        fileId: json['file_id'] as String,
        index: json['index'] as int,
        wire: ResponsesWireSnapshot(json),
      );
    }
    return FilePathAnnotation(
      startIndex: requireJsonInt(
        json['start_index'],
        'FilePathAnnotation.start_index',
      ),
      endIndex: requireJsonInt(
        json['end_index'],
        'FilePathAnnotation.end_index',
      ),
      filePath: requireJsonString(
        json['file_path'],
        'FilePathAnnotation.file_path',
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'file_path');

  Map<String, dynamic> _typedJson() => {
    if (fileId != null) 'file_id': fileId,
    if (index != null) 'index': index,
    if (startIndex != null) 'start_index': startIndex,
    if (endIndex != null) 'end_index': endIndex,
    if (filePath != null) 'file_path': filePath,
  };

  @override
  String toString() =>
      'FilePathAnnotation(index: $index, startIndex: $startIndex, endIndex: $endIndex)';
}

/// An opaque annotation with a discriminator the SDK cannot interpret.
final class UnknownAnnotation extends Annotation {
  /// Creates an opaque value from an original wire object.
  factory UnknownAnnotation.fromJson(Map<String, dynamic> json) {
    requireResponsesType(json, 'UnknownAnnotation');
    return UnknownAnnotation._(
      wire: ResponsesWireSnapshot(
        snapshotResponsesJson(json, 'UnknownAnnotation'),
      ),
    );
  }

  UnknownAnnotation._({super.wire});

  /// The original type discriminator.
  String get type => rawJson['type'] as String;

  @override
  Map<String, dynamic> toJson() => {...rawJson};

  @override
  String toString() => 'UnknownAnnotation(${rawJson.length} keys)';
}
