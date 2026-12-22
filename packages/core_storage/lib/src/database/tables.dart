// Drift column checks reference the column being declared on purpose.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:split_engine/split_engine.dart';

/// Groups (events). `archivedAt` marks finished events; `deletedAt` is a soft
/// delete so that a restored backup cannot resurrect a deleted group.
@DataClassName('GroupRow')
class Groups extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 80)();

  /// Key of the group icon (the UI maps keys to drawings).
  TextColumn get icon => text()();
  TextColumn get baseCurrency => text().withLength(min: 3, max: 3)();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get archivedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('MemberRow')
@TableIndex(name: 'members_by_group', columns: {#groupId})
class Members extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text().references(Groups, #id)();
  TextColumn get name => text().withLength(min: 1, max: 60)();

  /// Free text: bank and account, or an alias.
  TextColumn get paymentInfo => text().withDefault(const Constant(''))();

  /// Exactly one member per group is "Tú".
  BoolColumn get isMe => boolean().withDefault(const Constant(false))();

  /// Position inside the group. It is the tie-breaker of the split and
  /// settlement algorithms, so results are always the same.
  IntColumn get position => integer()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ExpenseRow')
@TableIndex(name: 'expenses_by_group', columns: {#groupId, #deletedAt})
class Expenses extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text().references(Groups, #id)();
  TextColumn get description => text().withLength(min: 1, max: 120)();

  /// Amount in the expense currency, minor units.
  IntColumn get amountMinor =>
      integer().check(amountMinor.isBiggerThanValue(0))();
  TextColumn get currency => text().withLength(min: 3, max: 3)();

  /// Exchange rate scaled by [kRateScale] (millionths). 1000000 when the
  /// expense currency is the group's base currency.
  IntColumn get rateToBase =>
      integer().check(rateToBase.isBiggerThanValue(0))();

  /// Derived: `amountMinor` converted to the base currency, rounded once.
  IntColumn get amountBaseMinor =>
      integer().check(amountBaseMinor.isBiggerThanValue(0))();
  DateTimeColumn get date => dateTime()();
  TextColumn get category => text().withDefault(const Constant('other'))();
  TextColumn get note => text().withDefault(const Constant(''))();

  /// Path of the receipt photo **relative to the documents directory**
  /// (absolute iOS paths change between app updates).
  TextColumn get receiptPath => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ExpensePayerRow')
class ExpensePayers extends Table {
  TextColumn get expenseId =>
      text().references(Expenses, #id, onDelete: KeyAction.cascade)();
  TextColumn get memberId => text().references(Members, #id)();
  IntColumn get paidMinor =>
      integer().check(paidMinor.isBiggerOrEqualValue(0))();

  /// Derived: `paidMinor` in the base currency.
  IntColumn get paidBaseMinor =>
      integer().check(paidBaseMinor.isBiggerOrEqualValue(0))();

  @override
  Set<Column<Object>> get primaryKey => {expenseId, memberId};
}

@DataClassName('ExpenseShareRow')
class ExpenseShares extends Table {
  TextColumn get expenseId =>
      text().references(Expenses, #id, onDelete: KeyAction.cascade)();
  TextColumn get memberId => text().references(Members, #id)();

  /// Already calculated, in the base currency.
  IntColumn get shareMinor =>
      integer().check(shareMinor.isBiggerOrEqualValue(0))();
  TextColumn get splitType => textEnum<SplitType>()();

  /// Percentage (basis points) or parts; see `splitExpense`.
  IntColumn get weight => integer()();

  @override
  Set<Column<Object>> get primaryKey => {expenseId, memberId};
}

/// Real payments between members, in the group's base currency.
@DataClassName('SettlementRow')
@TableIndex(name: 'settlements_by_group', columns: {#groupId, #deletedAt})
class Settlements extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text().references(Groups, #id)();
  @ReferenceName('settlementsSent')
  TextColumn get fromMemberId => text().references(Members, #id)();
  @ReferenceName('settlementsReceived')
  TextColumn get toMemberId => text().references(Members, #id)();
  IntColumn get amountMinor =>
      integer().check(amountMinor.isBiggerThanValue(0))();
  DateTimeColumn get date => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => const [
    'CHECK (from_member_id <> to_member_id)',
  ];
}

/// Local purchase state; confirmed with the store when the app opens.
@DataClassName('EntitlementRow')
class Entitlements extends Table {
  TextColumn get productId => text()();
  DateTimeColumn get unlockedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {productId};
}

/// Small key-value store for preferences (language, theme, default currency).
@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
