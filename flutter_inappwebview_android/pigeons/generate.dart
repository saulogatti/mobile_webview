// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:io';

/// Generates every Pigeon schema in `pigeons/` (see `pigeons/README.md`).
///
/// Each module has its own `pigeons/<module>_api.dart` with its own
/// `dartOut`/`javaOut`, and only runs through `pigeon`.
Future<void> main() async {
  for (final input in _schemaInputs()) {
    await _dart(['run', 'pigeon', '--input', input]);
  }
  // Pigeon writes unformatted Dart; format every generated file so a rerun
  // does not churn modules that did not change.
  await _dart(['format', 'lib/src/pigeon']);
}

/// The typed module schemas, in name order.
List<String> _schemaInputs() {
  return Directory('pigeons')
      .listSync()
      .whereType<File>()
      .map((file) => file.uri.pathSegments.last)
      .where((name) => name.endsWith('_api.dart'))
      .map((name) => 'pigeons/$name')
      .toList()
    ..sort();
}

Future<void> _dart(List<String> arguments) async {
  final result = await Process.run(Platform.resolvedExecutable, arguments);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  if (result.exitCode != 0) {
    throw StateError('dart ${arguments.join(' ')} exited ${result.exitCode}');
  }
}
