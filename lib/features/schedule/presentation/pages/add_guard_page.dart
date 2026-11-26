import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../blocs/add_guard_bloc.dart';
import '../blocs/add_guard_event.dart';
import '../blocs/add_guard_state.dart';

/// SHF-8: pick a guard from this place first, or from another place. Returns the user id.
class AddGuardPage extends StatelessWidget {
  const AddGuardPage({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<AddGuardBloc>()..add(AddGuardStarted(placeId)),
    child: const _AddGuardView(),
  );
}

class _AddGuardView extends StatelessWidget {
  const _AddGuardView();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AddGuardBloc, AddGuardState>(
        builder: (context, s) {
          if (s.loading) {
            return const AppPage(
              title: 'Add guard',
              children: [SkeletonList()],
            );
          }
          final rows = s.filteredRows;
          return AppPage(
            title: 'Add guard',
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('This place')),
                  ButtonSegment(value: true, label: Text('Other places')),
                ],
                selected: {s.showOthers},
                onSelectionChanged: (v) => context.read<AddGuardBloc>().add(
                  AddGuardSourceChanged(v.first),
                ),
              ),
              AppTextField(
                label: 'Search by name or number',
                onChanged: (v) =>
                    context.read<AddGuardBloc>().add(AddGuardQueryChanged(v)),
              ),
              if (rows.isEmpty)
                Text(
                  'Nobody found.',
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
              for (final row in rows)
                AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.user.displayName,
                              style: context.text.titleMedium,
                            ),
                            Text(
                              row.homePlace.isEmpty
                                  ? row.user.phone
                                  : '${row.homePlace} · ${row.user.phone}',
                              style: context.text.bodyMedium?.copyWith(
                                color: context.colors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.pop(row.user.id),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                ),
              Text(
                'The guard sees this shift in My shifts and gets the alarm.',
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.muted,
                ),
              ),
            ],
          );
        },
      );
}
