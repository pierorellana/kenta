import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:split_engine/split_engine.dart';

import '../scope.dart';
import 'currency_sheet.dart';

/// 6 · Nuevo grupo (modal). Pops with the id of the group it created, or null
/// if the user cancelled.
class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _PersonField {
  final controller = TextEditingController();
  final focus = FocusNode();

  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _name = TextEditingController();
  final _people = <_PersonField>[];
  Currency _currency = usd;
  bool _currencyTouched = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() => _error = null));
    _loadDefaultCurrency();
  }

  Future<void> _loadDefaultCurrency() async {
    final code = await context.storage.settings.get(
      SettingsRepository.defaultCurrency,
    );
    final found = code == null ? null : currencyByCode(code);
    if (found != null && mounted && !_currencyTouched) {
      setState(() => _currency = found);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    for (final p in _people) {
      p.dispose();
    }
    super.dispose();
  }

  void _addPerson() {
    final field = _PersonField();
    setState(() {
      _people.add(field);
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) field.focus.requestFocus();
    });
  }

  void _removePerson(_PersonField field) {
    setState(() {
      _people.remove(field);
      _error = null;
    });
    field.dispose();
  }

  Future<void> _pickCurrency() async {
    final chosen = await pickCurrency(context, _currency);
    if (chosen != null && mounted) {
      setState(() {
        _currency = chosen;
        _currencyTouched = true;
      });
    }
  }

  Future<void> _create() async {
    final s = KentaStrings.of(context);
    final storage = context.storage;
    final navigator = Navigator.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = s.groupNameRequired);
      return;
    }
    final others = [
      for (final p in _people)
        if (p.controller.text.trim().isNotEmpty) p.controller.text.trim(),
    ];
    final lower = [s.you, ...others].map((n) => n.toLowerCase()).toList();
    if (lower.toSet().length != lower.length) {
      setState(() => _error = s.duplicateName);
      return;
    }
    setState(() => _saving = true);
    try {
      final id = await storage.groups.createGroup(
        name: name,
        icon: 'initial',
        baseCurrency: _currency,
        myName: s.you,
        otherNames: others,
      );
      // The next group starts with the same currency.
      await storage.settings.set(
        SettingsRepository.defaultCurrency,
        _currency.code,
      );
      if (mounted) navigator.pop(id);
    } on Object {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = s.createGroupFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    return KentaScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KentaNavBar(
            leading: NavAction(
              label: s.cancel,
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: s.newGroup,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LargeTitle(s.whoDoYouShareWith),
          ),
          const SizedBox(height: 16),
          SectionHeader(s.groupName),
          InputCard(
            child: KentaTextField(
              controller: _name,
              semanticLabel: s.groupNameFieldLabel,
              hint: s.groupNameHint,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLength: 80,
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(s.people),
          InsetList(
            children: [
              ListRow(
                leading: const Avatar(initial: 'T', tone: AvatarTone.me),
                title: s.you,
              ),
              for (var i = 0; i < _people.length; i++) _personRow(i, theme, s),
              ListRow(
                leading: _PlusBadge(color: theme.palette.accentText),
                title: s.addPerson,
                onTap: _addPerson,
                semanticLabel: s.addPerson,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
            child: Text(
              s.peopleHelp,
              style: theme.text.caption.copyWith(fontSize: 14),
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(s.currency),
          InsetList(
            dividerIndent: 18,
            children: [
              ListRow(
                title: s.currencyName(_currency.code),
                trailing: Text(_currency.code, style: theme.text.caption),
                showChevron: true,
                onTap: _pickCurrency,
                semanticLabel:
                    '${s.currency}: ${s.currencyName(_currency.code)}',
              ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 14, 8, 0),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: theme.text.caption.copyWith(
                    fontSize: 14,
                    color: theme.palette.negative,
                  ),
                ),
              ),
            ),
        ],
      ),
      bottom: PrimaryButton(
        label: s.createGroup,
        onPressed: _saving || _name.text.trim().isEmpty ? null : _create,
      ),
    );
  }

  Widget _personRow(int index, KentaThemeData theme, KentaStrings s) {
    final field = _people[index];
    return FieldRowShell(
      key: ObjectKey(field),
      leading: ListenableBuilder(
        listenable: field.controller,
        builder: (context, _) {
          final text = field.controller.text.trim();
          return Avatar(
            initial: text.isEmpty ? '?' : text,
            tone: AvatarTone.values[1 + index % 3],
          );
        },
      ),
      trailing: Pressable(
        onTap: () => _removePerson(field),
        semanticLabel: s.removePerson(
          field.controller.text.trim().isEmpty
              ? s.personNameHint
              : field.controller.text.trim(),
        ),
        child: Center(
          widthFactor: 1,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: KentaIconView(
              KentaIcon.close,
              color: theme.palette.textSecondary,
              size: 14,
            ),
          ),
        ),
      ),
      child: KentaTextField(
        controller: field.controller,
        focusNode: field.focus,
        semanticLabel: s.personFieldLabel(index + 1),
        hint: s.personNameHint,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        maxLength: 40,
        onSubmitted: (_) => _addPerson(),
      ),
    );
  }
}

class _PlusBadge extends StatelessWidget {
  const _PlusBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.kenta.palette.chipPositiveBackground,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: KentaIconView(KentaIcon.plus, color: color, size: 16),
        ),
      ),
    );
  }
}
