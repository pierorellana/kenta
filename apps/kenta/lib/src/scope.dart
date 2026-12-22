import 'package:core_storage/core_storage.dart';
import 'package:flutter/widgets.dart';

/// Gives every screen the on-device storage. There is exactly one, opened at
/// start-up; screens never create their own.
class KentaScope extends InheritedWidget {
  const KentaScope({required this.storage, required super.child, super.key});

  final KentaStorage storage;

  static KentaStorage of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<KentaScope>();
    assert(scope != null, 'No KentaScope above this widget.');
    return scope!.storage;
  }

  @override
  bool updateShouldNotify(KentaScope oldWidget) => storage != oldWidget.storage;
}

extension KentaScopeContext on BuildContext {
  KentaStorage get storage => KentaScope.of(this);
}
