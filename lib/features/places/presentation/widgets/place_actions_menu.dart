import 'package:flutter/material.dart';

import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/prompt_dialog.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/place.dart';

/// Shared rename / delete popup menu for admin place management screens.
class PlaceActionsMenu extends StatelessWidget {
  const PlaceActionsMenu({
    super.key,
    required this.place,
    required this.onRename,
    required this.onDelete,
  });

  final Place place;
  final ValueChanged<String> onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    onSelected: (action) => _handle(context, action),
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'rename', child: Text('Rename')),
      PopupMenuItem(value: 'delete', child: Text('Delete')),
    ],
  );

  Future<void> _handle(BuildContext context, String action) async {
    if (!ensureOnline(context)) return;
    if (action == 'rename') {
      final name = await promptDialog(
        context,
        title: 'Rename place',
        label: 'Place name',
        initial: place.displayName,
      );
      if (name != null && name.trim().isNotEmpty && context.mounted) {
        onRename(name.trim());
      }
      return;
    }
    final ok = await confirmDialog(
      context,
      title: 'Delete ${place.displayName}?',
      message:
          'This also deletes its slots, members, shifts and announcements. Users stay in the system.',
      confirmLabel: 'Delete place',
      danger: true,
    );
    if (ok && context.mounted) {
      onDelete();
    }
  }
}
