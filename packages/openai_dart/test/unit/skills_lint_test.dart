import 'dart:io';

import 'package:skills_lint/skills_lint.dart';
import 'package:test/test.dart';

void main() {
  test('consumer skills are installable and pass skills_lint', () async {
    final root = File('skills_lint.yaml').existsSync()
        ? Directory.current
        : Directory('packages/openai_dart');
    final config = await ConfigParser.loadConfig(
      path: '${root.path}/skills_lint.yaml',
    );
    expect(config.parsingErrors, isEmpty);
    expect(config.directoryConfigs, isNotEmpty);

    // The CLI skips a bare package name even when skills_lint accepts it.
    final skills = Directory(
      '${root.path}/skills',
    ).listSync(followLinks: false).whereType<Directory>();
    final names = skills.map(
      (dir) => dir.uri.pathSegments.lastWhere((s) => s.isNotEmpty),
    );
    expect(names, everyElement(startsWith('openai-dart-')));
    expect(
      names,
      unorderedEquals([
        'openai-dart-setup',
        'openai-dart-responses',
        'openai-dart-error-handling',
      ]),
    );
    for (final dir in skills) {
      expect(
        File('${dir.path}/SKILL.md').existsSync(),
        isTrue,
        reason: dir.path,
      );
    }
    expect(await validateSkills(config: config), isTrue);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
