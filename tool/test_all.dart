import 'dart:convert';
import 'dart:io';

/// Runs every test of `test/` in a few bundles, so Flutter compiles a few files
/// instead of one per test file: about 1 minute instead of 3.5.
///
/// Usage, from the project root: `dart run tool/test_all.dart [bundles]` (6).
///
/// The files of a bundle share one isolate. If a test fails here, run its file
/// alone with `flutter test <file>` to confirm. File-level annotations
/// (`@Tags`, `@Timeout`) and a `flutter_test_config.dart` do not apply here.
/// A font that a test loads stays for the rest of its isolate, so the files with
/// a `FontLoader` run last in their bundle.
Future<void> main(List<String> args) async {
  final count = args.isEmpty ? 6 : int.parse(args.first);
  final files = [
    for (final entity in Directory('test').listSync(recursive: true))
      if (entity is File && entity.path.endsWith('_test.dart'))
        entity.path.replaceAll(r'\', '/'),
  ]..sort();

  final bundles = Directory('build/test_bundles');
  if (bundles.existsSync()) bundles.deleteSync(recursive: true);
  bundles.createSync(recursive: true);
  for (var b = 0; b < count; b++) {
    final own = [for (var i = b; i < files.length; i += count) files[i]];
    if (own.isEmpty) continue;
    final part = [
      ...own.where((file) => !_loadsFont(file)),
      ...own.where(_loadsFont),
    ];
    File('${bundles.path}/bundle_${b}_test.dart').writeAsStringSync(
      [
        "import 'package:flutter_test/flutter_test.dart';",
        for (final (i, file) in part.indexed) "import '../../$file' as t$i;",
        'void main() {',
        for (final (i, file) in part.indexed) "  group('$file', t$i.main);",
        '}',
        '',
      ].join('\n'),
    );
  }

  final log = File('build/test_all.log');
  final result = await Process.run(
    'flutter',
    ['test', '-j', '$count', bundles.path],
    runInShell: true,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  bundles.deleteSync(recursive: true);

  final output = '${result.stdout}${result.stderr}';
  log.writeAsStringSync(output);
  final lines = [
    for (final line in output.split(RegExp(r'[\r\n]+')))
      if (line.trim().isNotEmpty) line,
  ];
  lines.where((line) => line.endsWith('[E]')).forEach(stdout.writeln);
  stdout
    ..writeln(lines.lastOrNull ?? 'No output')
    ..writeln('${files.length} files, full output in ${log.path}');
  exitCode = result.exitCode;
}

bool _loadsFont(String file) =>
    File(file).readAsStringSync().contains('FontLoader(');
