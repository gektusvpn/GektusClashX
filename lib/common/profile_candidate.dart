import 'dart:io';
import 'dart:typed_data';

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
