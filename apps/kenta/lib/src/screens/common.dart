import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import '../format.dart';

/// Avatar of a group member.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar(this.member, {this.size = 40, super.key});

  final MemberRow member;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Avatar(initial: member.name, tone: toneFor(member), size: size);
}

/// Avatar of a group: a rounded square with its first letter.
class GroupAvatar extends StatelessWidget {
  const GroupAvatar(this.group, {super.key});

  final GroupRow group;

  @override
  Widget build(BuildContext context) => Avatar(
    initial: group.name,
    tone: group.name.hashCode.isEven ? AvatarTone.me : AvatarTone.mint,
    size: 48,
    square: true,
  );
}

/// Centered message for lists with nothing in them.
class EmptyState extends StatelessWidget {
  const EmptyState({required this.title, required this.hint, super.key});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
      child: Column(
        children: [
          Text(title, style: theme.text.navTitle, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            hint,
            style: theme.text.caption.copyWith(fontSize: 15),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// The header most screens start with: a back link and a large title.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    required this.title,
    this.backLabel,
    this.onBack,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final String? backLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KentaNavBar(
          leading: backLabel == null
              ? null
              : BackLink(
                  label: backLabel!,
                  onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                ),
        ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: LargeTitle(title),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: theme.text.subtitle.copyWith(fontSize: 17)),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

/// Small boxed numeric field for rows ("what Ana paid", "% for Luis").
class BoxField extends StatelessWidget {
  const BoxField({
    required this.controller,
    required this.semanticLabel,
    required this.decimals,
    required this.onChanged,
    this.suffix,
    this.hint = '',
    this.width = 112,
    super.key,
  });

  final TextEditingController controller;
  final String semanticLabel;
  final int decimals;
  final ValueChanged<String> onChanged;
  final String? suffix;
  final String hint;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.palette.segmentTrack,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: KentaTextField(
                  controller: controller,
                  semanticLabel: semanticLabel,
                  hint: hint,
                  textAlign: TextAlign.end,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: decimals > 0,
                  ),
                  inputFormatters: [
                    DecimalTextInputFormatter(decimals: decimals),
                  ],
                  style: theme.text.rowTitle.copyWith(fontSize: 17),
                  onChanged: onChanged,
                ),
              ),
              if (suffix != null) ...[
                const SizedBox(width: 4),
                Text(suffix!, style: theme.text.caption.copyWith(fontSize: 15)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Selectable pill (categories).
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final palette = theme.palette;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      child: Center(
        widthFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? palette.brandMoss : palette.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? palette.brandMoss : palette.cardBorder,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: theme.text.chip.copyWith(
                fontSize: 14,
                color: selected ? palette.cream : palette.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
