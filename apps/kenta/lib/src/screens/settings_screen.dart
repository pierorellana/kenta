import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:split_engine/split_engine.dart' show Currency;

import '../format.dart';
import '../scope.dart';
import '../version.dart';
import 'currency_sheet.dart';
import 'paywall_screen.dart';

/// 9 · Ajustes: language, appearance, default currency, backup and restore,
/// Kenta Pro and "about".
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsRepository _settings = context.storage.settings;
  final GlobalKey _themeKey = GlobalKey();
  late final Stream<String?> _language = _settings.watch(
    SettingsRepository.language,
  );
  late final Stream<String?> _theme = _settings.watch(
    SettingsRepository.themeMode,
  );
  late final Stream<String?> _currency = _settings.watch(
    SettingsRepository.defaultCurrency,
  );
  late final Stream<String?> _lastBackup = _settings.watch(
    SettingsRepository.lastBackupAt,
  );
  bool _busy = false;

  static const _languages = [null, 'es', 'en'];
  static const _themes = ['system', 'light', 'dark'];

  void _toast(String message) {
    if (mounted) KentaToast.show(context, message: message);
  }

  Rect? _origin() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _pickCurrency(Currency current) async {
    final picked = await pickCurrency(context, current);
    if (picked == null) return;
    await _settings.set(SettingsRepository.defaultCurrency, picked.code);
  }

  Future<void> _export() async {
    if (_busy) return;
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final sharer = context.services.sharer;
    final origin = _origin();
    setState(() => _busy = true);
    try {
      final bytes = await storage.backup.exportBytes();
      await sharer.shareFile(
        bytes,
        name: storage.backup.suggestedFileName(),
        mimeType: 'application/octet-stream',
        origin: origin,
      );
    } on Object {
      _toast(s.backupExportFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final picker = context.services.backups;
    final sure = await showKentaConfirm(
      context,
      title: s.backupRestoreTitle,
      message: s.backupRestoreMessage,
      confirmLabel: s.backupRestoreConfirm,
      cancelLabel: s.cancel,
    );
    if (!sure || !mounted) return;
    setState(() => _busy = true);
    try {
      final bytes = await picker.pickBackup();
      if (bytes == null) return;
      final report = await storage.backup.restoreBytes(bytes);
      final groups = report.groups.inserted + report.groups.updated;
      final expenses = report.expenses.inserted + report.expenses.updated;
      _toast(
        report.changes == 0
            ? s.backupNothingNew
            : s.backupRestoredSummary(groups, expenses),
      );
    } on BackupFormatException {
      _toast(s.backupInvalid);
    } on Object {
      _toast(s.saveFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restorePurchase() async {
    final s = KentaStrings.of(context);
    final entitlement = context.entitlement;
    final outcome = await entitlement.restore();
    final message = outcomeMessage(s, outcome);
    if (message.isNotEmpty) _toast(message);
  }

  /// Changes the theme with a circle that grows from the option just tapped.
  Future<void> _changeTheme(int index, int current) async {
    if (index == current) return;
    final box = _themeKey.currentContext?.findRenderObject();
    final reveal = KentaThemeReveal.maybeOf(context);
    if (box is RenderBox && reveal != null) {
      final topLeft = box.localToGlobal(Offset.zero);
      await reveal.capture(
        Offset(
          topLeft.dx + box.size.width * (index + 0.5) / _themes.length,
          topLeft.dy + box.size.height / 2,
        ),
      );
    }
    await _settings.set(SettingsRepository.themeMode, _themes[index]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final entitlement = context.entitlement;
    return KentaScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KentaNavBar(
            leading: BackLink(
              label: s.groupsTitle,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LargeTitle(s.settingsTitle),
          ),
          const SizedBox(height: 8),
          SectionHeader(s.settingsLanguage),
          StreamBuilder<String?>(
            stream: _language,
            builder: (context, snapshot) {
              final index = _languages.indexOf(snapshot.data);
              return SegmentedControl(
                labels: [
                  s.languageSystem,
                  s.languageSpanish,
                  s.languageEnglish,
                ],
                selectedIndex: index < 0 ? 2 : index,
                onChanged: (i) {
                  final code = _languages[i];
                  if (code == null) {
                    _settings.remove(SettingsRepository.language);
                  } else {
                    _settings.set(SettingsRepository.language, code);
                  }
                },
              );
            },
          ),
          const SizedBox(height: 22),
          SectionHeader(s.settingsTheme),
          StreamBuilder<String?>(
            stream: _theme,
            builder: (context, snapshot) {
              final index = _themes.indexOf(snapshot.data ?? 'dark');
              final current = index < 0 ? 0 : index;
              return SegmentedControl(
                key: _themeKey,
                labels: [s.themeSystem, s.themeLight, s.themeDark],
                selectedIndex: current,
                onChanged: (i) => _changeTheme(i, current),
              );
            },
          ),
          const SizedBox(height: 22),
          StreamBuilder<String?>(
            stream: _currency,
            builder: (context, snapshot) {
              final currency = currencyOf(snapshot.data ?? 'USD');
              return SelectCard(
                label: s.settingsDefaultCurrency,
                value: '${currency.code} · ${s.currencyName(currency.code)}',
                onTap: () => _pickCurrency(currency),
              );
            },
          ),
          const SizedBox(height: 28),
          SectionHeader(s.settingsDataHeader),
          InsetList(
            dividerIndent: 16,
            children: [
              ListRow(
                title: s.backupExport,
                showChevron: true,
                dimmed: _busy,
                onTap: _busy ? null : _export,
              ),
              ListRow(
                title: s.backupRestore,
                showChevron: true,
                dimmed: _busy,
                onTap: _busy ? null : _restore,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
            child: StreamBuilder<String?>(
              stream: _lastBackup,
              builder: (context, snapshot) {
                final when = DateTime.tryParse(snapshot.data ?? '');
                return Text(
                  when == null
                      ? s.backupNever
                      : s.backupLast(relativeDays(s, when)),
                  style: theme.text.caption.copyWith(fontSize: 14),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
            child: Text(
              s.settingsDataNote,
              style: theme.text.caption.copyWith(fontSize: 14),
            ),
          ),
          const SizedBox(height: 28),
          SectionHeader(s.settingsProHeader),
          ListenableBuilder(
            listenable: entitlement,
            builder: (context, _) => InsetList(
              dividerIndent: 16,
              children: [
                if (entitlement.isPro)
                  ListRow(
                    title: s.proTitle,
                    subtitle: s.settingsProActive,
                    trailing: KentaIconView(
                      KentaIcon.check,
                      color: theme.palette.positive,
                      size: 20,
                    ),
                  )
                else ...[
                  ListRow(
                    title: s.unlockNoPrice,
                    subtitle: '${s.oneTimePayment} · ${s.noSubscription}',
                    showChevron: true,
                    onTap: () => ensurePro(context, null),
                  ),
                  ListRow(
                    title: s.restorePurchase,
                    showChevron: true,
                    onTap: entitlement.busy ? null : _restorePurchase,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 28),
          SectionHeader(s.settingsAboutHeader),
          InsetList(
            dividerIndent: 16,
            children: [
              ListRow(title: 'Kenta', subtitle: s.aboutVersion(kAppVersion)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 16),
            child: Text(
              s.aboutPrivacy,
              style: theme.text.caption.copyWith(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
