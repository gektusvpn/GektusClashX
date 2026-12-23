// Keep filesystem metadata checks asynchronous on the UI isolate.
// ignore_for_file: avoid_slow_async_io

import 'dart:io';
import 'dart:typed_data';

/// A definite rejection before the core has published the candidate.
/// Keep provider names and raw configuration details out of user messages.
class ProfileResourceException implements Exception {
  const ProfileResourceException();

  static const prefix = 'profile resource preparation:';
}

/// The destination is only replaced after the complete candidate was flushed.
Future<void> replaceProfileBytes(File destination, Uint8List bytes) =>
    _replaceProfileFile(destination, (file) async {
      await file.writeAsBytes(bytes, flush: true);
    });

Future<void> _replaceProfileFile(
    File destination, Future<void> Function(File) write) async {
  await destination.parent.create(recursive: true);
  final staging = await destination.parent.createTemp('.profile-');
  try {
    final file = File('${staging.path}/content');
    await write(file);
    await file.rename(destination.path);
  } finally {
    await staging.delete(recursive: true);
  }
}

/// Stores at most one candidate per profile beside the confirmed YAML.
class ProfileCandidate {
  ProfileCandidate(this.destination);
  final File destination;

  Future<bool> get exists async =>
      (await metadata.stat()).type == FileSystemEntityType.file;

  Directory get directory => Directory('${destination.path}.pending');
  File get yaml => File('${directory.path}/subscription');
  File get previous => File('${directory.path}/previous');
  File get metadata => File('${directory.path}/metadata.json');

  Future<void> clear() async {
    if ((await directory.stat()).type == FileSystemEntityType.directory) {
      await directory.delete(recursive: true);
    }
  }

  Future<void> commit() async {
    if ((await destination.stat()).type == FileSystemEntityType.file &&
        (await previous.stat()).type != FileSystemEntityType.file) {
      await _replaceProfileFile(
          previous, (file) => _copyAndFlush(destination, file));
    }
    // Keep the original checked candidate while finishing metadata and
    // cold-start writes. Neither copy requires buffering the YAML in Dart.
    await _replaceProfileFile(destination, (file) => _copyAndFlush(yaml, file));
  }

  Future<bool> restorePrevious() async {
    if ((await previous.stat()).type != FileSystemEntityType.file) {
      return false;
    }
    await _replaceProfileFile(
        destination, (file) => _copyAndFlush(previous, file));
    return true;
  }
}

Future<void> _copyAndFlush(File source, File destination) async {
  await source.copy(destination.path);
  final handle = await destination.open(mode: FileMode.append);
  try {
    await handle.flush();
  } finally {
    await handle.close();
  }
}

/// Each successful action can be retried after a process or disk failure.
/// The caller retains the confirmed journal until every durable write returned.
Future<void> finishProfilePublication({
  required Future<void> Function() saveSnapshot,
  required Future<void> Function() replaceYaml,
  required Future<void> Function() saveMetadata,
  required Future<void> Function() saveSettings,
  required Future<void> Function() markComplete,
  required Future<void> Function() clearJournal,
}) async {
  await saveSnapshot();
  await replaceYaml();
  await saveMetadata();
  await saveSettings();
  await markComplete();
  await clearJournal();
}
