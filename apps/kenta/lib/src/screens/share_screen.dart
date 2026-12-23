import 'package:core_l10n/core_l10n.dart';
import 'package:core_paywall/core_paywall.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import '../scope.dart';
import '../summary/summary_card.dart';
import '../summary/summary_data.dart';
import '../summary/summary_pdf.dart';
import '../summary/summary_text.dart';
import 'common.dart';
import 'paywall_screen.dart';
import 'people_screen.dart';

/// 8 · Compartir resumen: a preview of what people will receive, and three
/// ways to send it. The person on the other side needs nothing installed.
class ShareScreen extends StatefulWidget {
  const ShareScreen({required this.groupId, super.key});

  final String groupId;

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final _cardKey = GlobalKey();
  late Future<SummaryData?> _data = _load();
  bool _busy = false;

  Future<SummaryData?> _load() async {
    final storage = context.storage;
    final ledger = await storage.ledger.load(widget.groupId);
    if (ledger == null) return null;
    final expenses = await storage.expenses.list(widget.groupId);
    return SummaryData.from(ledger, expenses);
  }

  Rect? _origin() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _share(Future<void> Function() action) async {
    if (_busy) return;
    final s = KentaStrings.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } on Object {
      if (mounted) KentaToast.show(context, message: s.shareFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _asText(SummaryData data) => _share(() {
    final s = KentaStrings.of(context);
    return context.services.sharer.shareText(
      buildSummaryText(s, data, watermark: !context.entitlement.isPro),
      origin: _origin(),
    );
  });

  Future<void> _asImage(SummaryData data) => _share(() async {
    final sharer = context.services.sharer;
    final origin = _origin();
    final bytes = await capturePng(_cardKey);
    await sharer.shareFile(
      bytes,
      name: '${_fileName(data.groupName)}.png',
      mimeType: 'image/png',
      origin: origin,
    );
  });

  Future<void> _asPdf(SummaryData data) async {
    // The PDF is a Pro feature: ask for the unlock first.
    if (!await ensurePro(context, ProFeature.pdfSummary)) return;
    if (!mounted) return;
    await _share(() async {
      final s = KentaStrings.of(context);
      final sharer = context.services.sharer;
      final tag = Localizations.localeOf(context).toLanguageTag();
      final origin = _origin();
      final bytes = await buildSummaryPdf(s, tag, data, await PdfFonts.load());
      await sharer.shareFile(
        bytes,
        name: '${_fileName(data.groupName)}.pdf',
        mimeType: 'application/pdf',
        origin: origin,
      );
    });
  }

  /// `kenta-viaje-a-cuenca`: letters and digits only, safe in any file system.
  static String _fileName(String groupName) {
    final slug = groupName
        .toLowerCase()
        .replaceAll(RegExp('[áàä]'), 'a')
        .replaceAll(RegExp('[éèë]'), 'e')
        .replaceAll(RegExp('[íìï]'), 'i')
        .replaceAll(RegExp('[óòö]'), 'o')
        .replaceAll(RegExp('[úùü]'), 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'kenta' : 'kenta-$slug';
  }

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
    final theme = context.kenta;
    final entitlement = context.entitlement;
    return FutureBuilder<SummaryData?>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        return KentaScaffold(
          body: ListenableBuilder(
            listenable: entitlement,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScreenHeader(
                  title: s.shareSummary,
                  backLabel: data?.groupName ?? s.back,
                  subtitle: s.shareLead,
                ),
                if (data != null) ...[
                  Semantics(
                    label: s.sharePreviewLabel,
                    child: RepaintBoundary(
                      key: _cardKey,
                      child: SummaryCard(
                        data: data,
                        watermark: !entitlement.isPro,
                      ),
                    ),
                  ),
                  if (!entitlement.isPro)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextLinkButton(
                        label: s.shareRemoveWatermark,
                        onPressed: () =>
                            ensurePro(context, ProFeature.noWatermark),
                      ),
                    ),
                  const SizedBox(height: 8),
                  _NameHint(groupId: widget.groupId, reload: _reload),
                  const SizedBox(height: 12),
                  SectionHeader(s.shareSectionTitle),
                  InsetList(
                    dividerIndent: 56,
                    children: [
                      _shareRow(
                        s.shareAsText,
                        () => _asText(data),
                        busy: _busy,
                      ),
                      _shareRow(
                        s.shareAsImage,
                        () => _asImage(data),
                        busy: _busy,
                      ),
                      _shareRow(
                        s.shareAsPdf,
                        () => _asPdf(data),
                        busy: _busy,
                        pro: !entitlement.isPro,
                      ),
                    ],
                  ),
                ] else if (snapshot.connectionState == ConnectionState.done)
                  Text(s.shareFailed, style: theme.text.caption),
              ],
            ),
          ),
        );
      },
    );
  }

  void _reload() => setState(() => _data = _load());

  Widget _shareRow(
    String label,
    VoidCallback onTap, {
    required bool busy,
    bool pro = false,
  }) {
    final theme = context.kenta.onCard;
    final s = KentaStrings.of(context);
    return ListRow(
      leading: KentaIconView(
        KentaIcon.share,
        color: theme.palette.accentText,
        size: 22,
      ),
      title: label,
      trailing: pro ? KentaChip(s.proBadge) : null,
      showChevron: true,
      dimmed: busy,
      onTap: busy ? null : onTap,
      semanticLabel: pro ? '$label, ${s.proBadge}' : label,
    );
  }
}

/// "Apareces como «Tú»": the summary goes to other people, who do not know
/// who "Tú" is. Offers to change it, as long as it still has the default name.
class _NameHint extends StatelessWidget {
  const _NameHint({required this.groupId, required this.reload});

  final String groupId;
  final VoidCallback reload;

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
    final theme = context.kenta;
    return FutureBuilder<GroupLedger?>(
      future: context.storage.ledger.load(groupId),
      builder: (context, snapshot) {
        final me = snapshot.data?.me;
        if (me == null) return const SizedBox.shrink();
        final lower = me.name.trim().toLowerCase();
        if (lower != 'tú' && lower != 'you') return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.shareYouAppearAs(me.name),
              style: theme.text.caption.copyWith(fontSize: 14),
            ),
            TextLinkButton(
              label: s.shareChangeName,
              onPressed: () async {
                await Navigator.of(context).push<void>(
                  KentaPageRoute<void>(
                    builder: (_) => PeopleScreen(groupId: groupId),
                  ),
                );
                reload();
              },
            ),
          ],
        );
      },
    );
  }
}
