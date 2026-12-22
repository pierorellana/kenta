import 'package:core_paywall/core_paywall.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FreePlan', () {
    test('the limit is two active groups', () {
      expect(kFreeGroupLimit, 2);
      expect(kProProductId, 'pro_unlock');
    });

    test('free users can create groups until they have two', () {
      expect(FreePlan.canCreateGroup(countedGroups: 0, isPro: false), isTrue);
      expect(FreePlan.canCreateGroup(countedGroups: 1, isPro: false), isTrue);
      expect(FreePlan.canCreateGroup(countedGroups: 2, isPro: false), isFalse);
      expect(FreePlan.canCreateGroup(countedGroups: 7, isPro: false), isFalse);
    });

    test('Pro has no limit', () {
      expect(FreePlan.canCreateGroup(countedGroups: 50, isPro: true), isTrue);
    });

    test('free groups left never goes negative', () {
      expect(FreePlan.freeGroupsLeft(0), 2);
      expect(FreePlan.freeGroupsLeft(1), 1);
      expect(FreePlan.freeGroupsLeft(2), 0);
      expect(FreePlan.freeGroupsLeft(9), 0);
    });

    test('every Pro feature needs Pro', () {
      for (final feature in ProFeature.values) {
        expect(
          FreePlan.allows(feature, isPro: false),
          isFalse,
          reason: '$feature',
        );
        expect(
          FreePlan.allows(feature, isPro: true),
          isTrue,
          reason: '$feature',
        );
      }
    });
  });
}
