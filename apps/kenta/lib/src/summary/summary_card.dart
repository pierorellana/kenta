import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:split_engine/split_engine.dart';

import 'summary_data.dart';

/// The summary drawn as a card. It is both the preview on screen and the
/// picture that gets shared, so what you see is what they receive.
///
/// Always light, whatever the app's theme: a picture sent to someone else
/// should look the same for everyone.
class SummaryCard extends StatelessWidget {
  const SummaryCard({required this.data, required this.watermark, super.key});

  final SummaryData data;
  final bool watermark;

  @override
  Widget build(BuildContext context) => KentaTheme(
    mode: KentaThemeMode.light,
    child: Builder(builder: (context) => _build(context)),
  );

  Widget _build(BuildContext context) {
    final theme = context.kenta;
    final palette = theme.palette;
    final s = KentaStrings.of(context);

    Widget line(
      String left,
      String right, {
      Color? color,
      String? note,
      bool strong = false,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  left,
                  style: theme.text.body.copyWith(
                    fontSize: 16,
                    color: palette.text,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                right,
                style: theme.text.rowTitle.copyWith(
                  fontSize: 16,
                  color: color ?? palette.text,
                ),
              ),
            ],
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                note,
                style: theme.text.caption.copyWith(fontSize: 13),
              ),
            ),
        ],
      ),
    );

    Widget header(String text) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 4),
      child: Text(
        text.toUpperCase(),
        style: theme.text.caption.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.mint, palette.background],
          stops: const [0, 0.35],
        ),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const KentaLogo(size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    data.groupName,
                    style: theme.text.navTitle.copyWith(fontSize: 22),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              s.summaryTotalLine(
                data.money(data.totalMinor),
                s.peopleCount(data.people.length),
              ),
              style: theme.text.subtitle.copyWith(fontSize: 15),
            ),
            if (data.pending.isEmpty) ...[
              header(s.summarySettleHeader),
              Text(
                s.summaryAllSettled,
                style: theme.text.body.copyWith(fontSize: 16),
              ),
            ] else ...[
              header(s.summarySettleHeader),
              for (final t in data.pending)
                line(
                  '${t.from} → ${t.to}',
                  data.money(t.amountMinor),
                  color: palette.accentText,
                  note: t.toPaymentInfo.isEmpty
                      ? null
                      : s.summaryPayTo(t.to, t.toPaymentInfo),
                ),
            ],
            header(s.summaryBalancesHeader),
            for (final p in data.people)
              line(
                p.name,
                data.money(p.balanceMinor, sign: MoneySign.always),
                color: p.balanceMinor > 0
                    ? palette.positive
                    : p.balanceMinor < 0
                    ? palette.negative
                    : palette.textSecondary,
              ),
            if (data.done.isNotEmpty) ...[
              header(s.summaryDoneHeader),
              for (final t in data.done)
                line(
                  '${t.from} → ${t.to}',
                  data.money(t.amountMinor),
                  color: palette.textSecondary,
                ),
            ],
            if (watermark) ...[
              const SizedBox(height: 18),
              Center(
                child: Text(
                  kStoreLink.isEmpty
                      ? s.madeWithKenta
                      : '${s.madeWithKenta} · $kStoreLink',
                  style: theme.text.caption.copyWith(fontSize: 13),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Takes a picture of the card inside [boundaryKey] as PNG bytes.
Future<Uint8List> capturePng(
  GlobalKey boundaryKey, {
  double pixelRatio = 3,
}) async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: pixelRatio);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}
