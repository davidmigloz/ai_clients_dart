import 'package:ollama_dart/ollama_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'version and error responses support replacement and explicit clearing',
    () {
      const version = VersionResponse(version: '0.40.26');
      const error = ErrorResponse(error: 'missing');
      expect(version.copyWith(), version);
      expect(error.copyWith(), error);
      expect(version.copyWith().hashCode, version.hashCode);
      expect(error.copyWith().hashCode, error.hashCode);
      expect(version.copyWith(version: null).toJson(), isEmpty);
      expect(error.copyWith(error: null).toJson(), isEmpty);
      expect(
        version.copyWith(version: 'old'),
        VersionResponse.fromJson(const {'version': 'old'}),
      );
      expect(
        error.copyWith(error: 'bad'),
        ErrorResponse.fromJson(const {'error': 'bad'}),
      );
    },
  );
}
