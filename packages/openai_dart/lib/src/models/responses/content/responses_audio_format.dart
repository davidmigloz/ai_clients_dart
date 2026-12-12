import 'package:meta/meta.dart';

import '../../common/equality_helpers.dart';
import '../../common/json_helpers.dart';
import '../websocket/websocket_json_helpers.dart';

/// Encoded audio formats accepted by Responses audio inputs and buffers.
enum ResponsesEncodedAudioFormat {
  /// Waveform Audio File Format.
  wav('audio/wav'),

  /// MPEG audio.
  mp3('audio/mpeg'),

  /// MPEG-4 audio.
  m4a('audio/mp4'),

  /// WebM audio.
  webm('audio/webm'),

  /// Ogg audio.
  ogg('audio/ogg');

  const ResponsesEncodedAudioFormat(this.mimeType);

  /// Value used on the wire and in data URLs.
  final String mimeType;
}

/// Audio source format in Responses requests and echoed input.
@immutable
final class ResponsesAudioFormat {
  /// Describes a self-contained encoded audio file.
  factory ResponsesAudioFormat.encoded(ResponsesEncodedAudioFormat format) =>
      ResponsesAudioFormat._(format.mimeType, null, const {});

  /// Describes mono, signed 16-bit little-endian PCM at [sampleRate] Hz.
  factory ResponsesAudioFormat.pcm({required int sampleRate}) {
    if (sampleRate < 8000 || sampleRate > 48000) {
      throw ArgumentError('PCM sample rate must be between 8000 and 48000 Hz');
    }
    return ResponsesAudioFormat._('audio/pcm', sampleRate, const {});
  }

  const ResponsesAudioFormat._(this.type, this.sampleRate, this._raw);

  /// The media type reported by the API.
  final String type;

  /// Source sample rate in Hz when reported.
  final int? sampleRate;

  final Map<String, dynamic> _raw;

  /// Reads a format, retaining future response formats and metadata.
  factory ResponsesAudioFormat.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'ResponsesAudioFormat');
    return ResponsesAudioFormat._(
      requireJsonString(raw['type'], 'ResponsesAudioFormat.type'),
      raw['sample_rate'] == null
          ? null
          : requireJsonInt(
              raw['sample_rate'],
              'ResponsesAudioFormat.sample_rate',
            ),
      raw,
    );
  }

  /// Serializes the format for replay or inspection.
  Map<String, dynamic> toJson() => {
    ..._raw,
    'type': type,
    if (sampleRate != null) 'sample_rate': sampleRate,
  };

  /// Serializes the closed request format documented by the API.
  Map<String, dynamic> toRequestJson() {
    final rate = sampleRate;
    if (type == 'audio/pcm' && rate != null && rate >= 8000 && rate <= 48000) {
      return {'type': type, 'sample_rate': rate};
    }
    if (rate == null &&
        ResponsesEncodedAudioFormat.values.any(
          (format) => format.mimeType == type,
        )) {
      return {'type': type};
    }
    throw ArgumentError('Unsupported Responses input audio format');
  }

  @override
  bool operator ==(Object other) =>
      other is ResponsesAudioFormat && mapsDeepEqual(toJson(), other.toJson());

  @override
  int get hashCode => mapDeepHashCode(toJson());

  @override
  String toString() => 'ResponsesAudioFormat(sampleRate: $sampleRate)';
}

/// Checks standard base64 without allocating a decoded copy of the input.
bool isResponsesBase64(String value, {int offset = 0}) {
  final length = value.length;
  if (length <= offset || (length - offset) % 4 != 0) return false;

  var end = length;
  if (value.codeUnitAt(end - 1) == 61) end--;
  if (value.codeUnitAt(end - 1) == 61) end--;
  for (var index = offset; index < end; index++) {
    final unit = value.codeUnitAt(index);
    if ((unit < 65 || unit > 90) &&
        (unit < 97 || unit > 122) &&
        (unit < 48 || unit > 57) &&
        unit != 43 &&
        unit != 47) {
      return false;
    }
  }
  return true;
}
