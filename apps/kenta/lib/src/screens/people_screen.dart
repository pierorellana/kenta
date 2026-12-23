import 'package:core_l10n/core_l10n.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../scope.dart';
import 'common.dart';

/// Opens the editor to add a person (`member == null`) or change one.
Future<void> editPerson(
  BuildContext context,
  String groupId, [
  MemberRow? member,
]) => Navigator.of(context).push<void>(
  KentaModalRoute<void>(
    builder: (_) => PersonEditor(groupId: groupId, member: member),
  ),
);

/// "Personas" tab of a group: who is in it and how to pay each one (the
/// payment details go into the summary that gets shared), plus what you do
/// to the group as a whole.
class PeopleTab extends StatelessWidget {
  const PeopleTab({
    required this.ledger,
    required this.onShare,
    required this.onArchive,
    required this.onReopen,
    super.key,
  });

  final GroupLedger ledger;
  final VoidCallback onShare;
  final VoidCallback onArchive;
  final VoidCallback onReopen;

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
    final archived = ledger.group.archivedAt != null;
    final groupId = ledger.group.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(s.people),
        InsetList(
          dividerIndent: 70,
          children: [
            for (final m in ledger.members)
              ListRow(
                leading: MemberAvatar(m),
                title: m.name,
                subtitle: m.paymentInfo.trim().isEmpty
                    ? s.noPaymentInfo
                    : m.paymentInfo.trim(),
                showChevron: true,
                onTap: () => editPerson(context, groupId, m),
                semanticLabel:
                    '${m.name}, '
                    '${m.paymentInfo.trim().isEmpty ? s.noPaymentInfo : m.paymentInfo.trim()}',
              ),
          ],
        ),
        const SizedBox(height: 12),
        SecondaryButton(
          label: s.addPerson,
          icon: KentaIcon.plus,
          onPressed: () => editPerson(context, groupId),
        ),
        const SizedBox(height: 28),
        SectionHeader(s.groupMenuTitle),
        InsetList(
          dividerIndent: 16,
          children: [
            ListRow(title: s.shareSummary, showChevron: true, onTap: onShare),
            if (archived)
              ListRow(
                title: s.unarchiveGroup,
                showChevron: true,
                onTap: onReopen,
              )
            else
              ListRow(
                title: s.archiveGroup,
                showChevron: true,
                onTap: onArchive,
              ),
          ],
        ),
      ],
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
