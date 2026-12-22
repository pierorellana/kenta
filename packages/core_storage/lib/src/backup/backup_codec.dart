import 'dart:convert';

import 'package:split_engine/split_engine.dart';

import '../database/kenta_database.dart';
import '../ids.dart';

/// Thrown when a backup file cannot be read or is not valid.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}

/// Parsed content of `datos.json`.
class BackupData {
  const BackupData({
    required this.schemaVersion,
    required this.exportedAt,
    required this.groups,
    required this.members,
    required this.expenses,
    required this.settlements,
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final List<GroupRow> groups;
  final List<MemberRow> members;
  final List<BackupExpense> expenses;
  final List<SettlementRow> settlements;
}

class BackupExpense {
  const BackupExpense(this.expense, this.payers, this.shares);

  final ExpenseRow expense;
  final List<ExpensePayerRow> payers;
  final List<ExpenseShareRow> shares;
}

/// Reads and writes the JSON of a `.kenta` file, and validates it.
class BackupCodec {
  const BackupCodec();

  static const String fileName = 'datos.json';

  /// Format version. Equal to the database schema version it was exported from.
  static const int currentVersion = KentaDatabase.kSchemaVersion;

  String encode(BackupData data) {
    String? iso(DateTime? v) => v?.toUtc().toIso8601String();
    final json = <String, Object?>{
      'app': 'kenta',
      'schemaVersion': data.schemaVersion,
      'exportedAt': iso(data.exportedAt),
      'groups': [
        for (final g in data.groups)
          {
            'id': g.id,
            'name': g.name,
            'icon': g.icon,
            'baseCurrency': g.baseCurrency,
            'createdAt': iso(g.createdAt),
            'updatedAt': iso(g.updatedAt),
            'archivedAt': iso(g.archivedAt),
            'deletedAt': iso(g.deletedAt),
          },
      ],
      'members': [
        for (final m in data.members)
          {
            'id': m.id,
            'groupId': m.groupId,
            'name': m.name,
            'paymentInfo': m.paymentInfo,
            'isMe': m.isMe,
            'position': m.position,
            'updatedAt': iso(m.updatedAt),
          },
      ],
      'expenses': [
        for (final e in data.expenses)
          {
            'id': e.expense.id,
            'groupId': e.expense.groupId,
            'description': e.expense.description,
            'amountMinor': e.expense.amountMinor,
            'currency': e.expense.currency,
            'rateToBase': e.expense.rateToBase,
            'amountBaseMinor': e.expense.amountBaseMinor,
            'date': iso(e.expense.date),
            'category': e.expense.category,
            'note': e.expense.note,
            'receiptPath': e.expense.receiptPath,
            'createdAt': iso(e.expense.createdAt),
            'updatedAt': iso(e.expense.updatedAt),
            'deletedAt': iso(e.expense.deletedAt),
            'payers': [
              for (final p in e.payers)
                {
                  'memberId': p.memberId,
                  'paidMinor': p.paidMinor,
                  'paidBaseMinor': p.paidBaseMinor,
                },
            ],
            'shares': [
              for (final s in e.shares)
                {
                  'memberId': s.memberId,
                  'shareMinor': s.shareMinor,
                  'splitType': s.splitType.name,
                  'weight': s.weight,
                },
            ],
          },
      ],
      'settlements': [
        for (final s in data.settlements)
          {
            'id': s.id,
            'groupId': s.groupId,
            'fromMemberId': s.fromMemberId,
            'toMemberId': s.toMemberId,
            'amountMinor': s.amountMinor,
            'date': iso(s.date),
            'createdAt': iso(s.createdAt),
            'updatedAt': iso(s.updatedAt),
            'deletedAt': iso(s.deletedAt),
          },
      ],
    };
    return const JsonEncoder.withIndent(' ').convert(json);
  }

  /// Parses [source]. Checks structure and types, ids, money invariants of
  /// every expense and references **inside the file**. It never touches the
  /// database. Throws [BackupFormatException].
  BackupData decode(String source) {
    final Object? root;
    try {
      root = jsonDecode(source);
    } on FormatException catch (e) {
      throw BackupFormatException('datos.json is not valid JSON: ${e.message}');
    }
    final json = _map(root, 'datos.json');
    if (json['app'] != 'kenta') {
      throw const BackupFormatException('This file was not created by Kenta');
    }
    final version = _int(json['schemaVersion'], 'schemaVersion');
    if (version < 1) {
      throw BackupFormatException('Unsupported schemaVersion $version');
    }
    if (version > currentVersion) {
      throw BackupFormatException(
        'The backup comes from a newer version of Kenta (schema $version)',
      );
    }

    final groups = _list(json['groups'], 'groups').map(_group).toList();
    final members = _list(json['members'], 'members').map(_member).toList();
    final expenses = _list(json['expenses'], 'expenses').map(_expense).toList();
    final settlements = _list(
      json['settlements'],
      'settlements',
    ).map(_settlement).toList();

    _checkReferences(groups, members, expenses, settlements);
    return BackupData(
      schemaVersion: version,
      exportedAt: _date(json['exportedAt'], 'exportedAt'),
      groups: groups,
      members: members,
      expenses: expenses,
      settlements: settlements,
    );
  }

  // ---- rows -------------------------------------------------------------

  GroupRow _group(Object? raw) {
    final m = _map(raw, 'group');
    return GroupRow(
      id: _id(m['id'], 'group.id'),
      name: _text(m['name'], 'group.name', max: 80),
      icon: _text(m['icon'], 'group.icon'),
      baseCurrency: _currency(m['baseCurrency'], 'group.baseCurrency'),
      createdAt: _date(m['createdAt'], 'group.createdAt'),
      updatedAt: _date(m['updatedAt'], 'group.updatedAt'),
      archivedAt: _dateOrNull(m['archivedAt'], 'group.archivedAt'),
      deletedAt: _dateOrNull(m['deletedAt'], 'group.deletedAt'),
    );
  }

  MemberRow _member(Object? raw) {
    final m = _map(raw, 'member');
    return MemberRow(
      id: _id(m['id'], 'member.id'),
      groupId: _id(m['groupId'], 'member.groupId'),
      name: _text(m['name'], 'member.name', max: 60),
      paymentInfo: _string(m['paymentInfo'], 'member.paymentInfo'),
      isMe: _bool(m['isMe'], 'member.isMe'),
      position: _int(m['position'], 'member.position'),
      updatedAt: _date(m['updatedAt'], 'member.updatedAt'),
    );
  }

  BackupExpense _expense(Object? raw) {
    final m = _map(raw, 'expense');
    final id = _id(m['id'], 'expense.id');
    final expense = ExpenseRow(
      id: id,
      groupId: _id(m['groupId'], 'expense.groupId'),
      description: _text(m['description'], 'expense.description', max: 120),
      amountMinor: _positive(m['amountMinor'], 'expense.amountMinor'),
      currency: _currency(m['currency'], 'expense.currency'),
      rateToBase: _positive(m['rateToBase'], 'expense.rateToBase'),
      amountBaseMinor: _positive(
        m['amountBaseMinor'],
        'expense.amountBaseMinor',
      ),
      date: _date(m['date'], 'expense.date'),
      category: _string(m['category'], 'expense.category'),
      note: _string(m['note'], 'expense.note'),
      receiptPath: _stringOrNull(m['receiptPath'], 'expense.receiptPath'),
      createdAt: _date(m['createdAt'], 'expense.createdAt'),
      updatedAt: _date(m['updatedAt'], 'expense.updatedAt'),
      deletedAt: _dateOrNull(m['deletedAt'], 'expense.deletedAt'),
    );
    final payers = [
      for (final p in _list(m['payers'], 'expense.payers'))
        _payer(id, _map(p, 'payer')),
    ];
    final shares = [
      for (final s in _list(m['shares'], 'expense.shares'))
        _share(id, _map(s, 'share')),
    ];

    // Invariants 1, 2 and 4, checked on every expense of the file.
    final paid = payers.fold<int>(0, (a, p) => a + p.paidMinor);
    final paidBase = payers.fold<int>(0, (a, p) => a + p.paidBaseMinor);
    final shared = shares.fold<int>(0, (a, s) => a + s.shareMinor);
    if (payers.isEmpty || shares.isEmpty) {
      throw BackupFormatException(
        'Expense $id has no payers or no participants',
      );
    }
    if (paid != expense.amountMinor ||
        paidBase != expense.amountBaseMinor ||
        shared != expense.amountBaseMinor) {
      throw BackupFormatException('Expense $id does not add up');
    }
    final receipt = expense.receiptPath;
    if (receipt != null && !_safeRelative(receipt)) {
      throw BackupFormatException('Expense $id has an unsafe receipt path');
    }
    return BackupExpense(expense, payers, shares);
  }

  ExpensePayerRow _payer(String expenseId, Map<String, Object?> m) =>
      ExpensePayerRow(
        expenseId: expenseId,
        memberId: _id(m['memberId'], 'payer.memberId'),
        paidMinor: _nonNegative(m['paidMinor'], 'payer.paidMinor'),
        paidBaseMinor: _nonNegative(m['paidBaseMinor'], 'payer.paidBaseMinor'),
      );

  ExpenseShareRow _share(String expenseId, Map<String, Object?> m) {
    final typeName = _string(m['splitType'], 'share.splitType');
    final type = SplitType.values.where((t) => t.name == typeName).firstOrNull;
    if (type == null) {
      throw BackupFormatException('Unknown split type "$typeName"');
    }
    return ExpenseShareRow(
      expenseId: expenseId,
      memberId: _id(m['memberId'], 'share.memberId'),
      shareMinor: _nonNegative(m['shareMinor'], 'share.shareMinor'),
      splitType: type,
      weight: _int(m['weight'], 'share.weight'),
    );
  }

  SettlementRow _settlement(Object? raw) {
    final m = _map(raw, 'settlement');
    final from = _id(m['fromMemberId'], 'settlement.fromMemberId');
    final to = _id(m['toMemberId'], 'settlement.toMemberId');
    if (from == to) {
      throw const BackupFormatException(
        'A payment has the same sender and receiver',
      );
    }
    return SettlementRow(
      id: _id(m['id'], 'settlement.id'),
      groupId: _id(m['groupId'], 'settlement.groupId'),
      fromMemberId: from,
      toMemberId: to,
      amountMinor: _positive(m['amountMinor'], 'settlement.amountMinor'),
      date: _date(m['date'], 'settlement.date'),
      createdAt: _date(m['createdAt'], 'settlement.createdAt'),
      updatedAt: _date(m['updatedAt'], 'settlement.updatedAt'),
      deletedAt: _dateOrNull(m['deletedAt'], 'settlement.deletedAt'),
    );
  }

  /// Everything referenced by an expense or payment belongs to the same
  /// group inside the file, and ids are not repeated.
  void _checkReferences(
    List<GroupRow> groups,
    List<MemberRow> members,
    List<BackupExpense> expenses,
    List<SettlementRow> settlements,
  ) {
    _unique(groups.map((g) => g.id), 'group');
    _unique(members.map((m) => m.id), 'member');
    _unique(expenses.map((e) => e.expense.id), 'expense');
    _unique(settlements.map((s) => s.id), 'settlement');

    final groupIds = groups.map((g) => g.id).toSet();
    final memberGroup = {for (final m in members) m.id: m.groupId};
    for (final m in members) {
      if (!groupIds.contains(m.groupId)) {
        throw BackupFormatException('Member ${m.id} refers to a missing group');
      }
    }
    for (final g in groups) {
      final mine = members.where((m) => m.groupId == g.id && m.isMe).length;
      if (mine > 1) {
        throw BackupFormatException('Group ${g.id} has more than one "Tú"');
      }
    }
    for (final e in expenses) {
      if (!groupIds.contains(e.expense.groupId)) {
        throw BackupFormatException(
          'Expense ${e.expense.id} refers to a missing group',
        );
      }
      for (final id in [
        ...e.payers.map((p) => p.memberId),
        ...e.shares.map((s) => s.memberId),
      ]) {
        if (memberGroup[id] != e.expense.groupId) {
          throw BackupFormatException(
            'Expense ${e.expense.id} uses a member outside its group',
          );
        }
      }
      _unique(e.payers.map((p) => p.memberId), 'payer of ${e.expense.id}');
      _unique(
        e.shares.map((s) => s.memberId),
        'participant of ${e.expense.id}',
      );
    }
    for (final s in settlements) {
      if (!groupIds.contains(s.groupId) ||
          memberGroup[s.fromMemberId] != s.groupId ||
          memberGroup[s.toMemberId] != s.groupId) {
        throw BackupFormatException(
          'Payment ${s.id} refers to missing or foreign data',
        );
      }
    }
  }

  // ---- primitive readers -------------------------------------------------

  static void _unique(Iterable<String> ids, String what) {
    final seen = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) throw BackupFormatException('Repeated $what: $id');
    }
  }

  /// Receipts are always `receipts/<file>`: a single safe segment.
  static bool _safeRelative(String path) {
    final parts = path.split('/');
    return parts.length == 2 &&
        parts[0] == 'receipts' &&
        RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$').hasMatch(parts[1]);
  }

  static Map<String, Object?> _map(Object? v, String what) {
    if (v is Map<String, Object?>) return v;
    throw BackupFormatException('$what must be an object');
  }

  static List<Object?> _list(Object? v, String what) {
    if (v is List<Object?>) return v;
    throw BackupFormatException('$what must be a list');
  }

  static int _int(Object? v, String what) {
    if (v is int) return v;
    // JSON "1.0" decodes as double: money never uses floating point.
    throw BackupFormatException('$what must be an integer');
  }

  static int _positive(Object? v, String what) {
    final n = _int(v, what);
    if (n <= 0) throw BackupFormatException('$what must be > 0');
    return n;
  }

  static int _nonNegative(Object? v, String what) {
    final n = _int(v, what);
    if (n < 0) throw BackupFormatException('$what must be >= 0');
    return n;
  }

  static bool _bool(Object? v, String what) {
    if (v is bool) return v;
    throw BackupFormatException('$what must be true or false');
  }

  static String _string(Object? v, String what) {
    if (v is String) return v;
    throw BackupFormatException('$what must be text');
  }

  static String? _stringOrNull(Object? v, String what) =>
      v == null ? null : _string(v, what);

  static String _text(Object? v, String what, {int max = 200}) {
    final s = _string(v, what).trim();
    if (s.isEmpty || s.length > max) {
      throw BackupFormatException('$what must have 1..$max characters');
    }
    return s;
  }

  static String _id(Object? v, String what) {
    final s = _string(v, what);
    if (!isUuidV4(s)) throw BackupFormatException('$what is not a UUID v4');
    return s;
  }

  static String _currency(Object? v, String what) {
    final s = _string(v, what);
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(s)) {
      throw BackupFormatException('$what is not a currency code');
    }
    return s;
  }

  static DateTime _date(Object? v, String what) {
    final parsed = DateTime.tryParse(_string(v, what));
    if (parsed == null) throw BackupFormatException('$what is not a date');
    return parsed.toUtc();
  }

  static DateTime? _dateOrNull(Object? v, String what) =>
      v == null ? null : _date(v, what);
}
