import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('Dart examples in consumer skills analyze offline', () async {
    final root = File('skills_lint.yaml').existsSync()
        ? Directory.current
        : Directory('packages/anthropic_sdk_dart').absolute;
    final project = Directory.systemTemp.createTempSync(
      'anthropic_skill_examples_',
    );
    addTearDown(() => project.deleteSync(recursive: true));

    // Mirror only the dependencies the skills tell consumers to add.
    File('${project.path}/pubspec.yaml').writeAsStringSync('''
name: skill_examples
environment:
  sdk: ^3.12.0
dependencies:
  anthropic_sdk_dart:
    path: ${jsonEncode(root.path)}
  http: ^1.6.0
''');
    File('${project.path}/analysis_options.yaml').writeAsStringSync('''
analyzer:
  errors:
    depend_on_referenced_packages: error
linter:
  rules:
    - depend_on_referenced_packages
''');

    final lib = Directory('${project.path}/lib')..createSync();
    final sources = <String, String>{};
    final fence = RegExp(r'^(`{3,}|~{3,})\s*dart\s*$', caseSensitive: false);
    final skills = Directory('${root.path}/skills');
    for (final file
        in skills
            .listSync(recursive: true, followLinks: false)
            .whereType<File>()) {
      if (!file.path.endsWith('.md')) continue;
      final path = file.path.substring(root.path.length + 1);
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final opening = fence.firstMatch(lines[i].trim());
        if (opening == null) continue;
        final marker = opening[1]!;
        final closing = RegExp('^${marker[0]}{${marker.length},}\$');
        // Put <!-- dart-fragment --> immediately above a statements-only
        // fence to add the public import and one async function taking client.
        final fragment =
            i > 0 && lines[i - 1].trim() == '<!-- dart-fragment -->';
        final start = ++i;
        while (i < lines.length && !closing.hasMatch(lines[i].trim())) {
          i++;
        }
        final source = '$path:${start + 1}';
        if (i == lines.length) fail('Unclosed Dart fence at $source');
        final body = lines.sublist(start, i).join('\n');
        expect(body.trim(), isNotEmpty, reason: source);
        final name = 'example_${sources.length}.dart';
        sources[name] = source;
        File('${lib.path}/$name').writeAsStringSync(
          fragment
              ? "import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';\n"
                    'Future<void> example(AnthropicClient client) async {\n$body\n}\n'
              : '$body\n',
        );
      }
    }
    expect(sources, isNotEmpty);

    Future<void> run(List<String> arguments) async {
      final result = await Process.run(
        Platform.resolvedExecutable,
        arguments,
        workingDirectory: project.path,
      );
      if (result.exitCode != 0) {
        final locations = sources.entries
            .map((e) => '${e.key} -> ${e.value}')
            .join('\n');
        fail(
          'dart ${arguments.join(' ')} failed:\n${result.stdout}\n${result.stderr}\n$locations',
        );
      }
    }

    await run(['pub', 'get', '--offline']);
    await run(['analyze']);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
