import 'dart:io';

import 'package:path/path.dart' as p;

/// Keeps receipt photos inside the app's documents directory.
///
/// The database stores only a **relative** path (`receipts/<id>.jpg`), because
/// the absolute location of the app container can change between updates.
class ReceiptStore {
  ReceiptStore(this.root);

  /// The app documents directory.
  final Directory root;

  static const String folder = 'receipts';

  /// Writes the photo of [expenseId] and returns its relative path.
  Future<String> save(
    String expenseId,
    List<int> bytes, {
    String extension = 'jpg',
  }) async {
    final ext = extension.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
    final safeExt = ext.isEmpty || ext.length > 5 ? 'jpg' : ext;
    final safeId = expenseId.replaceAll(RegExp('[^A-Za-z0-9-]'), '');
    if (safeId.isEmpty) {
      throw ArgumentError.value(expenseId, 'expenseId', 'is not a valid id');
    }
    final relative = '$folder/$safeId.$safeExt';
    final file = fileFor(relative);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    return relative;
  }

  /// The file for a stored [relativePath]. Throws [ArgumentError] if the path
  /// tries to leave the documents directory.
  File fileFor(String relativePath) {
    final resolved = p.normalize(p.join(root.path, relativePath));
    if (!p.isWithin(root.path, resolved)) {
      throw ArgumentError.value(relativePath, 'relativePath', 'escapes root');
    }
    return File(resolved);
  }

  Future<List<int>?> read(String relativePath) async {
    final file = fileFor(relativePath);
    return await file.exists() ? file.readAsBytes() : null;
  }

  Future<void> delete(String relativePath) async {
    final file = fileFor(relativePath);
    if (await file.exists()) await file.delete();
  }
}
