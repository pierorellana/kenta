import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

/// What the "…" menu of a group can ask for.
enum GroupAction { share, people, archive, unarchive }

/// Opens the group's options sheet and returns the chosen action.
Future<GroupAction?> showGroupMenu(
  BuildContext context, {
  required bool archived,
}) {
  final s = KentaStrings.of(context);
  return showKentaSheet<GroupAction>(
    context,
    dismissLabel: s.close,
    builder: (_) => _GroupMenu(archived: archived),
  );
}

class _GroupMenu extends StatelessWidget {
  const _GroupMenu({required this.archived});

  final bool archived;

  @override
  Widget build(BuildContext context) {
    final s = KentaStrings.of(context);
    void pick(GroupAction action) => Navigator.of(context).pop(action);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(s.groupMenuTitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: InsetList(
            dividerIndent: 16,
            children: [
              ListRow(
                title: s.shareSummary,
                onTap: () => pick(GroupAction.share),
              ),
              ListRow(
                title: s.menuPeople,
                onTap: () => pick(GroupAction.people),
              ),
              if (archived)
                ListRow(
                  title: s.unarchiveGroup,
                  onTap: () => pick(GroupAction.unarchive),
                )
              else
                ListRow(
                  title: s.archiveGroup,
                  onTap: () => pick(GroupAction.archive),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
