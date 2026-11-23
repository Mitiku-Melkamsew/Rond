import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/injection.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/community_time.dart';
import '../../sync/presentation/sync_chip.dart';
import 'format.dart';
import 'guard_tile.dart';
import 'place_detail_cubit.dart';

/// DUT-2, CAL-2: on-duty guards, next shift, "Call next shift", and announcements.
class PlaceDetailPage extends StatelessWidget {
  const PlaceDetailPage({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PlaceDetailCubit>(param1: placeId),
    child: _PlaceDetailView(placeId: placeId),
  );
}

class _PlaceDetailView extends StatelessWidget {
  const _PlaceDetailView({required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocBuilder<PlaceDetailCubit, PlaceDetailState>(
      builder: (context, state) {
        final duty = state.data?.duty;
        return Scaffold(
          appBar: AppBar(
            title: Text(duty?.place.name ?? ''),
            actions: const [SyncChip(), SizedBox(width: 12)],
          ),
          body: state.loading || duty == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _label(AppStrings.onDutyNow),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: duty.onDuty.isEmpty
                            ? const Text(
                                AppStrings.noGuardOnDuty,
                                style: TextStyle(
                                  color: AppColors.bad,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : Column(
                                children: [
                                  for (final g in duty.onDuty)
                                    GuardTile(
                                      name: g.user.name,
                                      phone: g.user.phone,
                                      subtitle: formatShiftRange(time, g.shift),
                                    ),
                                ],
                              ),
                      ),
                    ),
                    if (duty.nextShift != null) ...[
                      _label(
                        '${AppStrings.nextShift} · ${formatShiftRange(time, duty.nextShift!)}',
                      ),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              for (final u in duty.nextGuards)
                                GuardTile(name: u.name, phone: u.phone),
                            ],
                          ),
                        ),
                      ),
                    ],
                    _label(AppStrings.announcements),
                    for (final a in state.data!.announcements)
                      Card(
                        child: ListTile(
                          title: Text(a.title),
                          subtitle: Text(a.body),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.muted,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
