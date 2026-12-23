import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:split_engine/split_engine.dart';

import '../expense/expense_form_model.dart';
import '../format.dart';
import 'common.dart';

/// "Dividir gasto": equal, exact amounts, percentages or shares.
class SplitScreen extends StatefulWidget {
  const SplitScreen({required this.model, super.key});

  final ExpenseFormModel model;

  @override
  State<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends State<SplitScreen> {
  static const _types = [
    SplitType.equal,
    SplitType.exact,
    SplitType.percent,
    SplitType.shares,
  ];

  final _controllers = <String, TextEditingController>{};

  ExpenseFormModel get _model => widget.model;

  TextEditingController _controllerOf(SplitType type, String id) =>
      _controllers.putIfAbsent(
        '${type.name}:$id',
        () => TextEditingController(text: _model.weightText[type]?[id] ?? ''),
      );

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
    return KentaScaffold(
      body: ListenableBuilder(
        listenable: _model,
        builder: (context, _) {
          final type = _model.splitType;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(title: s.splitTitle, backLabel: s.back),
              SegmentedControl(
                labels: [
                  s.splitTabEqual,
                  s.splitTabExact,
                  s.splitTabPercent,
                  s.splitTabShares,
                ],
                selectedIndex: _types.indexOf(type),
                onChanged: (i) => _model.setSplitType(_types[i]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 14, 8, 16),
                child: Text(switch (type) {
                  SplitType.equal => s.splitHelpEqual,
                  SplitType.exact => s.splitHelpExact,
                  SplitType.percent => s.splitHelpPercent,
                  SplitType.shares => s.splitHelpShares,
                }, style: context.kenta.text.caption.copyWith(fontSize: 14)),
              ),
              InsetList(
                children: [
                  for (final m in _model.members) _row(context, m, type, s),
                ],
              ),
              _footer(context, type, s),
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
    BuildContext context,
    MemberRow m,
    SplitType type,
    KentaStrings s,
  ) {
    final preview = _model.previewShares[m.id];
    final amount = preview == null
        ? null
        : formatMoney(preview, _model.baseCurrency);
    if (type == SplitType.equal) {
      final included = _model.participantIds.contains(m.id);
      return ListRow(
        leading: MemberAvatar(m),
        title: m.name,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (included && amount != null)
              Text(
                amount,
                style: context.kenta.onCard.text.rowTitle.copyWith(
                  fontSize: 17,
                ),
              ),
            const SizedBox(width: 4),
            CheckRing(
              checked: included,
              semanticLabel: s.includeInSplit(m.name),
              onChanged: (v) => _model.toggleParticipant(m.id, included: v),
            ),
          ],
        ),
        onTap: () => _model.toggleParticipant(m.id, included: !included),
        semanticLabel: s.includeInSplit(m.name),
      );
    }
    final controller = _controllerOf(type, m.id);
    final decimals = switch (type) {
      SplitType.exact => _model.currency.decimals,
      SplitType.percent => 2,
      _ => 0,
    };
    final label = switch (type) {
      SplitType.exact => s.amountOfLabel(m.name),
      SplitType.percent => s.percentLabel(m.name),
      _ => s.sharesOfLabel(m.name),
    };
    return FieldRowShell(
      leading: MemberAvatar(m),
      trailing: BoxField(
        controller: controller,
        semanticLabel: label,
        decimals: decimals,
        maxWholeDigits: switch (type) {
          SplitType.percent => 3,
          SplitType.shares => 6,
          _ => kMaxAmountDigits,
        },
        suffix: switch (type) {
          SplitType.exact => _model.currency.symbol,
          SplitType.percent => '%',
          _ => null,
        },
        hint: '0',
        width: 116,
        onChanged: (v) => _model.setWeightText(m.id, v),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            m.name,
            style: context.kenta.onCard.text.rowLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (amount != null && type != SplitType.exact)
            Text(amount, style: context.kenta.onCard.text.caption),
        ],
      ),
    );
  }

  /// "Faltan $2.00", "Sobran 10%" or "La suma coincide".
  Widget _footer(BuildContext context, SplitType type, KentaStrings s) {
    final theme = context.kenta;
    final remaining = _model.splitRemaining;
    if (remaining == null) return const SizedBox.shrink();
    final String text;
    if (remaining == 0) {
      text = s.sumMatches;
    } else if (type == SplitType.exact) {
      final money = formatMoney(remaining.abs(), _model.currency);
      text = remaining > 0 ? s.remainingToAssign(money) : s.overAssigned(money);
    } else {
      final value = moneyFormatter.formatNumber(remaining.abs(), 2);
      text = remaining > 0 ? s.remainingPercent(value) : s.overPercent(value);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          style: theme.text.rowTitle.copyWith(
            fontSize: 15,
            color: remaining == 0
                ? theme.palette.positive
                : theme.palette.negative,
          ),
        ),
      ),
    );
  }
}
