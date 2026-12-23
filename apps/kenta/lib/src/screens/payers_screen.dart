import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import '../expense/expense_form_model.dart';
import '../format.dart';
import 'common.dart';

/// "¿Quién pagó?": one person by default, or several with what each put in.
class PayersScreen extends StatefulWidget {
  const PayersScreen({required this.model, super.key});

  final ExpenseFormModel model;

  @override
  State<PayersScreen> createState() => _PayersScreenState();
}

class _PayersScreenState extends State<PayersScreen> {
  late bool _several = widget.model.hasSeveralPayers;
  final _controllers = <String, TextEditingController>{};

  ExpenseFormModel get _model => widget.model;

  TextEditingController _controllerOf(String id) => _controllers.putIfAbsent(
    id,
    () => TextEditingController(text: _model.payerAmountText[id] ?? ''),
  );

  @override
  void initState() {
    super.initState();
    _model.addListener(_syncFields);
  }

  /// The model forgets what each payer put in when only one is left; the
  /// boxes must forget it too, or they would show an amount that no longer
  /// counts.
  void _syncFields() {
    _controllers.forEach((id, controller) {
      final text = _model.payerAmountText[id] ?? '';
      if (controller.text != text) controller.text = text;
    });
  }

  @override
  void dispose() {
    _model.removeListener(_syncFields);
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _setSeveral(bool value) {
    setState(() => _several = value);
    if (!value) {
      _model.setSinglePayer(_model.payers.first.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    return KentaScaffold(
      body: ListenableBuilder(
        listenable: _model,
        builder: (context, _) {
          final showAmounts = _several && _model.payerIds.length > 1;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(title: s.payersTitle, backLabel: s.back),
              InsetCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.multiplePayers,
                        style: theme.onCard.text.body,
                      ),
                    ),
                    KentaSwitch(
                      value: _several,
                      onChanged: _setSeveral,
                      semanticLabel: s.multiplePayers,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 18),
                child: Text(
                  s.payersHelp,
                  style: theme.text.caption.copyWith(fontSize: 14),
                ),
              ),
              InsetList(
                children: [
                  for (final m in _model.members)
                    _row(m, showAmounts: showAmounts, s: s),
                ],
              ),
              if (showAmounts) _remaining(theme, s),
            ],
          );
        },
      ),
      bottom: PrimaryButton(
        label: s.done,
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }

  Widget _row(
    MemberRow m, {
    required bool showAmounts,
    required KentaStrings s,
  }) {
    final selected = _model.payerIds.contains(m.id);
    final amountField = showAmounts && selected
        ? BoxField(
            controller: _controllerOf(m.id),
            semanticLabel: s.payerAmountLabel(m.name),
            decimals: _model.currency.decimals,
            suffix: _model.currency.symbol,
            hint: '0',
            onChanged: (v) => _model.setPayerAmountText(m.id, v),
          )
        : null;
    return ListRow(
      leading: MemberAvatar(m),
      title: m.name,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?amountField,
          if (amountField != null) const SizedBox(width: 8),
          CheckRing(
            checked: selected,
            semanticLabel: m.name,
            onChanged: (v) {
              if (_several) {
                _model.togglePayer(m.id, paid: v);
              } else {
                _model.setSinglePayer(m.id);
              }
            },
          ),
        ],
      ),
      onTap: amountField != null
          ? null
          : () {
              if (_several) {
                _model.togglePayer(m.id, paid: !selected);
              } else {
                _model.setSinglePayer(m.id);
              }
            },
      semanticLabel: m.name,
    );
  }

  Widget _remaining(KentaThemeData theme, KentaStrings s) {
    final remaining = _model.payersRemaining;
    if (remaining == null) return const SizedBox.shrink();
    final currency = _model.currency;
    final (text, color) = remaining == 0
        ? (s.sumMatches, theme.palette.positive)
        : remaining > 0
        ? (
            s.remainingToAssign(formatMoney(remaining, currency)),
            theme.palette.negative,
          )
        : (
            s.overAssigned(formatMoney(-remaining, currency)),
            theme.palette.negative,
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          style: theme.text.rowTitle.copyWith(fontSize: 15, color: color),
        ),
      ),
    );
  }
}
