import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/gap.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/place.dart';

/// Shared rename / delete popup menu for admin place management screens.
class PlaceActionsMenu extends StatelessWidget {
  const PlaceActionsMenu({
    super.key,
    required this.place,
    required this.onRename,
    required this.onDelete,
    this.memberCount,
  });

  final Place place;
  final ValueChanged<String> onRename;
  final VoidCallback onDelete;
  final int? memberCount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PopupMenuButton<String>(
      onSelected: (action) => _handle(context, action),
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: 'rename',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: AppSizes.iconSmall),
              Gap.sm,
              Text('Rename place'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(
                Icons.delete_outline,
                size: AppSizes.iconSmall,
                color: c.danger,
              ),
              Gap.sm,
              Text(
                'Delete place',
                style: context.text.bodyMedium?.copyWith(color: c.danger),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handle(BuildContext context, String action) async {
    if (!ensureOnline(context)) return;
    if (action == 'rename') {
      final name = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        builder: (_) => _RenamePlaceSheet(initial: place.displayName),
      );
      if (name != null && name.trim().isNotEmpty && context.mounted) {
        onRename(name.trim());
      }
      return;
    }

    final count = memberCount;
    final subtitle = count != null
        ? 'Removes its schedule. $count ${count == 1 ? 'member stays' : 'members stay'} as users with no place.'
        : 'Removes its schedule. Members stay as users with no place.';
    final ok = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => AppSheet(
        title: 'Delete ${place.displayName}?',
        subtitle: subtitle,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Keep'),
                ),
              ),
              Gap.sm,
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: ctx.colors.danger,
                    foregroundColor: ctx.scheme.onError,
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Delete place'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      onDelete();
    }
  }
}

class _RenamePlaceSheet extends StatefulWidget {
  const _RenamePlaceSheet({required this.initial});
  final String initial;

  @override
  State<_RenamePlaceSheet> createState() => _RenamePlaceSheetState();
}

class _RenamePlaceSheetState extends State<_RenamePlaceSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: AppSheet(
      title: 'Rename place',
      children: [
        AppTextField(label: 'Place name', controller: _controller),
        Gap.md,
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
            Gap.sm,
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(context, _controller.text),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
