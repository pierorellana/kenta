import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';

import 'platform_services.dart';
import 'trial_controller.dart';

/// Everything the app needs from the outside world: the store, the share
/// sheet and the file/photo pickers. One instance is created at start-up;
/// tests and the screenshot tool pass fakes.
class KentaServices {
  const KentaServices({
    required this.entitlement,
    this.trial,
    this.sharer = const SystemSharer(),
    this.backups = const SystemBackupPicker(),
    this.photos = const SystemPhotoSource(),
  });

  /// The real services for a phone. `--dart-define=KENTA_PRO=true` unlocks
  /// everything without a purchase (screenshots and demos only).
  factory KentaServices.system(KentaStorage storage) {
    final entitlement = const bool.fromEnvironment('KENTA_PRO')
        ? UnlockedEntitlementService()
        : StoreEntitlementService(
            store: InAppPurchaseGateway(),
            local: StorageEntitlementStore(storage.entitlements),
          );
    return KentaServices(
      entitlement: entitlement,
      trial: TrialController(
        storage: storage,
        entitlement: entitlement,
        marker: const SystemTrialMarker(),
      ),
    );
  }

  final EntitlementService entitlement;

  /// Works out the free trial. Null in tests that do not need it.
  final TrialController? trial;
  final Sharer sharer;
  final BackupPicker backups;
  final PhotoSource photos;
}

/// Keeps the "unlocked" copy in the database, next to everything else.
class StorageEntitlementStore implements EntitlementStore {
  const StorageEntitlementStore(this._repository);

  final EntitlementRepository _repository;

  @override
  Future<bool> isUnlocked() =>
      _repository.isUnlocked(EntitlementRepository.proUnlock);

  @override
  Future<void> setUnlocked(bool unlocked) => unlocked
      ? _repository.unlock(EntitlementRepository.proUnlock)
      : _repository.revoke(EntitlementRepository.proUnlock);
}
