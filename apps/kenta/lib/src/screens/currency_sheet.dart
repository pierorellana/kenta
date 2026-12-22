import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:split_engine/split_engine.dart';

/// Opens the currency picker and returns the chosen currency (null if the
/// sheet is dismissed).
Future<Currency?> pickCurrency(BuildContext context, Currency selected) {
  final s = KentaStrings.of(context);
  return showKentaSheet<Currency>(
    context,
    dismissLabel: s.close,
    builder: (_) => _CurrencySheet(selected: selected),
  );
}

class _CurrencySheet extends StatelessWidget {
  const _CurrencySheet({required this.selected});

  final Currency selected;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(s.currencyPickerTitle),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: InsetList(
              dividerIndent: 16,
              children: [
                for (final c in kCurrencies)
                  ListRow(
                    title: s.currencyName(c.code),
                    subtitle: c.code,
                    trailing: c.code == selected.code
                        ? KentaIconView(
                            KentaIcon.check,
                            color: theme.palette.accentText,
                            size: 18,
                          )
                        : Text(c.symbol, style: theme.text.caption),
                    onTap: () => Navigator.of(context).pop(c),
                    semanticLabel:
                        '${s.currencyName(c.code)}, ${c.code}'
                        '${c.code == selected.code ? ', ${s.selected}' : ''}',
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
