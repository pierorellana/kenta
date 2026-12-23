import 'package:core_l10n/core_l10n.dart';
import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:split_engine/split_engine.dart';

import '../format.dart';
import '../scope.dart';
import 'common.dart';
import 'expense_screen.dart';
import 'group_menu.dart';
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
    final deleted = await Navigator.of(context).push<String>(
      KentaModalRoute<String>(
        builder: (_) => ExpenseScreen(
          groupId: widget.groupId,
          members: ledger.members,
          currency: currencyOf(ledger.group.baseCurrency),
          editing: editing,
        ),
      ),
    );
    if (deleted == null || !mounted) return;
    _ownsToast = true;
    KentaToast.show(
      context,
      message: s.expenseDeleted,
      actionLabel: s.undo,
      onAction: () {
        KentaToast.hide();
        storage.expenses.restore(deleted);
      },
    );
  }

  Future<void> _openShare() => Navigator.of(context).push<void>(
    KentaPageRoute<void>(builder: (_) => ShareScreen(groupId: widget.groupId)),
  );

  /// Reopening makes the group count again, like creating one: if the free
  /// slots are taken, this is a moment for the Paywall.
  Future<void> _reopen() async {
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final counted = await storage.groups.countTowardFreeLimit();
    if (!mounted) return;
    if (!FreePlan.canCreateGroup(
      countedGroups: counted,
      isPro: context.entitlement.isPro,
    )) {
      if (!await ensurePro(context, ProFeature.unlimitedGroups)) return;
      if (!mounted) return;
    }
    await storage.groups.unarchive(widget.groupId);
    if (mounted) KentaToast.show(context, message: s.groupReopenedToast);
  }

  Future<void> _menu(GroupLedger ledger) async {
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final archived = ledger.group.archivedAt != null;
    final action = await showGroupMenu(context, archived: archived);
    if (action == null || !mounted) return;
    switch (action) {
      case GroupAction.share:
        await _openShare();
      case GroupAction.people:
        await Navigator.of(context).push<void>(
          KentaPageRoute<void>(
            builder: (_) => PeopleScreen(groupId: widget.groupId),
          ),
        );
      case GroupAction.archive:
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
      case GroupAction.unarchive:
        await _reopen();
    }
  }

  @override
  void dispose() {
    if (_ownsToast) KentaToast.hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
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
        // changed, until it is reopened.
        final readOnly = ledger.group.archivedAt != null;
        return KentaScaffold(
          animateEntrance: true,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(
                ledger: ledger,
                tab: _tab,
                onTab: (v) => setState(() => _tab = v),
                onMenu: () => _menu(ledger),
              ),
              // The expenses stream stays subscribed on both tabs (these
              // streams can be listened to only once, and switching tabs
              // must not tear the subscription down).
              StreamBuilder<List<ExpenseDetail>>(
                stream: _expenses,
                builder: (context, snapshot) => _tab == 0
                    ? _ExpensesTab(
                        ledger: ledger,
                        currency: currency,
                        expenses: snapshot.data,
                        onOpen: readOnly
                            ? null
                            : (e) => _openExpense(ledger, e),
                      )
                    : _BalancesTab(
                        ledger: ledger,
                        currency: currency,
                        readOnly: readOnly,
                      ),
              ),
            ],
          ),
          bottom: _tab == 0
              ? (readOnly
                    ? PrimaryButton(label: s.unarchiveGroup, onPressed: _reopen)
                    : PrimaryButton(
                        label: s.addExpense,
                        icon: KentaIcon.plus,
                        onPressed: () => _openExpense(ledger),
                      ))
              : PrimaryButton(
                  label: s.shareSummary,
                  icon: KentaIcon.share,
                  onPressed: _openShare,
                ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.ledger,
    required this.tab,
    required this.onTab,
    required this.onMenu,
  });

  final GroupLedger ledger;
  final int tab;
  final ValueChanged<int> onTab;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KentaNavBar(
          leading: BackLink(
            label: s.groupsTitle,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          trailing: GlassCircleButton(
            icon: KentaIcon.more,
            semanticLabel: s.moreOptions,
            onPressed: onMenu,
          ),
        ),
        const SizedBox(height: 4),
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
        const SizedBox(height: 4),
        Text(
          '${namesLine(s, ledger.members)} · ${ledger.group.baseCurrency}',
          style: theme.text.subtitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 16),
        SegmentedControl(
          labels: [s.tabExpenses, s.tabBalances],
          selectedIndex: tab,
          onChanged: onTab,
        ),
        const SizedBox(height: 16),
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
  });

  final GroupLedger ledger;
  final Currency currency;
  final List<ExpenseDetail>? expenses;

  /// Null in an archived group: the rows are for reading only.
  final ValueChanged<ExpenseDetail>? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final locale = Localizations.localeOf(context);
    final mine = ledger.myBalanceMinor ?? 0;
    final list = expenses ?? const <ExpenseDetail>[];
    final card = theme.onCard;

    Widget stat(String label, Widget value) => Expanded(
      child: InsetCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: card.text.caption.copyWith(fontSize: 14)),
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
                    ? card.palette.positive
                    : mine < 0
                    ? card.palette.negative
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
      ],
    );
  }

  Widget _expenseRow(
    BuildContext context,
    KentaStrings s,
    Locale locale,
    ExpenseDetail e,
  ) {
    final theme = context.kenta.onCard;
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
  });

  final GroupLedger ledger;
  final Currency currency;

  /// Archived group: payments can be read, not marked.
  final bool readOnly;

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
                style: theme.onCard.text.caption.copyWith(fontSize: 14),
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
                Text(
                  line,
                  style: theme.onCard.text.caption.copyWith(fontSize: 16),
                ),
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
                  onChanged: (_) => storage.settlements.add(
                    groupId: ledger.group.id,
                    fromMemberId: t.fromMemberId,
                    toMemberId: t.toMemberId,
                    amountMinor: t.amountMinor,
                  ),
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
  }) {
    final change = readOnly ? null : onChanged;
    final theme = context.kenta.onCard;
    final title = _paymentTitle(s, from, to);
    final amount = formatMoney(minor, currency);
    return ListRow(
      leading: MemberAvatar(ledger.memberById(from)),
      title: title,
      subtitle: checked ? s.statusDone : s.statusPending,
      dimmed: checked,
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
