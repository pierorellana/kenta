import 'package:flutter/widgets.dart';

import 'src/app.dart';
import 'src/services/kenta_services.dart';
import 'src/storage_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fails loudly at start-up if the database cannot be opened.
  final storage = await openKentaStorage();
  runApp(KentaApp(storage: storage, services: KentaServices.system(storage)));
}
