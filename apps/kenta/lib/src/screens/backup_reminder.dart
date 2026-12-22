import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import '../scope.dart';
import 'settings_screen.dart';

/// How long without a backup before Home asks for one.
const Duration kBackupReminderAfter = Duration(days: 30);

/// How long "Más tarde" keeps the reminder quiet.
const Duration kBackupReminderSnooze = Duration(days: 14);

/// Whether Home should remind the user to back up. Pure, so it is easy to
/// test. [oldestGroupCreatedAt] is null when there are no groups (nothing to
/// lose, nothing to remind).
bool backupReminderDue({
  required DateTime now,
  required DateTime? oldestGroupCreatedAt,
  required DateTime? lastBackup,
  required DateTime? snoozedUntil,
}) {
  if (oldestGroupCreatedAt == null) return false;
  if (snoozedUntil != null && now.isBefore(snoozedUntil)) return false;
  final since = lastBackup ?? oldestGroupCreatedAt;
  return now.difference(since) >= kBackupReminderAfter;
}

/// The Home banner that suggests exporting a backup. It shows nothing when
/// it is not due, and does not animate in (it is not part of the screen's
/// entrance).
class BackupReminder extends StatefulWidget {
  const BackupReminder({required this.oldestGroupCreatedAt, super.key});

  final DateTime? oldestGroupCreatedAt;

  @override
  State<BackupReminder> createState() => _BackupReminderState();
}

class _BackupReminderState extends State<BackupReminder> {
  late final SettingsRepository _settings = context.storage.settings;
  late final Stream<String?> _last = _settings.watch(
    SettingsRepository.lastBackupAt,
  );
  late final Stream<String?> _snoozed = _settings.watch(
    SettingsRepository.backupReminderSnoozedUntil,
  );

  Future<void> _later() => _settings.set(
    SettingsRepository.backupReminderSnoozedUntil,
    DateTime.now().toUtc().add(kBackupReminderSnooze).toIso8601String(),
  );

  void _backup() => Navigator.of(context)
      .push<void>(KentaPageRoute<void>(builder: (_) => const SettingsScreen()));

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: _last,
      builder: (context, last) => StreamBuilder<String?>(
        stream: _snoozed,
        builder: (context, snoozed) {
          // Wait for both reads so the banner does not flash in and out.
          if (last.connectionState == ConnectionState.waiting ||
              snoozed.connectionState == ConnectionState.waiting) {
            return const SizedBox.shrink();
          }
          final due = backupReminderDue(
            now: DateTime.now().toUtc(),
            oldestGroupCreatedAt: widget.oldestGroupCreatedAt?.toUtc(),
            lastBackup: DateTime.tryParse(last.data ?? ''),
            snoozedUntil: DateTime.tryParse(snoozed.data ?? ''),
          );
          if (!due) return const SizedBox.shrink();
          return _ReminderCard(onBackup: _backup, onLater: _later);
        },
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.onBackup, required this.onLater});

  final VoidCallback onBackup;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: InsetCard(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.backupReminderTitle, style: theme.text.rowTitle),
            const SizedBox(height: 4),
            Text(s.backupReminderBody, style: theme.text.caption),
            const SizedBox(height: 4),
            Wrap(
              children: [
                TextLinkButton(
                  label: s.backupReminderAction,
                  onPressed: onBackup,
                ),
                TextLinkButton(
                  label: s.backupReminderLater,
                  color: theme.palette.textSecondary,
                  onPressed: onLater,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
