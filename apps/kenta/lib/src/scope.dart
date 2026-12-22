import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:flutter/widgets.dart';

import 'services/kenta_services.dart';

/// Gives every screen the on-device storage and the outside-world services.
/// There is exactly one of each, created at start-up; screens never create
/// their own.
class KentaScope extends InheritedWidget {
  const KentaScope({
    required this.storage,
    required this.services,
    required super.child,
    super.key,
  });

  final KentaStorage storage;
  final KentaServices services;

  static KentaScope _of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<KentaScope>();
    assert(scope != null, 'No KentaScope above this widget.');
    return scope!;
  }

  static KentaStorage of(BuildContext context) => _of(context).storage;

  @override
  bool updateShouldNotify(KentaScope oldWidget) =>
      storage != oldWidget.storage || services != oldWidget.services;
}

extension KentaScopeContext on BuildContext {
  KentaStorage get storage => KentaScope.of(this);

  KentaServices get services => KentaScope._of(this).services;

  EntitlementService get entitlement => services.entitlement;
}
