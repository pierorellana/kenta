import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:split_engine/split_engine.dart';

/// Opens the currency picker and returns the chosen currency (null if the
/// sheet is dismissed). Every active ISO 4217 currency is offered; the search
/// box matches the code and the name in the app's language.
Future<Currency?> pickCurrency(BuildContext context, Currency selected) {
  final s = KentaStrings.of(context);
  return showKentaSheet<Currency>(
    context,
    dismissLabel: s.close,
    builder: (_) => _CurrencySheet(selected: selected),
  );
}

/// Lower case without accents, so "dolar" finds "Dólar".
@visibleForTesting
String foldForSearch(String text) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const to = 'aaaaaeeeeiiiiooooouuuunc';
  final out = StringBuffer();
  for (final unit in text.toLowerCase().runes) {
    final ch = String.fromCharCode(unit);
    final i = from.indexOf(ch);
    out.write(i < 0 ? ch : to[i]);
  }
  return out.toString().trim();
}

class _CurrencySheet extends StatefulWidget {
  const _CurrencySheet({required this.selected});

  final Currency selected;

  @override
  State<_CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends State<_CurrencySheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final needle = foldForSearch(_query.text);
    final shown = needle.isEmpty
        ? kCurrencies
        : [
            for (final c in kCurrencies)
              if (foldForSearch('${c.code} ${s.currencyName(c.code)}')
                  .contains(needle))
                c,
          ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitle(s.currencyPickerTitle),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: InputCard(
              child: KentaTextField(
                controller: _query,
                semanticLabel: s.currencySearchHint,
                hint: s.currencySearchHint,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: shown.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        s.currencyNoResults,
                        textAlign: TextAlign.center,
                        style: theme.text.caption,
                      ),
                    )
                  : InsetList(
                      dividerIndent: 16,
                      children: [
                        for (final c in shown)
                          ListRow(
                            title: s.currencyName(c.code),
                            subtitle: c.code,
                            trailing: c.code == widget.selected.code
                                ? KentaIconView(
                                    KentaIcon.check,
                                    color: theme.palette.accentText,
                                    size: 18,
                                  )
                                : Text(c.symbol, style: theme.text.caption),
                            onTap: () => Navigator.of(context).pop(c),
                            semanticLabel:
                                '${s.currencyName(c.code)}, ${c.code}'
                                '${c.code == widget.selected.code ? ', ${s.selected}' : ''}',
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
