@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test('public codecs preserve named schema choices', () async {
    final library = await Isolate.resolvePackageUri(
      Uri.parse('package:openai_dart/openai_dart.dart'),
    );
    final file = File.fromUri(library!.resolve('../specs/openapi.json'));
    final spec = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final components = spec['components'] as Map<String, dynamic>;
    final schemas = components['schemas'] as Map<String, dynamic>;

    void check(String schema, String Function(String) roundTrip) {
      final definition = schemas[schema]! as Map<String, dynamic>;
      final values = (definition['enum'] as List).cast<String>();
      expect(values, isNotEmpty);
      for (final value in values) {
        expect(roundTrip(value), value, reason: '$schema.$value');
      }
    }

    check(
      'BetaCallableToolAllowedCaller',
      (v) => CallableToolAllowedCaller.fromJson(v).toJson(),
    );
    check('BetaClickButtonType', (v) => ClickButton.fromJson(v).toJson());
    check('BetaDetailEnum', (v) => ImageDetail.fromJson(v).toJson());
    check(
      'BetaFunctionCallItemStatus',
      (v) => FunctionCallStatus.fromJson(v).toJson(),
    );
    check(
      'BetaFunctionCallStatus',
      (v) => FunctionCallStatus.fromJson(v).toJson(),
    );
    check('BetaImageDetail', (v) => ImageDetail.fromJson(v).toJson());
    check('BetaIncludeEnum', (v) => Include.fromJson(v).toJson());
    check('BetaMessagePhase', (v) => MessagePhase.fromJson(v).toJson());
    check('BetaMessagePhase-2', (v) => MessagePhase.fromJson(v).toJson());
    check('BetaMessageRole', (v) => MessageRole.fromJson(v).toJson());
    check(
      'BetaModerationInputType',
      (v) => ModerationInputType.fromJson(v).toJson(),
    );
    check(
      'BetaMultiAgentAction1',
      (v) => MultiAgentAction.fromJson(v).toJson(),
    );
    check(
      'BetaProgramOutputItemStatus',
      (v) => ProgramOutputStatus.fromJson(v).toJson(),
    );
    check(
      'BetaProgramOutputStatus',
      (v) => ProgramOutputStatus.fromJson(v).toJson(),
    );
    check(
      'BetaReasoningContextEffectiveEnum',
      (v) => ReasoningContext.fromJson(v).toJson(),
    );
    check(
      'BetaReasoningSummaryEnum',
      (v) => ReasoningSummary.fromJson(v).toJson(),
    );
    check(
      'BetaSearchContentType',
      (v) => SearchContentType.fromJson(v).toJson(),
    );
    check('BetaServiceTierEnum', (v) => ServiceTier.fromJson(v).toJson());
    check('BetaToolChoiceOptions', (v) => ToolChoiceMode.fromJson(v).toJson());
    check('BetaTruncationEnum', (v) => Truncation.fromJson(v).toJson());
    check('BetaVideoExecution', (v) => VideoExecution.fromJson(v).name);
    check('BetaVideoModality', (v) => VideoModality.fromJson(v).name);
    check(
      'Beta_EncodedAudioFormatType',
      (v) =>
          ResponsesAudioFormat.encoded(
                ResponsesEncodedAudioFormat.values.singleWhere(
                  (e) => e.mimeType == v,
                ),
              ).toJson()['type']
              as String,
    );
    check(
      'CyberAccessProgramParam',
      (v) => CyberAccessProgram.fromJson(v)!.toJson(),
    );
    check(
      'CyberAccessProgramResource',
      (v) => CyberAccessProgram.fromJson(v)!.toJson(),
    );
    check(
      'ReasoningContextEffectiveEnum',
      (v) => ReasoningContext.fromJson(v).toJson(),
    );
    check('ReasoningSummaryEnum', (v) => ReasoningSummary.fromJson(v).toJson());
    check('ServiceTierEnum', (v) => ServiceTier.fromJson(v).toJson());
    check('ToolChoiceOptions', (v) => ToolChoiceMode.fromJson(v).toJson());
    check('TruncationEnum', (v) => Truncation.fromJson(v).toJson());
    check(
      '_EncodedAudioFormatType',
      (v) =>
          ResponsesAudioFormat.encoded(
                ResponsesEncodedAudioFormat.values.singleWhere(
                  (e) => e.mimeType == v,
                ),
              ).toJson()['type']
              as String,
    );
    check(
      'ApplyPatchCallOutputStatusParam',
      (v) =>
          LiveInputApplyPatchCallOutputStatusParam.fromJson(v).copyWith().value,
    );
    check(
      'ApplyPatchCallStatusParam',
      (v) => LiveInputApplyPatchCallStatusParam.fromJson(v).copyWith().value,
    );
    check(
      'CallableToolAllowedCaller',
      (v) => LiveInputCallableToolAllowedCaller.fromJson(v).copyWith().value,
    );
    check(
      'ClickButtonType',
      (v) => LiveInputClickButtonType.fromJson(v).copyWith().value,
    );
    check(
      'ComputerEnvironment',
      (v) => LiveInputComputerEnvironment.fromJson(v).copyWith().value,
    );
    check(
      'ContainerMemoryLimit',
      (v) => LiveInputContainerMemoryLimit.fromJson(v).copyWith().value,
    );
    check(
      'DetailEnum',
      (v) => LiveInputDetailEnum.fromJson(v).copyWith().value,
    );
    check(
      'FileDetailEnum',
      (v) => LiveInputFileDetailEnum.fromJson(v).copyWith().value,
    );
    check(
      'FileInputDetail',
      (v) => LiveInputFileInputDetail.fromJson(v).copyWith().value,
    );
    check(
      'FunctionCallItemStatus',
      (v) => LiveInputFunctionCallItemStatus.fromJson(v).copyWith().value,
    );
    check(
      'FunctionShellCallItemStatus',
      (v) => LiveInputFunctionShellCallItemStatus.fromJson(v).copyWith().value,
    );
    check(
      'GrammarSyntax1',
      (v) => LiveInputGrammarSyntax1.fromJson(v).copyWith().value,
    );
    check(
      'ImageBackground',
      (v) => LiveInputImageBackground.fromJson(v).copyWith().value,
    );
    check(
      'ImageDetail',
      (v) => LiveInputImageDetail.fromJson(v).copyWith().value,
    );
    check(
      'ImageGenActionEnum',
      (v) => LiveInputImageGenActionEnum.fromJson(v).copyWith().value,
    );
    check(
      'ImageOutputFormat',
      (v) => LiveInputImageOutputFormat.fromJson(v).copyWith().value,
    );
    check(
      'InputFidelity',
      (v) => LiveInputFidelity.fromJson(v).copyWith().value,
    );
    check(
      'MCPToolCallStatus',
      (v) => LiveInputMCPToolCallStatus.fromJson(v).copyWith().value,
    );
    check(
      'MessagePhase',
      (v) => LiveInputMessagePhase.fromJson(v).copyWith().value,
    );
    check(
      'ProgramOutputItemStatus',
      (v) => LiveInputProgramOutputItemStatus.fromJson(v).copyWith().value,
    );
    check(
      'RankerVersionType',
      (v) => LiveInputRankerVersionType.fromJson(v).copyWith().value,
    );
    check(
      'SearchContentType',
      (v) => LiveInputSearchContentType.fromJson(v).copyWith().value,
    );
    check(
      'SearchContextSize',
      (v) => LiveInputSearchContextSize.fromJson(v).copyWith().value,
    );
    check(
      'ToolSearchExecutionType',
      (v) => LiveInputToolSearchExecutionType.fromJson(v).copyWith().value,
    );
    check(
      'WebSearchCallStatus',
      (v) => LiveInputWebSearchCallStatus.fromJson(v).copyWith().value,
    );
    expect(() => LiveInputFidelity.fromJson('future'), throwsFormatException);
  });
}
