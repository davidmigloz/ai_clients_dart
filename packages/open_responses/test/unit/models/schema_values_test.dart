@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:open_responses/open_responses.dart';
import 'package:test/test.dart';

void main() {
  test('public codecs preserve named schema choices', () async {
    final library = await Isolate.resolvePackageUri(
      Uri.parse('package:open_responses/open_responses.dart'),
    );
    final file = File.fromUri(library!.resolve('../specs/openapi.json'));
    final spec = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final components = spec['components'] as Map<String, dynamic>;
    final schemas = components['schemas'] as Map<String, dynamic>;

    // Keep the provider compatibility exception tied to the exact contract.
    final error = schemas['ErrorPayload']! as Map<String, dynamic>;
    final fields = error['properties']! as Map<String, dynamic>;
    expect(error['required'], contains('type'));
    expect((fields['type']! as Map<String, dynamic>)['type'], 'string');
    for (final type in ['provider', null]) {
      final json = {
        'type': type,
        'message': 'failed',
        'param': null,
        'code': null,
      };
      final parsed = ErrorPayload.fromJson(json);
      expect(parsed.hasType, isTrue);
      expect(parsed.copyWith().toJson(), json);
    }
    final sparse = ErrorPayload.fromJson(const {'message': 'failed'});
    expect(sparse.type, 'error');
    expect(sparse.copyWith().toJson(), {'message': 'failed'});

    void check(String schema, String Function(String) roundTrip) {
      final definition = schemas[schema]! as Map<String, dynamic>;
      final values = (definition['enum'] as List).cast<String>();
      expect(values, isNotEmpty);
      for (final value in values) {
        expect(roundTrip(value), value, reason: '$schema.$value');
      }
    }

    check('DetailEnum', (v) => ImageDetail.fromJson(v).toJson());
    check('FunctionCallItemStatus', (v) => ItemStatus.fromJson(v).toJson());
    check(
      'FunctionCallOutputStatusEnum',
      (v) => FunctionCallStatus.fromJson(v).toJson(),
    );
    check('FunctionCallStatus', (v) => FunctionCallStatus.fromJson(v).toJson());
    check('ImageDetail', (v) => ImageDetail.fromJson(v).toJson());
    check('IncludeEnum', (v) => Include.fromJson(v).toJson());
    check('MessageRole', (v) => MessageRole.fromJson(v).toJson());
    check('MessageStatus', (v) => ItemStatus.fromJson(v).toJson());
    check('ReasoningEffortEnum', (v) => ReasoningEffort.fromJson(v).toJson());
    check('ReasoningSummaryEnum', (v) => ReasoningSummary.fromJson(v).toJson());
    check('ServiceTierEnum', (v) => ServiceTier.fromJson(v).toJson());
    check('ToolChoiceValueEnum', (v) => ToolChoiceMode.fromJson(v).toJson());
    check('TruncationEnum', (v) => Truncation.fromJson(v).toJson());
    check('VerbosityEnum', (v) => Verbosity.fromJson(v).toJson());
  });
}
