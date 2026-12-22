import 'dart:io';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the system share sheet. Behind an interface so tests (and the
/// screenshot tool) never open a real one.
abstract interface class Sharer {
  Future<void> shareText(String text, {Rect? origin});

  /// Shares a file made from [bytes]. [name] includes the extension.
  Future<void> shareFile(
    List<int> bytes, {
    required String name,
    required String mimeType,
    String? text,
    Rect? origin,
  });
}

/// Lets the person choose a `.kenta` backup to restore.
abstract interface class BackupPicker {
  /// The bytes of the chosen file, or `null` if they cancelled.
  Future<List<int>?> pickBackup();
}

enum PhotoOrigin { camera, gallery }

/// Takes or picks a receipt photo.
abstract interface class PhotoSource {
  /// The photo as JPEG/PNG bytes (already scaled down), or `null`.
  Future<({List<int> bytes, String extension})?> pick(PhotoOrigin origin);
}

class SystemSharer implements Sharer {
  const SystemSharer();

  @override
  Future<void> shareText(String text, {Rect? origin}) async {
    await SharePlus.instance.share(
      ShareParams(text: text, sharePositionOrigin: origin),
    );
  }

  @override
  Future<void> shareFile(
    List<int> bytes, {
    required String name,
    required String mimeType,
    String? text,
    Rect? origin,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType, name: name)],
        text: text,
        sharePositionOrigin: origin,
      ),
    );
  }
}

class SystemBackupPicker implements BackupPicker {
  const SystemBackupPicker();

  @override
  Future<List<int>?> pickBackup() async {
    // `.kenta` is not a type the phones know, so any file can be picked.
    final picked = await FilePicker.pickFile();
    final path = picked?.path;
    if (path == null) return null;
    return File(path).readAsBytes();
  }
}

class SystemPhotoSource implements PhotoSource {
  const SystemPhotoSource();

  @override
  Future<({List<int> bytes, String extension})?> pick(
    PhotoOrigin origin,
  ) async {
    final picked = await ImagePicker().pickImage(
      source: origin == PhotoOrigin.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    final dot = picked.path.lastIndexOf('.');
    final extension = dot < 0 ? 'jpg' : picked.path.substring(dot + 1);
    return (bytes: bytes, extension: extension);
  }
}
