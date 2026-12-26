import 'dart:io';

import 'package:skills_lint/skills_lint.dart';
import 'package:test/test.dart';

void main() {
  test('consumer skills are installable and pass skills_lint', () async {
    final root = File('skills_lint.yaml').existsSync()
        ? Directory.current
        : Directory('packages/googleai_dart');
    final config = await ConfigParser.loadConfig(
      path: '${root.path}/skills_lint.yaml',
    );
    expect(config.parsingErrors, isEmpty);
    expect(config.directoryConfigs, isNotEmpty);

    // The CLI skips a bare package name even when skills_lint accepts it.
    final skills = Directory(
      '${root.path}/skills',
    ).listSync(followLinks: false).whereType<Directory>();
    String skillName(Directory dir) =>
        dir.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    final names = skills.map(skillName);
    expect(names, everyElement(startsWith('googleai-dart-')));
    expect(
      names,
      unorderedEquals([
        'googleai-dart-setup',
        'googleai-dart-gemini',
        'googleai-dart-live',
        'googleai-dart-retrieval',
        'googleai-dart-error-handling',
      ]),
    );
    for (final dir in skills) {
      final name = skillName(dir);
      final lines = File('${dir.path}/SKILL.md').readAsLinesSync();
      expect(lines.first, '---', reason: name);
      final frontmatter = lines.skip(1).takeWhile((line) => line != '---');
      expect(frontmatter, contains('name: $name'), reason: name);
      expect(
        frontmatter,
        containsAllInOrder(['metadata:', '  install-from: package']),
        reason: name,
      );
    }
    expect(await validateSkills(config: config), isTrue);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
