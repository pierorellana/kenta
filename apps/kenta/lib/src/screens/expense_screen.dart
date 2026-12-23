import 'package:core_l10n/core_l10n.dart';
import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:split_engine/split_engine.dart';

import '../expense/expense_form_model.dart';
import '../format.dart';
import '../scope.dart';
import 'common.dart';
import 'currency_sheet.dart';
import 'payers_screen.dart';
import 'paywall_screen.dart';
import 'receipt_field.dart';
import 'split_screen.dart';

/// 5 · Nuevo gasto / Editar gasto (modal).
///
/// Pops with the id of the expense if the user deleted it (so the caller can
/// offer to undo it), and with null otherwise.
class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({
    required this.groupId,
    required this.members,
    required this.currency,
    this.editing,
    super.key,
  });

  final String groupId;

  /// In group order.
  final List<MemberRow> members;
  final Currency currency;
  final ExpenseDetail? editing;

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  late final ExpenseFormModel _model = ExpenseFormModel(
    members: widget.members,
    baseCurrency: widget.currency,
    editing: widget.editing,
  );
  late final _amount = TextEditingController(text: _model.amountText);
  late final _description = TextEditingController(text: _model.description);
  late final _note = TextEditingController(text: _model.note);
  late final _rate = TextEditingController(text: _model.rateText);
  bool _saving = false;
  String? _error;

  /// Receipt photo: one picked in this session, not stored yet, with its file
  /// extension; or the stored one (relative path) that the person removed.
  Uint8List? _newPhoto;
  String _newPhotoExtension = 'jpg';
  bool _photoRemoved = false;

  String? get _savedReceipt =>
      _photoRemoved ? null : widget.editing?.expense.receiptPath;

  bool get _isEditing => widget.editing != null;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _note.dispose();
    _rate.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final navigator = Navigator.of(context);
    final draft = _model.toDraft(
      widget.groupId,
      id: widget.editing?.expense.id,
      receiptPath: _savedReceipt,
    );
    if (draft == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final id = await storage.expenses.save(draft);
      final photoSaved = await _storePhoto(storage, id);
      if (!photoSaved && mounted) {
        KentaToast.show(context, message: s.receiptFailed);
      }
      if (mounted) navigator.pop();
    } on Object {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = s.saveExpenseFailed;
        });
      }
    }
  }

  /// Puts the receipt photo where the person left it: a new one is written
  /// and linked, a removed one is deleted. The expense is already saved, so a
  /// failure here only loses the photo. Returns false in that case.
  Future<bool> _storePhoto(KentaStorage storage, String id) async {
    final old = widget.editing?.expense.receiptPath;
    try {
      final photo = _newPhoto;
      if (photo != null) {
        final path = await storage.receipts.save(
          id,
          photo,
          extension: _newPhotoExtension,
        );
        await storage.expenses.setReceiptPath(id, path);
        if (old != null && old != path) await storage.receipts.delete(old);
      } else if (_photoRemoved && old != null) {
        await storage.expenses.setReceiptPath(id, null);
        await storage.receipts.delete(old);
      }
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> _addPhoto() async {
    // Receipt photos are a Pro feature: the Paywall comes first.
    if (!await ensurePro(context, ProFeature.receiptPhotos)) return;
    if (!mounted) return;
    final origin = await pickPhotoOrigin(context);
    if (origin == null || !mounted) return;
    final photo = await context.services.photos.pick(origin);
    if (photo == null || !mounted) return;
    setState(() {
      _newPhoto = Uint8List.fromList(photo.bytes);
      _newPhotoExtension = photo.extension;
      _photoRemoved = false;
    });
  }

  void _viewPhoto() => Navigator.of(context).push<void>(
    KentaModalRoute<void>(
      builder: (_) => ReceiptViewer(bytes: _newPhoto, path: _savedReceipt),
    ),
  );

  void _removePhoto() => setState(() {
    _newPhoto = null;
    _photoRemoved = true;
  });

  Future<void> _delete() async {
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final navigator = Navigator.of(context);
    final id = widget.editing!.expense.id;
    final sure = await showKentaConfirm(
      context,
      title: s.deleteExpenseTitle,
      message: s.deleteExpenseMessage,
      confirmLabel: s.delete,
      cancelLabel: s.cancel,
      destructive: true,
    );
    if (!sure || !mounted) return;
    await storage.expenses.delete(id);
    if (mounted) navigator.pop(id);
  }

  Future<void> _pickDate() async {
    final s = KentaStrings.of(context);
    final locale = Localizations.localeOf(context);
    final picked = await showKentaDatePicker(
      context,
      initial: _model.date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 366)),
      title: s.date,
      confirmLabel: s.done,
      dismissLabel: s.close,
      previousMonthLabel: s.previousMonth,
      nextMonthLabel: s.nextMonth,
      locale: locale,
    );
    if (picked != null) _model.setDate(picked);
  }

  /// Another currency is a Pro feature: free users get the Paywall first.
  Future<void> _pickCurrency() async {
    if (!await ensurePro(context, ProFeature.multiCurrency)) return;
    if (!mounted) return;
    final picked = await pickCurrency(context, _model.currency);
    if (picked == null) return;
    _model.setCurrency(picked);
    // The amount field keeps what the model kept (cut to the new decimals).
    _amount.text = _model.amountText;
    _rate.text = _model.rateText;
  }

  String _currencyText(KentaStrings s) {
    final code = _model.currency.code;
    final name = '$code · ${s.currencyName(code)}';
    return context.entitlement.isPro ? name : '$name · ${s.proBadge}';
  }

  List<Widget> _rateSection(KentaThemeData theme, KentaStrings s) {
    final from = _model.currency.code;
    final to = _model.baseCurrency.code;
    final base = _model.amountBaseMinor;
    return [
      const SizedBox(height: 14),
      InsetCard(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.rateLabel(from), style: theme.onCard.text.caption),
            Row(
              children: [
                Expanded(
                  child: KentaTextField(
                    controller: _rate,
                    semanticLabel: s.rateFieldLabel(from, to),
                    hint: '1.0000',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      DecimalTextInputFormatter(decimals: 6, maxWholeDigits: 7),
                    ],
                    onChanged: _model.setRateText,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  to,
                  style: theme.onCard.text.rowTitle.copyWith(fontSize: 17),
                ),
              ],
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Text(
          base == null
              ? s.rateHelp
              : s.rateConverted(formatMoney(base, _model.baseCurrency)),
          style: theme.text.caption.copyWith(fontSize: 14),
        ),
      ),
    ];
  }

  void _openPayers() => Navigator.of(context)
      .push(KentaPageRoute<void>(builder: (_) => PayersScreen(model: _model)));

  void _openSplit() => Navigator.of(context)
      .push(KentaPageRoute<void>(builder: (_) => SplitScreen(model: _model)));

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final locale = Localizations.localeOf(context);
    return ListenableBuilder(
      listenable: _model,
      builder: (context, scaffold) => DiscardGuard(
        // Only a new expense: an edit is already saved, nothing is lost.
        dirty:
            !_isEditing &&
            !_saving &&
            (_model.amountText.isNotEmpty ||
                _model.description.trim().isNotEmpty ||
                _model.note.trim().isNotEmpty),
        child: scaffold!,
      ),
      child: KentaScaffold(
        body: ListenableBuilder(
          listenable: _model,
          builder: (context, _) {
            final problem = _model.problem;
            final touched =
                _model.amountText.isNotEmpty || _model.description.isNotEmpty;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KentaNavBar(
                  leading: NavAction(
                    label: s.cancel,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  title: _isEditing ? s.editExpense : s.newExpense,
                ),
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    s.amount,
                    style: theme.text.caption.copyWith(fontSize: 15),
                  ),
                ),
                _amountField(theme, s, _model.currency),
                const SizedBox(height: 14),
                InputCard(
                  label: s.concept,
                  child: KentaTextField(
                    controller: _description,
                    semanticLabel: s.descriptionFieldLabel,
                    hint: s.conceptHint,
                    textAlign: TextAlign.end,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    maxLength: 80,
                    onChanged: _model.setDescription,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SelectCard(
                        label: s.paidByLabel,
                        value: _payersText(s),
                        onTap: _openPayers,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: SelectCard(
                        label: s.date,
                        value: dayLabel(s, locale, _model.date),
                        onTap: _pickDate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SelectCard(
                  label: s.currencyLabel,
                  value: _currencyText(s),
                  onTap: _pickCurrency,
                ),
                if (_model.isForeign) ..._rateSection(theme, s),
                const SizedBox(height: 22),
                SectionHeader(
                  s.splitBetween,
                  trailing: Pressable(
                    onTap: _openSplit,
                    semanticLabel: '${s.splitBetween}: ${_splitText(s)}',
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        _splitText(s),
                        style: theme.text.link.copyWith(fontSize: 14),
                      ),
                    ),
                  ),
                ),
                InsetList(
                  children: [
                    for (final m in _model.members)
                      _participant(theme.onCard, s, m),
                  ],
                ),
                const SizedBox(height: 18),
                InputCard(
                  label: s.note,
                  child: KentaTextField(
                    controller: _note,
                    semanticLabel: s.noteFieldLabel,
                    hint: s.noteHint,
                    textAlign: TextAlign.end,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 200,
                    onChanged: _model.setNote,
                  ),
                ),
                const SizedBox(height: 14),
                ReceiptField(
                  newPhoto: _newPhoto,
                  savedPath: _savedReceipt,
                  onAdd: _addPhoto,
                  onView: _viewPhoto,
                  onRemove: _removePhoto,
                ),
                const SizedBox(height: 22),
                SectionHeader(s.category),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in ExpenseCategory.values)
                      ChoicePill(
                        label: categoryName(s, c),
                        selected: _model.category == c,
                        onTap: () => _model.setCategory(c),
                      ),
                  ],
                ),
                if (_error != null || (problem != null && touched))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 14, 8, 0),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _error ?? problemText(s, problem!),
                        style: theme.text.caption.copyWith(
                          fontSize: 14,
                          color: theme.palette.negative,
                        ),
                      ),
                    ),
                  ),
                if (_isEditing) ...[
                  const SizedBox(height: 18),
                  Center(
                    child: TextLinkButton(
                      label: s.delete,
                      color: theme.palette.negative,
                      onPressed: _delete,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        bottom: ListenableBuilder(
          listenable: _model,
          builder: (context, _) => PrimaryButton(
            label: s.saveExpense,
            onPressed: _model.canSave && !_saving ? _save : null,
          ),
        ),
      ),
    );
  }

  Widget _amountField(KentaThemeData theme, KentaStrings s, Currency currency) {
    final style = theme.text.amountHero;
    final hint = minorToPlainText(0, currency.decimals);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(currency.symbol, style: style),
        const SizedBox(width: 2),
        Flexible(
          // The field is as wide as what is typed (or the hint), so symbol and
          // digits stay centred together, like "$68.00" in the prototype.
          child: ListenableBuilder(
            listenable: _amount,
            builder: (context, _) => Stack(
              alignment: Alignment.center,
              children: [
                ExcludeSemantics(
                  child: Opacity(
                    opacity: 0,
                    child: Text(
                      '${_amount.text.isEmpty ? hint : _amount.text}\u200A',
                      style: style,
                      maxLines: 1,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: KentaTextField(
                    controller: _amount,
                    semanticLabel: s.amountFieldLabel,
                    hint: hint,
                    style: style,
                    hintStyle: style.copyWith(color: theme.palette.placeholder),
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: currency.decimals > 0,
                    ),
                    inputFormatters: [
                      DecimalTextInputFormatter(
                        decimals: currency.decimals,
                        maxWholeDigits: kMaxAmountDigits,
                      ),
                    ],
                    autofocus: !_isEditing,
                    onChanged: _model.setAmountText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _participant(KentaThemeData theme, KentaStrings s, MemberRow m) {
    final included = _model.participantIds.contains(m.id);
    final isEqual = _model.splitType == SplitType.equal;
    final share = _model.previewShares[m.id];
    final amount = share == null
        ? null
        : formatMoney(share, _model.baseCurrency);
    return ListRow(
      dense: true,
      leading: MemberAvatar(m),
      title: m.name,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (amount != null)
            Text(amount, style: theme.text.rowTitle.copyWith(fontSize: 17)),
          if (isEqual) ...[
            const SizedBox(width: 4),
            CheckRing(
              checked: included,
              semanticLabel: s.includeInSplit(m.name),
              onChanged: (v) => _model.toggleParticipant(m.id, included: v),
            ),
          ],
        ],
      ),
      onTap: isEqual
          ? () => _model.toggleParticipant(m.id, included: !included)
          : _openSplit,
      semanticLabel: amount == null ? m.name : '${m.name}, $amount',
    );
  }

  String _payersText(KentaStrings s) {
    final payers = _model.payers;
    if (payers.length > 1) return s.payersMany(payers.length);
    return payers.first.name;
  }

  String _splitText(KentaStrings s) {
    final count = _model.splitType == SplitType.equal
        ? _model.participantIds.length
        : _model.splitEntries.length;
    if (count == 0) return s.splitSummaryNone;
    return switch (_model.splitType) {
      SplitType.equal => s.splitSummaryEqual(count),
      SplitType.exact => s.splitSummaryExact,
      SplitType.percent => s.splitSummaryPercent,
      SplitType.shares => s.splitSummaryShares,
    };
  }
}
