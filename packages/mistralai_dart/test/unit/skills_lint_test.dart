import 'dart:io';

import 'package:skills_lint/skills_lint.dart';
import 'package:test/test.dart';

void main() {
  test('consumer skills are installable and pass skills_lint', () async {
    final root = File('skills_lint.yaml').existsSync()
        ? Directory.current
        : Directory('packages/mistralai_dart');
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
    expect(names, everyElement(startsWith('mistralai-dart-')));
    expect(
      names,
      unorderedEquals([
        'mistralai-dart-setup',
        'mistralai-dart-chat',
        'mistralai-dart-responses',
        'mistralai-dart-ocr',
        'mistralai-dart-error-handling',
      ]),
    );
    for (final dir in skills) {
      final file = File('${dir.path}/SKILL.md');
      expect(file.existsSync(), isTrue, reason: dir.path);
      // A Git-only skill can pass skills_lint but be skipped by the installer.
      final lines = file.readAsLinesSync();
      expect(lines.first, '---', reason: file.path);
      final header = lines.skip(1).takeWhile((line) => line != '---');
      expect(header, contains('name: ${skillName(dir)}'), reason: file.path);
      expect(
        header.join('\n'),
        matches(
          RegExp(r'^metadata:\n  install-from: package$', multiLine: true),
        ),
        reason: file.path,
      );
    }
    expect(await validateSkills(config: config), isTrue);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
