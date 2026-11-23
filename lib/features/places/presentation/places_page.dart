import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/injection.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/community_time.dart';
import '../../../core/widgets/empty_state.dart';
import '../../sync/presentation/sync_chip.dart';
import '../../sync/presentation/sync_status_cubit.dart';
import '../domain/place_duty.dart';
import 'format.dart';
import 'guard_tile.dart';
import 'places_cubit.dart';

/// DUT-1: home screen. Every place with who is on duty now and a Call button (2 taps to call).
class PlacesPage extends StatelessWidget {
  const PlacesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PlacesCubit>(),
    child: const _PlacesView(),
  );
}

class _PlacesView extends StatelessWidget {
  const _PlacesView();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppStrings.places,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                ),
                SyncChip(),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: BlocBuilder<PlacesCubit, PlacesState>(
                builder: (context, state) {
                  return switch (state) {
                    PlacesLoading() => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    PlacesError(:final message) => Center(child: Text(message)),
                    PlacesLoaded(:final places) when places.isEmpty =>
                      const EmptyState(
                        icon: Icons.home_outlined,
                        title: AppStrings.noPlacesYet,
                        message: AppStrings.noPlacesHint,
                      ),
                    PlacesLoaded(:final places) => RefreshIndicator(
                      onRefresh: () =>
                          context.read<SyncStatusCubit>().refresh(),
                      child: ListView.separated(
                        itemCount: places.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _PlaceCard(places[i]),
                      ),
                    ),
                  };
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard(this.duty);
  final PlaceDuty duty;

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    final covered = duty.onDuty.isNotEmpty;
    final color = covered ? AppColors.ok : AppColors.bad;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go('/places/${duty.place.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    duty.place.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Chip(
                    label: Text(
                      covered ? 'On duty' : AppStrings.noGuardOnDuty,
                      style: TextStyle(color: color, fontSize: 12),
                    ),
                    side: BorderSide(color: color),
                    backgroundColor: Colors.transparent,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              if (covered)
                for (final g in duty.onDuty)
                  GuardTile(
                    name: g.user.name,
                    phone: g.user.phone,
                    subtitle: formatShiftRange(time, g.shift),
                  )
              else if (duty.nextShift != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Next: ${formatShiftRange(time, duty.nextShift!)}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
