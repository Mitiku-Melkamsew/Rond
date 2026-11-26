import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../blocs/admin_places_bloc.dart';
import '../blocs/admin_places_event.dart';
import '../blocs/admin_places_state.dart';
import '../widgets/place_actions_menu.dart';

/// PLC-1, PLC-3: general admin creates, renames and deletes places and sees their coordinators.
class AdminPlacesPage extends StatelessWidget {
  const AdminPlacesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<AdminPlacesBloc>()..add(const AdminPlacesStarted()),
    child: const _AdminPlacesView(),
  );
}

class _AdminPlacesView extends StatelessWidget {
  const _AdminPlacesView();

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<AdminPlacesBloc, AdminPlacesState>(
    listener: (context, s) {
      if (s.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.error!),
            backgroundColor: context.colors.danger,
          ),
        );
        context.read<AdminPlacesBloc>().add(const AdminPlacesFeedbackCleared());
      }
    },
    builder: (context, s) {
      if (s.loading) {
        return const AppPage(title: 'Places', children: [SkeletonList()]);
      }
      return AppPage(
        title: 'Places',
        bottom: FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Add place'),
          onPressed: () =>
              ensureOnline(context) ? context.push('/manage/places/add') : null,
        ),
        children: [
          const OfflineBanner(),
          if (s.items.isEmpty)
            const SizedBox(
              height: 280,
              child: EmptyState(
                icon: Icons.home_outlined,
                title: 'No places yet',
                message: 'Add the first place.',
              ),
            ),
          for (final i in s.items)
            AppCard(
              onTap: () => context.push('/manage/place/${i.place.id}'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          i.place.displayName,
                          style: context.text.titleMedium,
                        ),
                        Text(
                          i.coordinators.isEmpty
                              ? 'No coordinator yet'
                              : 'Coordinator: ${i.coordinators.map((u) => u.displayName).join(', ')}',
                          style: context.text.bodyMedium?.copyWith(
                            color: i.coordinators.isEmpty
                                ? context.colors.warning
                                : context.colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusChip('${i.slotCount} slots', tone: Tone.neutral),
                  PlaceActionsMenu(
                    place: i.place,
                    onRename: (name) => context.read<AdminPlacesBloc>().add(
                      AdminPlaceRenamed(id: i.place.id, name: name),
                    ),
                    onDelete: () => context.read<AdminPlacesBloc>().add(
                      AdminPlaceDeleted(i.place.id),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
