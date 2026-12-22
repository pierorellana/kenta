import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../scope.dart';
import 'common.dart';

/// Personas y datos de pago: who is in the group and how to pay each one.
/// The payment details go into the summary that gets shared.
class PeopleScreen extends StatefulWidget {
  const PeopleScreen({required this.groupId, super.key});

  final String groupId;

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  late final Stream<GroupLedger?> _ledger = context.storage.ledger.watch(
    widget.groupId,
  );

  Future<void> _edit([MemberRow? member]) => Navigator.of(context).push<void>(
    KentaModalRoute<void>(
      builder: (_) => PersonEditor(groupId: widget.groupId, member: member),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
    final theme = context.kenta;
    return StreamBuilder<GroupLedger?>(
      stream: _ledger,
      builder: (context, snapshot) {
        final members = snapshot.data?.members ?? const <MemberRow>[];
        return KentaScaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(
                title: s.people,
                backLabel: snapshot.data?.group.name ?? s.back,
                subtitle: s.peopleScreenHint,
              ),
              InsetList(
                dividerIndent: 70,
                children: [
                  for (final m in members)
                    ListRow(
                      leading: MemberAvatar(m),
                      title: m.name,
                      subtitle: m.paymentInfo.trim().isEmpty
                          ? s.noPaymentInfo
                          : m.paymentInfo.trim(),
                      showChevron: true,
                      onTap: () => _edit(m),
                      semanticLabel:
                          '${m.name}, '
                          '${m.paymentInfo.trim().isEmpty ? s.noPaymentInfo : m.paymentInfo.trim()}',
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextLinkButton(
                  label: s.addPerson,
                  color: theme.palette.accentText,
                  onPressed: _edit,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Adds a person to the group, or edits a person's name and payment details.
class PersonEditor extends StatefulWidget {
  const PersonEditor({required this.groupId, this.member, super.key});

  final String groupId;

  /// The person to edit; null adds a new one.
  final MemberRow? member;

  @override
  State<PersonEditor> createState() => _PersonEditorState();
}

class _PersonEditorState extends State<PersonEditor> {
  late final TextEditingController _name = TextEditingController(
    text: widget.member?.name ?? '',
  );
  late final TextEditingController _info = TextEditingController(
    text: widget.member?.paymentInfo ?? '',
  );
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _info.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = KentaStrings.of(context);
    final groups = context.storage.groups;
    final navigator = Navigator.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = s.nameRequired);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final member = widget.member;
      final String id;
      if (member == null) {
        id = await groups.addMember(widget.groupId, name);
      } else {
        id = member.id;
        if (name != member.name) await groups.renameMember(id, name);
      }
      await groups.setPaymentInfo(id, _info.text);
      if (mounted) navigator.pop();
    } on ArgumentError {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = s.nameTaken;
        });
      }
    } on Object {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = s.saveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.kenta;
    final s = KentaStrings.of(context);
    final member = widget.member;
    return DiscardGuard(
      dirty:
          member == null &&
          !_saving &&
          (_name.text.trim().isNotEmpty || _info.text.trim().isNotEmpty),
      child: KentaScaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KentaNavBar(
              leading: NavAction(
                label: s.cancel,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              title: member == null ? s.newPersonTitle : s.editPersonTitle,
            ),
            const SizedBox(height: 16),
            SectionHeader(s.groupName),
            InputCard(
              child: KentaTextField(
                controller: _name,
                semanticLabel: s.personNameHint,
                hint: s.personNameHint,
                autofocus: member == null,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                maxLength: 60,
                onChanged: (_) => setState(() => _error = null),
              ),
            ),
            const SizedBox(height: 22),
            SectionHeader(s.paymentInfoLabel),
            InputCard(
              child: KentaTextField(
                controller: _info,
                semanticLabel: s.paymentInfoFieldLabel(member?.name ?? ''),
                hint: s.paymentInfoHint,
                textInputAction: TextInputAction.done,
                maxLength: 120,
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: theme.text.caption.copyWith(
                    fontSize: 15,
                    color: theme.palette.negative,
                  ),
                ),
              ),
            ],
          ],
        ),
        bottom: PrimaryButton(label: s.save, onPressed: _saving ? null : _save),
      ),
    );
  }
}
