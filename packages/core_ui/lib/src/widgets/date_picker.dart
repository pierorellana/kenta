import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../icons/kenta_icon.dart';
import '../motion/pressable.dart';
import '../routes/kenta_routes.dart';
import '../theme/kenta_theme.dart';
import 'buttons.dart';

/// Opens a month calendar in a sheet and returns the chosen day (at midnight
/// local time), or `null` if dismissed.
Future<DateTime?> showKentaDatePicker(
  BuildContext context, {
  required DateTime initial,
  required DateTime firstDate,
  required DateTime lastDate,
  required String title,
  required String confirmLabel,
  required String dismissLabel,
  required String previousMonthLabel,
  required String nextMonthLabel,
  required Locale locale,
}) => showKentaSheet<DateTime>(
  context,
  dismissLabel: dismissLabel,
  builder: (context) => _CalendarSheet(
    initial: initial,
    firstDate: firstDate,
    lastDate: lastDate,
    title: title,
    confirmLabel: confirmLabel,
    previousMonthLabel: previousMonthLabel,
    nextMonthLabel: nextMonthLabel,
    locale: locale,
  ),
);

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

class _CalendarSheet extends StatefulWidget {
  const _CalendarSheet({
    required this.initial,
    required this.firstDate,
    required this.lastDate,
    required this.title,
    required this.confirmLabel,
    required this.previousMonthLabel,
    required this.nextMonthLabel,
    required this.locale,
  });

  final DateTime initial;
  final DateTime firstDate;
  final DateTime lastDate;
  final String title;
  final String confirmLabel;
  final String previousMonthLabel;
  final String nextMonthLabel;
  final Locale locale;

  @override
  State<_CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<_CalendarSheet> {
  late DateTime _selected = _day(widget.initial);
  late DateTime _month = DateTime(widget.initial.year, widget.initial.month);

  bool _inRange(DateTime day) =>
      !day.isBefore(_day(widget.firstDate)) &&
      !day.isAfter(_day(widget.lastDate));

  bool get _canGoBack => DateTime(
    _month.year,
    _month.month,
  ).isAfter(DateTime(widget.firstDate.year, widget.firstDate.month));

  bool get _canGoForward => DateTime(
    _month.year,
    _month.month,
  ).isBefore(DateTime(widget.lastDate.year, widget.lastDate.month));

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final palette = theme.palette;
    final tag = widget.locale.toLanguageTag();
    final monthName = toBeginningOfSentenceCase(
      DateFormat.yMMMM(tag).format(_month),
      tag,
    );
    // Monday first in Spanish, Sunday first in English.
    final mondayFirst = widget.locale.languageCode != 'en';
    final symbols = DateFormat.E(tag);
    final firstWeekday = mondayFirst ? DateTime.monday : DateTime.sunday;
    final weekdayLabels = [
      for (var i = 0; i < 7; i++)
        symbols
            .format(DateTime(2024, 1, 1 + ((firstWeekday - 1 + i) % 7)))
            .characters
            .first
            .toUpperCase(),
    ];
    final first = DateTime(_month.year, _month.month);
    final leading = (first.weekday - firstWeekday + 7) % 7;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = leading + daysInMonth;
    final rows = (cells / 7).ceil();

    Widget arrow(KentaIcon icon, String label, bool enabled, int delta) =>
        Pressable(
          onTap: enabled ? () => _shift(delta) : null,
          semanticLabel: label,
          child: Center(
            widthFactor: 1,
            child: Opacity(
              opacity: enabled ? 1 : 0.3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Transform.flip(
                  flipX: delta > 0,
                  child: KentaIconView(
                    KentaIcon.back,
                    color: palette.accentText,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetTitle(widget.title),
          Row(
            children: [
              arrow(KentaIcon.back, widget.previousMonthLabel, _canGoBack, -1),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    monthName,
                    textAlign: TextAlign.center,
                    style: theme.text.rowTitle,
                  ),
                ),
              ),
              arrow(KentaIcon.back, widget.nextMonthLabel, _canGoForward, 1),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final label in weekdayLabels)
                Expanded(
                  child: ExcludeSemantics(
                    child: Center(child: Text(label, style: theme.text.small)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var r = 0; r < rows; r++)
            Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: _cell(r * 7 + c - leading + 1, daysInMonth, tag),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: widget.confirmLabel,
            onPressed: () => Navigator.of(context).pop(_selected),
          ),
        ],
      ),
    );
  }

  Widget _cell(int dayNumber, int daysInMonth, String tag) {
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 44);
    }
    final theme = context.kenta;
    final palette = theme.palette;
    final day = DateTime(_month.year, _month.month, dayNumber);
    final enabled = _inRange(day);
    final selected = day == _selected;
    return Pressable(
      onTap: enabled ? () => setState(() => _selected = day) : null,
      semanticLabel: DateFormat.yMMMMd(tag).format(day),
      selected: selected,
      child: Center(
        child: SizedBox.square(
          dimension: 38,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? palette.brandMoss : const Color(0x00000000),
            ),
            child: Center(
              child: Text(
                '$dayNumber',
                style: theme.text.body.copyWith(
                  color: selected
                      ? const Color(0xFFFFFFFF)
                      : enabled
                      ? palette.text
                      : palette.textSecondary.withAlpha(110),
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
