// Standalone Dart VM microbenchmark. Pass only generated synthetic envelopes.
import 'dart:convert';
import 'dart:io';

void main(List<String> paths) {
  for (final path in paths) {
    final payload = File(path).readAsStringSync();
    int consume() => (jsonDecode(payload) as Map)['data'].length as int;
    for (var i = 0; i < 50; i++) {
      consume();
    }
    final times = <int>[];
    for (var trial = 0; trial < 5; trial++) {
      final watch = Stopwatch()..start();
      var decoded = 0;
      for (var i = 0; i < 100; i++) {
        decoded += consume();
      }
      watch.stop();
      if (decoded == 0) throw StateError('empty fixture');
      times.add(watch.elapsedMicroseconds);
    }
    times.sort();
    stdout.writeln('${path.split(Platform.pathSeparator).last} '
        '${utf8.encode(payload).length} B '
        '${(times[2] / 100).toStringAsFixed(1)} us/op');
  }
}
