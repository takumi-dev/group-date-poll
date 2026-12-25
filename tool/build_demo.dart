import 'dart:convert';
import 'dart:io';

/// Run from the package root with the Dart SDK bundled with Flutter.
Future<void> main() async {
  final dart = Platform.resolvedExecutable;
  final dir = await Directory.systemTemp.createTemp('demo_');
  try {
    final code = File('${dir.path}/solver.js');
    final build = await Process.run(dart, [
      'compile',
      'js',
      '-O2',
      '--no-source-maps',
      'tool/playground.dart',
      '-o',
      code.path
    ]);
    if (build.exitCode != 0)
      throw StateError('${build.stdout}\n${build.stderr}');
    final license =
        File.fromUri(File(dart).parent.parent.uri.resolve('LICENSE'));
    // Embed the README examples so they can be copied offline.
    final examples = <String, String>{};
    for (final name in ['timeline', 'tickets']) {
      final source = await File('example/lib/$name.dart').readAsString();
      examples[name] = source.substring(source.indexOf('///'));
    }
    final html = (await File('tool/demo.html').readAsString())
        .replaceFirst('<!-- SDK-LICENSE -->',
            '<!--\n${await license.readAsString()}\n-->')
        .replaceFirst(
            '/* EXAMPLES */', jsonEncode(examples).replaceAll('<', r'\u003c'))
        .replaceFirst('/* DART-SOLVER */', await code.readAsString());
    await Directory('docs').create(recursive: true);
    await File('docs/index.html').writeAsString(html);
  } finally {
    await dir.delete(recursive: true);
  }
}
