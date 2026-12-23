import 'package:flutter/widgets.dart';

import '../theme/kenta_theme.dart';

/// Colour pairs of avatars.
enum AvatarTone {
  /// The user ("Tú"): dark moss with cream letter.
  me,
  sage,
  mint,
  blue,
}

/// Initial inside a circle (people) or a rounded square (groups).
/// Decorative: the row that holds it is the one that is read aloud.
class Avatar extends StatelessWidget {
  const Avatar({
    required this.initial,
    this.tone = AvatarTone.mint,
    this.size = 40,
    this.square = false,
    super.key,
  });

  final String initial;
  final AvatarTone tone;

  /// Diameter in logical pixels. 36, 40 and 48 use the prototype's letter
  /// sizes (14, 15, 20); other sizes scale at 0.4.
  final double size;

  /// Rounded square (r 14), used by groups.
  final bool square;

  double get _fontSize => switch (size.round()) {
    36 => 14,
    40 => 15,
    48 => 20,
    _ => (size * 0.4).roundToDouble(),
  };

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final palette = theme.palette;
    final (background, foreground) = switch (tone) {
      AvatarTone.me => (palette.brandMoss, palette.onBrand),
      AvatarTone.sage => (
        palette.avatarSage.background,
        palette.avatarSage.foreground,
      ),
      AvatarTone.mint => (palette.mint, palette.onMint),
      AvatarTone.blue => (
        palette.avatarBlue.background,
        palette.avatarBlue.foreground,
      ),
    };
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            shape: square ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: square ? BorderRadius.circular(14) : null,
          ),
          // The initial never grows with the text scale: the circle is fixed.
          child: Center(
            child: MediaQuery.withNoTextScaling(
              child: Text(
                initial.characters.take(1).toString().toUpperCase(),
                style: theme.text.avatar(_fontSize, foreground),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
