import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/common/profile_candidate.dart';

void main() {
  test('staging leaves the confirmed profile unchanged until commit', () async {
    final root = await Directory.systemTemp.createTemp('profile-candidate-');
    addTearDown(() => root.delete(recursive: true));
    final profile = File('${root.path}/profile.yaml');
    await profile.writeAsString('confirmed');
    final candidate = ProfileCandidate(profile);
    await replaceProfileBytes(
        candidate.yaml, Uint8List.fromList('new'.codeUnits));
    expect(await profile.readAsString(), 'confirmed');
    await candidate.commit();
    expect(await profile.readAsString(), 'new');
    expect(await candidate.yaml.readAsString(), 'new');
    expect(await candidate.restorePrevious(), true);
    expect(await profile.readAsString(), 'confirmed');
    await candidate.commit();
    expect(await profile.readAsString(), 'new');
    expect(await candidate.previous.readAsString(), 'confirmed');
    await candidate.clear();
    expect(candidate.directory.existsSync(), false);
  });

  test('failed replacement preserves the destination and cleans staging',
      () async {
    final root = await Directory.systemTemp.createTemp('profile-candidate-');
    addTearDown(() => root.delete(recursive: true));
    final existing = await Directory('${root.path}/profile.yaml').create();
    final sentinel = File('${existing.path}/preserved');
    await sentinel.writeAsString('keep');
    await expectLater(
      replaceProfileBytes(File(existing.path), Uint8List.fromList([1])),
      throwsA(isA<FileSystemException>()),
    );
    expect(await sentinel.readAsString(), 'keep');
    expect(await root.list().length, 1);
  });

  for (final failed in [
    'snapshot',
    'yaml',
    'metadata',
    'settings',
    'complete',
    'cleanup'
  ]) {
    test('interrupted publication at $failed can resume', () async {
      final root =
          await Directory.systemTemp.createTemp('profile-publication-');
      addTearDown(() => root.delete(recursive: true));
      final yaml = File('${root.path}/profile.yaml');
      await yaml.writeAsString('A');
      final pending = ProfileCandidate(yaml);
      await replaceProfileBytes(
          pending.yaml, Uint8List.fromList('B'.codeUnits));
      await replaceProfileBytes(
          pending.metadata, Uint8List.fromList('confirmed'.codeUnits));
      final completed = <String>{};

      Future<void> run({String? fail}) {
        Future<void> step(String name,
            [Future<void> Function()? action]) async {
          if (name == fail) throw FileSystemException('injected $name failure');
          await action?.call();
          completed.add(name);
        }

        return finishProfilePublication(
          saveSnapshot: () => step('snapshot'),
          replaceYaml: () => step('yaml', pending.commit),
          saveMetadata: () => step('metadata'),
          saveSettings: () => step('settings'),
          markComplete: () => step(
              'complete',
              () => replaceProfileBytes(
                    pending.metadata,
                    Uint8List.fromList('complete'.codeUnits),
                  )),
          clearJournal: () => step('cleanup', pending.clear),
        );
      }

      await expectLater(run(fail: failed), throwsA(isA<FileSystemException>()));
      expect(await pending.exists, true);
      expect(await yaml.readAsString(), completed.contains('yaml') ? 'B' : 'A');
      expect(completed.contains('settings'),
          ['complete', 'cleanup'].contains(failed));
      expect(await pending.metadata.readAsString(),
          failed == 'cleanup' ? 'complete' : 'confirmed');

      // A restarted caller can finish without contacting the subscription
      // server or replacing the preserved predecessor.
      await run();
      expect(await pending.exists, false);
      expect(await yaml.readAsString(), 'B');
      expect(completed.length, 6);
    });
  }
}
