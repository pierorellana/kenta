import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Opens the on-device storage: `kenta.sqlite` and the receipt photos both
/// live in the app's documents directory. Nothing leaves the phone.
Future<KentaStorage> openKentaStorage() async {
  final documents = await getApplicationDocumentsDirectory();
  return KentaStorage(
    executor: openKentaDatabaseFile(File('${documents.path}/kenta.sqlite')),
    documentsDirectory: documents,
  );
}
