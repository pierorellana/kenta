import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:split_engine/split_engine.dart';

import '../format.dart';
import '../scope.dart';
import 'common.dart';
import 'expense_screen.dart';
import 'paywall_screen.dart';
import 'people_screen.dart';
import 'share_screen.dart';

/// 3 · Gastos del grupo and 4 · Saldos, as two tabs of the same screen.
class GroupScreen extends StatefulWidget {
  const GroupScreen({required this.groupId, super.key});

  final String groupId;

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen> {
  late final Stream<GroupLedger?> _ledger = context.storage.ledger.watch(
    widget.groupId,
  );
  late final Stream<List<ExpenseDetail>> _expenses = context.storage.expenses
      .watch(widget.groupId);
  int _tab = 0;

  /// This screen showed the "Undo" toast, so it must take it away when it
  /// closes (a toast shown by the screen below must survive).
  bool _ownsToast = false;

  Future<void> _openExpense(
    GroupLedger ledger, [
    ExpenseDetail? editing,
  ]) async {
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final outcome = await Navigator.of(context).push<ExpenseOutcome>(
      KentaModalRoute<ExpenseOutcome>(
        builder: (_) => ExpenseScreen(
          groupId: widget.groupId,
          members: ledger.members,
          currency: currencyOf(ledger.group.baseCurrency),
          editing: editing,
        ),
      ),
    );
    if (outcome == null || !mounted) return;
    _ownsToast = true;
    switch (outcome) {
      case ExpenseDeleted(:final id):
        KentaToast.show(
          context,
          message: s.expenseDeleted,
          actionLabel: s.undo,
          onAction: () {
            KentaToast.hide();
            storage.expenses.restore(id);
          },
        );
      case ExpenseSaved(:final id, :final isNew):
        // A new expense can be taken back right away.
        KentaToast.show(
          context,
          message: isNew ? s.expenseSavedToast : s.expenseUpdatedToast,
          actionLabel: isNew ? s.undo : null,
          onAction: isNew
              ? () {
                  KentaToast.hide();
                  storage.expenses.delete(id);
                }
              : null,
        );
    }
  }

  /// Ticks a payment off: instant feedback and a way to take it back.
  Future<void> _markPaid({
    required String from,
    required String to,
    required int minor,
  }) async {
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final id = await storage.settlements.add(
      groupId: widget.groupId,
      fromMemberId: from,
      toMemberId: to,
      amountMinor: minor,
    );
    unawaited(HapticFeedback.lightImpact());
    if (!mounted) return;
    _ownsToast = true;
    KentaToast.show(
      context,
      message: s.paymentMarkedToast,
      actionLabel: s.undo,
      onAction: () {
        KentaToast.hide();
        storage.settlements.remove(id);
      },
    );
  }

  /// Shares a short message for someone who owes you, with how to pay you.
  Future<void> _remind(
    GroupLedger ledger,
    MemberRow debtor,
    int minor,
    Currency currency,
  ) async {
    final s = KentaStrings.of(context);
    final sharer = context.services.sharer;
    final me = ledger.me;
    final info = me?.paymentInfo.trim() ?? '';
    final text = [
      s.reminderText(
        debtor.name,
        formatMoney(minor, currency),
        ledger.group.name,
      ),
      if (info.isNotEmpty) s.reminderPayInfo(info),
    ].join('\n');
    await sharer.shareText(text);
  }

  Future<void> _openShare() => Navigator.of(context).push<void>(
    KentaPageRoute<void>(builder: (_) => ShareScreen(groupId: widget.groupId)),
  );

  /// Brings an archived group back. Only offered while the person can
  /// change things (during the trial or once unlocked).
  Future<void> _reopen() async {
    final s = KentaStrings.of(context);
    await context.storage.groups.unarchive(widget.groupId);
    if (mounted) KentaToast.show(context, message: s.groupReopenedToast);
  }

  Future<void> _unlock() => ensurePro(context, null);

  Future<void> _archive() async {
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final ok = await showKentaConfirm(
      context,
      title: s.archiveConfirmTitle,
      message: s.archiveConfirmMessage,
      confirmLabel: s.archiveGroup,
      cancelLabel: s.cancel,
    );
    if (!ok || !mounted) return;
    await storage.groups.archive(widget.groupId);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    if (_ownsToast) KentaToast.hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The trial ending (or the purchase) changes what can be done while the
    // screen is open.
    return ListenableBuilder(
      listenable: context.entitlement,
      builder: (context, _) => _buildGroup(context),
    );
  }

  Widget _buildGroup(BuildContext context) {
    final s = KentaStrings.of(context);
    final canEdit = context.entitlement.access.canEdit;
    return StreamBuilder<GroupLedger?>(
      stream: _ledger,
      builder: (context, ledgerSnapshot) {
        final ledger = ledgerSnapshot.data;
        if (ledger == null) {
          return KentaScaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KentaNavBar(
                  leading: BackLink(
                    label: s.groupsTitle,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ],
            ),
          );
        }
        final currency = currencyOf(ledger.group.baseCurrency);
        // An archived group is finished: it can be read and shared, not
        // changed, until it is reopened. With the trial over, every group is
        // like that until Kenta is unlocked.
        final archived = ledger.group.archivedAt != null;
        final readOnly = archived || !canEdit;
        return KentaScaffold(
          animateEntrance: true,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(ledger: ledger, expired: !canEdit),
              // The expenses stream stays subscribed on every tab (these
              // streams can be listened to only once, and switching tabs
              // must not tear the subscription down).
              StreamBuilder<List<ExpenseDetail>>(
                stream: _expenses,
                builder: (context, snapshot) => switch (_tab) {
                  0 => _ExpensesTab(
                    ledger: ledger,
                    currency: currency,
                    expenses: snapshot.data,
                    onOpen: readOnly ? null : (e) => _openExpense(ledger, e),
                    onReopen: archived && canEdit ? _reopen : null,
                    onUnlock: canEdit ? null : _unlock,
                  ),
                  1 => _BalancesTab(
                    ledger: ledger,
                    currency: currency,
                    readOnly: readOnly,
                    onShare: _openShare,
                    onMarkPaid: _markPaid,
                    onRemind: (debtor, minor) =>
                        _remind(ledger, debtor, minor, currency),
                  ),
                  _ => PeopleTab(
                    ledger: ledger,
                    onArchive: _archive,
                    locked: !canEdit,
                  ),
                },
              ),
            ],
          ),
          // Everything you tap lives in the bar, where the thumb rests: the
          // way back, the three tabs and the main action in the middle.
          bottom: KentaBottomBar(
            items: [
              KentaBarItem(
                icon: KentaIcon.back,
                label: s.groupsTitle,
                onTap: () => Navigator.of(context).maybePop(),
              ),
              KentaBarItem(
                icon: KentaIcon.receipt,
                label: s.tabExpenses,
                selected: _tab == 0,
                onTap: () => setState(() => _tab = 0),
              ),
              if (!readOnly)
                KentaBarItem(
                  icon: KentaIcon.plus,
                  label: s.addExpense,
                  prominent: true,
                  onTap: () => _openExpense(ledger),
                ),
              KentaBarItem(
                icon: KentaIcon.balance,
                label: s.tabBalances,
                selected: _tab == 1,
                onTap: () => setState(() => _tab = 1),
              ),
              KentaBarItem(
                icon: KentaIcon.people,
                label: s.people,
                selected: _tab == 2,
                onTap: () => setState(() => _tab = 2),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.ledger, required this.expired});

  final GroupLedger ledger;

  /// The trial is over: say why nothing can be changed.
  final bool expired;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: LargeTitle(ledger.group.name),
        ),
        if (ledger.group.archivedAt != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: KentaChip(s.archivedLabel),
          ),
          const SizedBox(height: 8),
          Text(
            s.archivedReadOnlyHint,
            style: theme.text.caption.copyWith(fontSize: 14),
          ),
        ],
        if (expired) ...[
          const SizedBox(height: 8),
          Text(
            s.trialEndedHint,
            style: theme.text.caption.copyWith(fontSize: 14),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          '${namesLine(s, ledger.members)} · ${ledger.group.baseCurrency}',
          style: theme.text.subtitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _ExpensesTab extends StatelessWidget {
  const _ExpensesTab({
    required this.ledger,
    required this.currency,
    required this.expenses,
    required this.onOpen,
    this.onReopen,
    this.onUnlock,
  });

  final GroupLedger ledger;
  final Currency currency;
  final List<ExpenseDetail>? expenses;

  /// Archived group: the way to bring it back, shown under the list.
  final VoidCallback? onReopen;

  /// Trial over: the way to unlock Kenta, shown under the list.
  final VoidCallback? onUnlock;

  /// Null in an archived group: the rows are for reading only.
  final ValueChanged<ExpenseDetail>? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final locale = Localizations.localeOf(context);
    final mine = ledger.myBalanceMinor ?? 0;
    final list = expenses ?? const <ExpenseDetail>[];

    Widget stat(String label, Widget value) => Expanded(
      child: InsetCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.text.caption.copyWith(fontSize: 14)),
            const SizedBox(height: 4),
            value,
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            stat(
              s.groupTotal,
              AmountText(formatMoney(ledger.totalSpentBase, currency)),
            ),
            const SizedBox(width: 14),
            stat(
              s.yourBalance,
              AmountText(
                formatMoney(mine, currency, sign: MoneySign.always),
                color: mine > 0
                    ? theme.palette.positive
                    : mine < 0
                    ? theme.palette.negative
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (list.isEmpty && expenses != null)
          EmptyState(title: s.noExpensesTitle, hint: s.noExpensesHint)
        else if (list.isNotEmpty) ...[
          SectionHeader(
            s.expensesHeader,
            trailing: Text(
              s.expenseCount(list.length),
              style: theme.text.caption.copyWith(fontSize: 14),
            ),
          ),
          InsetList(
            children: [
              for (final e in list) _expenseRow(context, s, locale, e),
            ],
          ),
        ],
        if (onReopen != null) ...[
          const SizedBox(height: 20),
          PrimaryButton(label: s.unarchiveGroup, onPressed: onReopen),
        ],
        if (onUnlock != null) ...[
          const SizedBox(height: 20),
          PrimaryButton(label: s.unlockNoPrice, onPressed: onUnlock),
        ],
      ],
    );
  }

  Widget _expenseRow(
    BuildContext context,
    KentaStrings s,
    Locale locale,
    ExpenseDetail e,
  ) {
    final theme = context.kenta;
    final payerRows = e.payers;
    MemberRow? first;
    for (final m in ledger.members) {
      if (payerRows.any((p) => p.memberId == m.id)) {
        first = m;
        break;
      }
    }
    final paidBy = payerRows.length > 1
        ? s.paidByMany(payerRows.length)
        : first == null
        ? ''
        : first.isMe
        ? s.paidByYou
        : s.paidByName(first.name);
    final subtitle =
        '$paidBy · ${dayLabel(s, locale, e.expense.date.toLocal())}';
    final amount = formatMoney(
      e.expense.amountMinor,
      currencyOf(e.expense.currency),
    );
    return ListRow(
      leading: first == null
          ? const SizedBox(width: 40, height: 40)
          : MemberAvatar(first),
      title: e.expense.description,
      subtitle: subtitle,
      trailing: Text(amount, style: theme.text.rowTitle.copyWith(fontSize: 17)),
      onTap: onOpen == null ? null : () => onOpen!(e),
      semanticLabel: s.expenseRowLabel(e.expense.description, subtitle, amount),
    );
  }
}

class _BalancesTab extends StatelessWidget {
  const _BalancesTab({
    required this.ledger,
    required this.currency,
    required this.readOnly,
    required this.onShare,
    required this.onMarkPaid,
    required this.onRemind,
  });

  final GroupLedger ledger;
  final Currency currency;

  /// Archived group: payments can be read, not marked.
  final bool readOnly;
  final VoidCallback onShare;
  final Future<void> Function({
    required String from,
    required String to,
    required int minor,
  })
  onMarkPaid;

  /// Shares a reminder for [debtor], who owes you [minor].
  final Future<void> Function(MemberRow debtor, int minor) onRemind;

  String _paymentTitle(KentaStrings s, String from, String to) {
    final a = ledger.memberById(from);
    final b = ledger.memberById(to);
    if (a.isMe) return s.youPayName(b.name);
    if (b.isMe) return s.namePaysYou(a.name);
    return s.namePaysName(a.name, b.name);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final me = ledger.me;
    final mine = ledger.myBalanceMinor ?? 0;
    final pending = ledger.transfers;
    final done = ledger.settlements;

    final myLines = [
      for (final t in pending)
        if (me != null && t.toMemberId == me.id)
          s.nameOwesYou(
            ledger.memberById(t.fromMemberId).name,
            formatMoney(t.amountMinor, currency),
          )
        else if (me != null && t.fromMemberId == me.id)
          s.youOweName(
            formatMoney(t.amountMinor, currency),
            ledger.memberById(t.toMemberId).name,
          ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InsetCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.yourBalance,
                style: theme.text.caption.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 4),
              AmountText(
                mine > 0
                    ? s.balanceOwedToYou(formatMoney(mine, currency))
                    : mine < 0
                    ? s.balanceYouOwe(formatMoney(-mine, currency))
                    : s.balanceSettled,
                size: AmountSize.balance,
              ),
              for (final line in myLines) ...[
                const SizedBox(height: 4),
                Text(line, style: theme.text.caption.copyWith(fontSize: 16)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 28),
        if (pending.isEmpty && done.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              s.nobodyOwesAnything,
              style: theme.text.caption.copyWith(fontSize: 16),
            ),
          ),
        if (pending.isNotEmpty) ...[
          SectionHeader(
            s.settleHeader,
            trailing: Text(
              s.paymentsRemaining(pending.length),
              style: theme.text.caption.copyWith(fontSize: 14),
            ),
          ),
          InsetList(
            children: [
              for (final t in pending)
                _paymentRow(
                  context,
                  s,
                  from: t.fromMemberId,
                  to: t.toMemberId,
                  minor: t.amountMinor,
                  checked: false,
                  onChanged: (_) => onMarkPaid(
                    from: t.fromMemberId,
                    to: t.toMemberId,
                    minor: t.amountMinor,
                  ),
                  onRemind: !readOnly && t.toMemberId == ledger.me?.id
                      ? () => onRemind(
                          ledger.memberById(t.fromMemberId),
                          t.amountMinor,
                        )
                      : null,
                ),
            ],
          ),
          if (!readOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
              child: Text(
                s.tapToMark,
                style: theme.text.caption.copyWith(fontSize: 15),
              ),
            ),
        ] else if (done.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              s.nobodyOwesAnything,
              style: theme.text.caption.copyWith(fontSize: 16),
            ),
          ),
        if (done.isNotEmpty) ...[
          const SizedBox(height: 28),
          SectionHeader(s.paymentsDoneHeader),
          InsetList(
            children: [
              for (final p in done)
                _paymentRow(
                  context,
                  s,
                  from: p.fromMemberId,
                  to: p.toMemberId,
                  minor: p.amountMinor,
                  checked: true,
                  onChanged: (_) => storage.settlements.remove(p.id),
                ),
            ],
          ),
        ],
        const SizedBox(height: 28),
        PrimaryButton(
          label: s.shareSummary,
          icon: KentaIcon.share,
          onPressed: onShare,
        ),
      ],
    );
  }

  Widget _paymentRow(
    BuildContext context,
    KentaStrings s, {
    required String from,
    required String to,
    required int minor,
    required bool checked,
    required ValueChanged<bool> onChanged,
    VoidCallback? onRemind,
  }) {
    final change = readOnly ? null : onChanged;
    final theme = context.kenta;
    final title = _paymentTitle(s, from, to);
    final amount = formatMoney(minor, currency);
    return ListRow(
      leading: MemberAvatar(ledger.memberById(from)),
      title: title,
      subtitle: checked ? s.statusDone : s.statusPending,
      dimmed: checked,
      action: onRemind == null
          ? null
          : Pressable(
              onTap: onRemind,
              semanticLabel: s.remindAction(ledger.memberById(from).name),
              child: SizedBox(
                width: KentaMetrics.minTarget,
                height: KentaMetrics.minTarget,
                child: Center(
                  child: KentaIconView(
                    KentaIcon.bell,
                    color: theme.palette.textSecondary,
                    size: 20,
                  ),
                ),
              ),
            ),
      // The whole row does what the ring does, so it speaks as one control.
      semanticLabel: checked
          ? s.markAsNotPaid('$title, $amount')
          : s.markAsPaid('$title, $amount'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(amount, style: theme.text.rowTitle.copyWith(fontSize: 17)),
          const SizedBox(width: 4),
          CheckRing(
            checked: checked,
            semanticLabel: checked
                ? s.markAsNotPaid('$title, $amount')
                : s.markAsPaid('$title, $amount'),
            onChanged: change,
          ),
        ],
      ),
      onTap: change == null ? null : () => change(!checked),
    );
  }
}
