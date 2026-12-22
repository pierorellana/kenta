import 'dart:async';

import 'package:drift/drift.dart';

/// A stream that emits `load()` now and again every time one of [tables]
/// changes. Loads never overlap, so emissions keep their order.
Stream<T> watchQuery<T extends Object>(
  GeneratedDatabase db,
  Set<TableInfo<Table, Object?>> tables,
  Future<T> Function() load,
) {
  // ignore: close_sinks, closed by the subscriber when it cancels.
  late StreamController<T> controller;
  StreamSubscription<Set<TableUpdate>>? subscription;
  var chain = Future<void>.value();

  void emit() {
    chain = chain.then((_) async {
      if (controller.isClosed || !controller.hasListener) return;
      try {
        controller.add(await load());
      } on Object catch (error, stack) {
        if (!controller.isClosed) controller.addError(error, stack);
      }
    });
  }

  controller = StreamController<T>(
    onListen: () {
      subscription = db
          .tableUpdates(TableUpdateQuery.onAllTables(tables))
          .listen((_) => emit());
      emit();
    },
    onCancel: () async {
      await subscription?.cancel();
    },
  );
  return controller.stream;
}
