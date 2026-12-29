import 'package:core_paywall/core_paywall.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime.utc(2026, 12, 1, 10);

  group('AccessRules', () {
    test('the trial is 30 days and the product id is pro_unlock', () {
      expect(kTrialDays, 30);
      expect(kProProductId, 'pro_unlock');
    });

    test('no expense yet: the trial has not started, everything works', () {
      final a = AccessRules.resolve(
        purchased: false,
        trialStart: null,
        now: start,
      );
      expect(a.level, AccessLevel.trial);
      expect(a.trialStarted, isFalse);
      expect(a.daysLeft, 30);
      expect(a.canEdit, isTrue);
    });

    test('days left count down and the last day still counts as one', () {
      Access at(Duration after) => AccessRules.resolve(
        purchased: false,
        trialStart: start,
        now: start.add(after),
      );
      expect(at(Duration.zero).daysLeft, 30);
      expect(at(const Duration(days: 1)).daysLeft, 29);
      expect(at(const Duration(days: 29, hours: 1)).daysLeft, 1);
      expect(at(const Duration(days: 29, hours: 23)).daysLeft, 1);
      expect(at(const Duration(days: 29, hours: 23)).canEdit, isTrue);
    });

    test('after 30 days the trial is over: read-only', () {
      final a = AccessRules.resolve(
        purchased: false,
        trialStart: start,
        now: start.add(const Duration(days: 30)),
      );
      expect(a.level, AccessLevel.expired);
      expect(a.canEdit, isFalse);
      for (final feature in ProFeature.values) {
        expect(a.allows(feature), isFalse, reason: '$feature');
      }
    });

    test('a purchase unlocks everything, trial or not', () {
      final a = AccessRules.resolve(
        purchased: true,
        trialStart: start,
        now: start.add(const Duration(days: 400)),
      );
      expect(a, Access.purchased);
      for (final feature in ProFeature.values) {
        expect(a.allows(feature), isTrue, reason: '$feature');
      }
    });

    test('during the trial only the watermark removal needs the purchase', () {
      final a = AccessRules.resolve(
        purchased: false,
        trialStart: start,
        now: start.add(const Duration(days: 3)),
      );
      for (final feature in ProFeature.values) {
        expect(
          a.allows(feature),
          feature != ProFeature.noWatermark,
          reason: '$feature',
        );
      }
    });

    test('a start date in the future gives no extra time', () {
      final a = AccessRules.resolve(
        purchased: false,
        trialStart: start.add(const Duration(days: 90)),
        now: start,
      );
      expect(a.daysLeft, 30);
    });
  });

  group('EntitlementService trial', () {
    test('setTrial notifies only when the access changes', () {
      final service = FakeEntitlementService();
      var calls = 0;
      service.addListener(() => calls++);
      expect(service.access.level, AccessLevel.trial);
      service.setTrial(start: null, now: start);
      expect(calls, 0);
      service.setTrial(start: start, now: start.add(const Duration(days: 31)));
      expect(service.access.level, AccessLevel.expired);
      expect(calls, 1);
      service.pro = true;
      expect(service.access, Access.purchased);
    });
  });
}
