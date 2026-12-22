import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/kenta_theme.dart';

/// A single-line text field built on [EditableText] (the app has no Material
/// or Cupertino). It draws no box: put it inside an [InputCard], a list row,
/// or anywhere that gives it a background.
///
/// Shows [hint] while empty, keeps a 44 px tall touch area, and announces
/// itself as a text field with [semanticLabel].
class KentaTextField extends StatefulWidget {
  const KentaTextField({
    required this.controller,
    required this.semanticLabel,
    this.hint = '',
    this.focusNode,
    this.style,
    this.hintStyle,
    this.textAlign = TextAlign.start,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.maxLength,
    this.autofocus = false,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;

  /// What the field is for ("Monto", "Concepto"). Required: it has no visible
  /// label of its own that a screen reader could use.
  final String semanticLabel;
  final String hint;
  final FocusNode? focusNode;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final TextAlign textAlign;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<KentaTextField> createState() => _KentaTextFieldState();
}

class _KentaTextFieldState extends State<KentaTextField> {
  FocusNode? _ownFocus;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void dispose() {
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final style = widget.style ?? theme.text.body;
    final hintStyle =
        widget.hintStyle ?? style.copyWith(color: theme.palette.placeholder);
    final formatters = <TextInputFormatter>[
      ...?widget.inputFormatters,
      if (widget.maxLength != null)
        LengthLimitingTextInputFormatter(widget.maxLength),
    ];
    return Semantics(
      label: widget.semanticLabel,
      textField: true,
      enabled: widget.enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? _focus.requestFocus : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: widget.controller,
                builder: (context, value, _) => value.text.isEmpty
                    ? SizedBox(
                        width: double.infinity,
                        child: ExcludeSemantics(
                          child: Text(
                            widget.hint,
                            style: hintStyle,
                            textAlign: widget.textAlign,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              EditableText(
                controller: widget.controller,
                focusNode: _focus,
                style: style,
                cursorColor: theme.palette.brandMoss,
                backgroundCursorColor: theme.palette.divider,
                selectionColor: theme.palette.brandMoss.withAlpha(70),
                textAlign: widget.textAlign,
                keyboardType: widget.keyboardType,
                textInputAction: widget.textInputAction,
                textCapitalization: widget.textCapitalization,
                inputFormatters: formatters,
                autofocus: widget.autofocus,
                readOnly: !widget.enabled,
                maxLines: 1,
                keyboardAppearance: theme.isDark
                    ? Brightness.dark
                    : Brightness.light,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                // A tap anywhere else puts the keyboard away. Number pads have
                // no "done" key, so without this they would never go.
                onTapOutside: (_) {
                  if (_focus.hasFocus) _focus.unfocus();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keeps only digits and at most one decimal separator (`.` or `,`) with at
/// most [decimals] digits after it: the filter for amount fields.
class DecimalTextInputFormatter extends TextInputFormatter {
  DecimalTextInputFormatter({required this.decimals, this.maxWholeDigits = 12});

  final int decimals;
  final int maxWholeDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    var separators = 0;
    var whole = 0;
    var fraction = 0;
    for (final unit in text.codeUnits) {
      final isDigit = unit >= 0x30 && unit <= 0x39;
      final isSeparator = unit == 0x2E || unit == 0x2C;
      if (!isDigit && !isSeparator) return oldValue;
      if (isSeparator) {
        separators++;
        if (decimals == 0 || separators > 1) return oldValue;
      } else if (separators == 0) {
        whole++;
      } else {
        fraction++;
      }
    }
    if (whole > maxWholeDigits || fraction > decimals) return oldValue;
    return newValue;
  }
}
