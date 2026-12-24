import 'package:mylexicon/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/database_service.dart';

class TagsSettingsPage extends ConsumerWidget {
  const TagsSettingsPage({super.key});

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  void _showRenameTagDialog(
    BuildContext context,
    WidgetRef ref,
    String oldTag,
  ) {
    final controller = TextEditingController(text: oldTag);
    showDialog(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        return AlertDialog(
          title: Text(l10n.renameTagTitle(oldTag)),
          content: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.none,
            decoration: InputDecoration(labelText: l10n.newTagName),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              onPressed: () async {
                final newTag = controller.text.trim().toLowerCase();
                if (newTag.isEmpty) return;

                final db = ref.read(databaseServiceProvider);
                try {
                  await db.renameTag(oldTag, newTag);
                  ref.invalidate(entriesProvider);
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.tagRenamedSuccess(oldTag, newTag)),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.tagRenameError(e.toString())),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                  }
                }
              },
              child: Text(l10n.renameTag),
            ),
          ],
        );
      },
    );
  }

  void _confirmDeleteTag(BuildContext context, WidgetRef ref, String tag) {
    showDialog(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context)!;
        return AlertDialog(
          title: Text(l10n.deleteTagTitle(tag)),
          content: Text(
            l10n.deleteTagContent(tag),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                final db = ref.read(databaseServiceProvider);
                try {
                  await db.deleteTag(tag);
                  ref.invalidate(entriesProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.tagDeletedSuccess(tag)),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.tagRenameError(e.toString())),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                  }
                }
              },
              child: Text(
                l10n.delete,
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final db = ref.watch(databaseServiceProvider);

    // Watch entriesProvider so the tag list updates reactively.
    ref.watch(entriesProvider);
    final allTags = db.getAllTags();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tags)),
      body: ListView(
        padding: EdgeInsets.symmetric(vertical: 8.0),
        children: [
          _buildSectionHeader(context, l10n.manageTags(allTags.length)),
          if (allTags.isEmpty)
            Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                l10n.noTagsFoundDatabase,
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  color: Colors.grey,
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: allTags.length,
              itemBuilder: (context, index) {
                final tag = allTags[index];
                return ListTile(
                  title: Text('#$tag'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.edit_outlined, size: 18),
                        onPressed: () =>
                            _showRenameTagDialog(context, ref, tag),
                        tooltip: l10n.renameTagTooltip,
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                          size: 18,
                        ),
                        onPressed: () => _confirmDeleteTag(context, ref, tag),
                        tooltip: l10n.deleteTagTooltip,
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
