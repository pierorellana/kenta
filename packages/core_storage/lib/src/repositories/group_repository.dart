import 'package:drift/drift.dart';
import 'package:split_engine/split_engine.dart';

import '../database/kenta_database.dart';
import '../ids.dart';
import '../watch.dart';
import 'ledger_repository.dart';
import 'models.dart';

/// Groups and their members.
class GroupRepository {
  GroupRepository(this._db, this._ledger, this._clock, this._ids);

  final KentaDatabase _db;
  final LedgerRepository _ledger;
  final Clock _clock;
  final IdGenerator _ids;

  /// Creates a group with "Tú" ([myName]) as the first member, followed by
  /// [otherNames]. Returns the new group id.
  ///
  /// Names are trimmed and must be unique ignoring case. This method does
  /// **not** apply the free-plan limit: that is a decision of `core_paywall`.
  Future<String> createGroup({
    required String name,
    required String icon,
    required Currency baseCurrency,
    required String myName,
    List<String> otherNames = const [],
  }) async {
    final groupName = _cleanName(name, 80, 'name');
    if (icon.trim().isEmpty) {
      throw ArgumentError.value(icon, 'icon', 'is empty');
    }
    final names = _uniqueNames([myName, ...otherNames]);
    final now = _clock();
    final groupId = _ids.newId();
    await _db.transaction(() async {
      await _db
          .into(_db.groups)
          .insert(
            GroupsCompanion.insert(
              id: groupId,
              name: groupName,
              icon: icon.trim(),
              baseCurrency: baseCurrency.code,
              createdAt: now,
              updatedAt: now,
            ),
          );
      for (var i = 0; i < names.length; i++) {
        await _db
            .into(_db.members)
            .insert(
              MembersCompanion.insert(
                id: _ids.newId(),
                groupId: groupId,
                name: names[i],
                isMe: Value(i == 0),
                position: i,
                updatedAt: now,
              ),
            );
      }
    });
    return groupId;
  }

  Future<GroupRow?> get(String id) => (_db.select(
    _db.groups,
  )..where((g) => g.id.equals(id) & g.deletedAt.isNull())).getSingleOrNull();

  Future<void> updateGroup(String id, {String? name, String? icon}) async {
    final companion = GroupsCompanion(
      name: name == null
          ? const Value.absent()
          : Value(_cleanName(name, 80, 'name')),
      icon: icon == null ? const Value.absent() : Value(icon.trim()),
      updatedAt: Value(_clock()),
    );
    await _mustUpdate(
      (_db.update(
        _db.groups,
      )..where((g) => g.id.equals(id) & g.deletedAt.isNull())).write(companion),
      'group $id',
    );
  }

  /// Marks the event as finished. Archived groups do not count for the free
  /// limit.
  Future<void> archive(String id) => _setArchived(id, _clock());

  Future<void> unarchive(String id) => _setArchived(id, null);

  Future<void> _setArchived(String id, DateTime? at) async {
    final now = _clock();
    await _mustUpdate(
      (_db.update(_db.groups)
            ..where((g) => g.id.equals(id) & g.deletedAt.isNull()))
          .write(GroupsCompanion(archivedAt: Value(at), updatedAt: Value(now))),
      'group $id',
    );
  }

  /// Soft delete: the group disappears but keeps its record so a restored
  /// backup does not bring it back.
  Future<void> deleteGroup(String id) async {
    final now = _clock();
    await _mustUpdate(
      (_db.update(_db.groups)
            ..where((g) => g.id.equals(id) & g.deletedAt.isNull()))
          .write(GroupsCompanion(deletedAt: Value(now), updatedAt: Value(now))),
      'group $id',
    );
  }

  /// Groups that count towards the free limit: not archived, not deleted.
  Future<int> countTowardFreeLimit() async {
    final count = _db.groups.id.count();
    final query = _db.selectOnly(_db.groups)
      ..addColumns([count])
      ..where(_db.groups.deletedAt.isNull() & _db.groups.archivedAt.isNull());
    return (await query.map((row) => row.read(count)).getSingle()) ?? 0;
  }

  /// All non-deleted groups for the Home screen: active first, then archived,
  /// each by most recent activity.
  Future<List<GroupSummary>> listSummaries() async {
    final groups = await (_db.select(
      _db.groups,
    )..where((g) => g.deletedAt.isNull())).get();
    final summaries = <GroupSummary>[];
    for (final group in groups) {
      final ledger = await _ledger.load(group.id);
      if (ledger == null) continue;
      var last = group.updatedAt.isAfter(group.createdAt)
          ? group.updatedAt
          : group.createdAt;
      final expenses = await (_db.select(
        _db.expenses,
      )..where((e) => e.groupId.equals(group.id) & e.deletedAt.isNull())).get();
      for (final e in expenses) {
        if (e.updatedAt.isAfter(last)) last = e.updatedAt;
      }
      for (final s in ledger.settlements) {
        if (s.updatedAt.isAfter(last)) last = s.updatedAt;
      }
      summaries.add(
        GroupSummary(
          group: group,
          memberCount: ledger.members.length,
          myBalanceMinor: ledger.myBalanceMinor ?? 0,
          lastActivity: last,
        ),
      );
    }
    summaries.sort((a, b) {
      if (a.isArchived != b.isArchived) return a.isArchived ? 1 : -1;
      final byActivity = b.lastActivity.compareTo(a.lastActivity);
      return byActivity != 0 ? byActivity : a.group.id.compareTo(b.group.id);
    });
    return summaries;
  }

  Stream<List<GroupSummary>> watchSummaries() =>
      watchQuery<List<GroupSummary>>(_db, {
        _db.groups,
        _db.members,
        _db.expenses,
        _db.expensePayers,
        _db.expenseShares,
        _db.settlements,
      }, listSummaries);

  // ---- members ----------------------------------------------------------

  Future<List<MemberRow>> members(String groupId) =>
      _ledger.membersInOrder(groupId);

  /// Adds a member at the end of the group. Returns its id.
  Future<String> addMember(String groupId, String name) async {
    final clean = _cleanName(name, 60, 'name');
    final id = _ids.newId();
    await _db.transaction(() async {
      final existing = await _ledger.membersInOrder(groupId);
      if (existing.any((m) => m.name.toLowerCase() == clean.toLowerCase())) {
        throw ArgumentError.value(name, 'name', 'is already in the group');
      }
      final position = existing.isEmpty ? 0 : existing.last.position + 1;
      await _db
          .into(_db.members)
          .insert(
            MembersCompanion.insert(
              id: id,
              groupId: groupId,
              name: clean,
              position: position,
              updatedAt: _clock(),
            ),
          );
    });
    return id;
  }

  Future<void> renameMember(String memberId, String name) async {
    final clean = _cleanName(name, 60, 'name');
    await _db.transaction(() async {
      final member = await _member(memberId);
      final others = await _ledger.membersInOrder(member.groupId);
      if (others.any(
        (m) => m.id != memberId && m.name.toLowerCase() == clean.toLowerCase(),
      )) {
        throw ArgumentError.value(name, 'name', 'is already in the group');
      }
      await (_db.update(
        _db.members,
      )..where((m) => m.id.equals(memberId))).write(
        MembersCompanion(name: Value(clean), updatedAt: Value(_clock())),
      );
    });
  }

  /// Free text shown in the shared summary (bank and account, or an alias).
  Future<void> setPaymentInfo(String memberId, String info) async {
    await _mustUpdate(
      (_db.update(_db.members)..where((m) => m.id.equals(memberId))).write(
        MembersCompanion(
          paymentInfo: Value(info.trim()),
          updatedAt: Value(_clock()),
        ),
      ),
      'member $memberId',
    );
  }

  /// Removes a member that nothing refers to. Throws [MemberInUseException]
  /// when it appears in any expense or payment (even deleted ones), and
  /// [ArgumentError] for "Tú".
  Future<void> removeMember(String memberId) async {
    await _db.transaction(() async {
      final member = await _member(memberId);
      if (member.isMe) {
        throw ArgumentError.value(memberId, 'memberId', 'is "Tú"');
      }
      final inPayers =
          await (_db.select(_db.expensePayers)
                ..where((p) => p.memberId.equals(memberId))
                ..limit(1))
              .get();
      final inShares =
          await (_db.select(_db.expenseShares)
                ..where((s) => s.memberId.equals(memberId))
                ..limit(1))
              .get();
      final inSettlements =
          await (_db.select(_db.settlements)
                ..where(
                  (s) =>
                      s.fromMemberId.equals(memberId) |
                      s.toMemberId.equals(memberId),
                )
                ..limit(1))
              .get();
      if (inPayers.isNotEmpty ||
          inShares.isNotEmpty ||
          inSettlements.isNotEmpty) {
        throw MemberInUseException(memberId);
      }
      await (_db.delete(_db.members)..where((m) => m.id.equals(memberId))).go();
    });
  }

  Future<MemberRow> _member(String id) async {
    final member = await (_db.select(
      _db.members,
    )..where((m) => m.id.equals(id))).getSingleOrNull();
    if (member == null) {
      throw ArgumentError.value(id, 'memberId', 'does not exist');
    }
    return member;
  }

  // ---- helpers ----------------------------------------------------------

  static String _cleanName(String value, int max, String field) {
    final clean = value.trim();
    if (clean.isEmpty || clean.length > max) {
      throw ArgumentError.value(value, field, 'must have 1..$max characters');
    }
    return clean;
  }

  static List<String> _uniqueNames(List<String> raw) {
    final names = raw.map((n) => _cleanName(n, 60, 'name')).toList();
    final seen = <String>{};
    for (final name in names) {
      if (!seen.add(name.toLowerCase())) {
        throw ArgumentError.value(name, 'name', 'appears more than once');
      }
    }
    return names;
  }

  static Future<void> _mustUpdate(Future<int> update, String what) async {
    if (await update == 0) {
      throw ArgumentError.value(what, 'target', 'does not exist');
    }
  }
}
