import 'dart:typed_data';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_paywall/core_paywall.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import '../scope.dart';
import '../services/platform_services.dart';

/// The "Recibo" part of the expense form: add a photo (Pro), see it, remove
/// it. It only shows what to draw; the screen decides what to save.
class ReceiptField extends StatelessWidget {
  const ReceiptField({
    required this.newPhoto,
    required this.savedPath,
    required this.onAdd,
    required this.onView,
    required this.onRemove,
    super.key,
  });

  /// A photo picked in this session, not saved yet.
  final Uint8List? newPhoto;

  /// The photo already stored with the expense (relative path), if any.
  final String? savedPath;
  final VoidCallback onAdd;
  final VoidCallback onView;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final has = newPhoto != null || savedPath != null;

    if (!has) {
      return Pressable(
        onTap: onAdd,
        semanticLabel: s.receiptAdd,
        minSize: 56,
        child: InsetCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              KentaIconView(
                KentaIcon.camera,
                color: theme.palette.accentText,
                size: 22,
              ),
              const SizedBox(width: 14),
              Expanded(child: Text(s.receiptAdd, style: theme.text.body)),
              if (!context.entitlement.access.allows(ProFeature.receiptPhotos))
                KentaChip(s.proBadge),
            ],
          ),
        ),
      );
    }

    return InsetCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Pressable(
            onTap: onView,
            semanticLabel: s.receiptViewLabel,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox.square(
                dimension: 56,
                child: ReceiptImage(
                  bytes: newPhoto,
                  path: savedPath,
                  fit: BoxFit.cover,
                  cacheWidth: 200,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.receiptAttached, style: theme.text.rowTitle),
                Wrap(
                  children: [
                    TextLinkButton(
                      label: s.receiptView,
                      semanticLabel: s.receiptViewLabel,
                      onPressed: onView,
                    ),
                    TextLinkButton(
                      label: s.receiptRemove,
                      semanticLabel: s.receiptRemoveLabel,
                      color: theme.palette.negative,
                      onPressed: onRemove,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A receipt photo: from memory if it was just picked, otherwise read from
/// the phone's storage by its relative path.
class ReceiptImage extends StatefulWidget {
  const ReceiptImage({
    this.bytes,
    this.path,
    this.fit = BoxFit.contain,
    this.cacheWidth,
    super.key,
  });

  final Uint8List? bytes;
  final String? path;
  final BoxFit fit;
  final int? cacheWidth;

  @override
  State<ReceiptImage> createState() => _ReceiptImageState();
}

class _ReceiptImageState extends State<ReceiptImage> {
  Future<List<int>?>? _stored;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final path = widget.path;
    if (widget.bytes == null && path != null) {
      _stored ??= context.storage.receipts.read(path);
    }
  }

  @override
  void didUpdateWidget(ReceiptImage old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path || old.bytes != widget.bytes) {
      _stored = null;
      didChangeDependencies();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final bytes = widget.bytes;
    if (bytes != null) return _image(bytes);
    return FutureBuilder<List<int>?>(
      future: _stored,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data != null) return _image(Uint8List.fromList(data));
        return ColoredBox(color: theme.palette.segmentTrack);
      },
    );
  }

  Widget _image(Uint8List bytes) => Image.memory(
    bytes,
    fit: widget.fit,
    cacheWidth: widget.cacheWidth,
    gaplessPlayback: true,
    errorBuilder: (context, error, stack) =>
        ColoredBox(color: context.kenta.palette.segmentTrack),
  );
}

/// Full-screen view of a receipt: pinch to zoom, close at the top.
class ReceiptViewer extends StatelessWidget {
  const ReceiptViewer({this.bytes, this.path, super.key});

  final Uint8List? bytes;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
    return ColoredBox(
      color: const Color(0xFF000000),
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            maxScale: 5,
            child: Center(
              child: ReceiptImage(bytes: bytes, path: path),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: GlassCircleButton(
                  icon: KentaIcon.close,
                  semanticLabel: s.close,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The "Tomar foto / Elegir de la galería" sheet.
Future<PhotoOrigin?> pickPhotoOrigin(BuildContext context) {
  final s = KentaStrings.of(context);
  return showKentaSheet<PhotoOrigin>(
    context,
    dismissLabel: s.close,
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(s.receiptSheetTitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: InsetList(
            dividerIndent: 16,
            children: [
              ListRow(
                title: s.receiptTake,
                onTap: () => Navigator.of(sheet).pop(PhotoOrigin.camera),
              ),
              ListRow(
                title: s.receiptChoose,
                onTap: () => Navigator.of(sheet).pop(PhotoOrigin.gallery),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
