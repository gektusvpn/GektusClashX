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
}
