import 'package:googleai_dart/googleai_dart.dart';
import 'package:test/test.dart';

void main() {
  test('media and thought fragments keep their independent wire shapes', () {
    for (final (wire, type) in [
      (
        const {'type': 'image', 'data': 'AA==', 'mime_type': 'image/png'},
        ImageDelta,
      ),
      (
        const {
          'type': 'document',
          'uri': 'files/d',
          'mime_type': 'application/pdf',
        },
        DocumentDelta,
      ),
      (
        const {'type': 'thought_signature', 'signature': 'AQI='},
        ThoughtSignatureDelta,
      ),
    ]) {
      final delta = StepDeltaData.fromJson(wire);
      expect(delta.runtimeType, type);
      expect(delta.toJson(), wire);
    }
    const error = {
      'event_type': 'error',
      'error': {'message': 'unavailable', 'code': '503'},
    };
    final event = InteractionEvent.fromJson(error) as ErrorEvent;
    expect(event.error, isA<InteractionError>());
    expect(event.toJson(), error);
  });

  test('place attribution and tools use Interactions discriminators', () {
    const citation = {
      'type': 'place_citation',
      'place_id': 'p',
      'start_index': 0,
      'end_index': 1,
    };
    final annotation = Annotation.fromJson(citation);
    expect(annotation, isA<PlaceCitation>());
    expect(annotation.toJson(), citation);
    const maps = {'type': 'google_maps', 'enable_widget': false};
    const files = {
      'type': 'file_search',
      'file_search_store_names': ['stores/x'],
      'top_k': 1,
    };
    expect(InteractionTool.fromJson(maps), isA<GoogleMapsTool>());
    expect(InteractionTool.fromJson(files), isA<FileSearchTool>());
    expect(InteractionTool.fromJson(maps).toJson(), maps);
    expect(InteractionTool.fromJson(files).toJson(), files);
  });

  test('nested choice wraps allowed_tools and preserves the mode', () {
    const json = {
      'thinking_level': 'high',
      'tool_choice': {
        'allowed_tools': {
          'mode': 'any',
          'tools': ['weather'],
        },
      },
    };
    final config = InteractionGenerationConfig.fromJson(json);
    expect(config.thinkingLevel, InteractionThinkingLevel.high);
    expect(config.toolChoice, isA<InteractionToolChoice>());
    final tools = config.toolChoice!.allowedTools!;
    expect(tools, isA<AllowedTools>());
    expect(tools.mode, InteractionToolChoiceType.any);
    expect(config.copyWith().toJson(), json);
  });

  test('empty core search markers and computer-use keys survive replay', () {
    expect(ImageSearch.fromJson({}).toJson(), isEmpty);
    expect(WebSearch.fromJson({}).toJson(), isEmpty);
    const json = {
      'excludedPredefinedFunctions': ['scroll'],
    };
    expect(ComputerUse.fromJson(json).copyWith().toJson(), json);
  });
}
