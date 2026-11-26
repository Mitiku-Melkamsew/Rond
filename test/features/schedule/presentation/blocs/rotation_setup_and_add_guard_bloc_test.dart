import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/member_item.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/usecases/watch_members.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/usecases/delete_slot.dart';
import 'package:rond/features/places/domain/usecases/reorder_slots.dart';
import 'package:rond/features/places/domain/usecases/save_slot.dart';
import 'package:rond/features/places/domain/usecases/watch_place.dart';
import 'package:rond/features/places/domain/usecases/watch_place_slots.dart';
import 'package:rond/features/schedule/domain/entities/affected_guard.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/overlap.dart';
import 'package:rond/features/schedule/domain/entities/rotation_preview.dart';
import 'package:rond/features/schedule/domain/entities/schedule_data.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/usecases/apply_rotation.dart';
import 'package:rond/features/schedule/domain/usecases/delete_shift.dart';
import 'package:rond/features/schedule/domain/usecases/preview_rotation.dart';
import 'package:rond/features/schedule/domain/usecases/save_rotation_lineup.dart';
import 'package:rond/features/schedule/domain/usecases/save_shift.dart';
import 'package:rond/features/schedule/domain/usecases/watch_edit_shift_data.dart';
import 'package:rond/features/schedule/domain/usecases/watch_guard_picker.dart';
import 'package:rond/features/schedule/domain/usecases/watch_schedule_data.dart';
import 'package:rond/features/schedule/presentation/blocs/add_guard_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/add_guard_event.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_event.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_event.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockWatchPlace extends Mock implements WatchPlace {}

class _MockWatchSlots extends Mock implements WatchPlaceSlots {}

class _MockWatchMembers extends Mock implements WatchMembers {}

class _MockWatchSched extends Mock implements WatchScheduleData {}

class _MockSaveSlot extends Mock implements SaveSlot {}

class _MockDeleteSlot extends Mock implements DeleteSlot {}

class _MockReorderSlots extends Mock implements ReorderSlots {}

class _MockSaveLineup extends Mock implements SaveRotationLineup {}

class _MockWatchPicker extends Mock implements WatchGuardPicker {}

class _MockWatchEdit extends Mock implements WatchEditShiftData {}

class _MockSaveShift extends Mock implements SaveShift {}

class _MockDeleteShift extends Mock implements DeleteShift {}

class _MockPreview extends Mock implements PreviewRotation {}

class _MockApply extends Mock implements ApplyRotation {}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(Duration.zero);
  });

  const u1 = AppUser(
    id: 'u1',
    firstName: 'adane',
    lastName: 'kebede',
    name: 'adane kebede',
    phone: '0911',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );
  const u2 = AppUser(
    id: 'u2',
    firstName: 'dan',
    lastName: 'tadesse',
    name: 'dan tadesse',
    phone: '0922',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );
  const s0 = Slot(
    id: 's0',
    placeId: 'p1',
    position: 0,
    startTime: Duration(hours: 18),
    startDayOffset: 0,
    durationMinutes: 180,
  );
  final place = Place(
    id: 'p1',
    name: 'Market',
    guardsPerSlot: 1,
    rotationAnchorDate: DateTime.utc(2026, 11, 1),
  );

  group('RotationSetupBloc', () {
    test(
      'covers slot CRUD, reorder, fixed toggles, generate ok/err, and event props',
      () async {
        final wp = _MockWatchPlace();
        final ws = _MockWatchSlots();
        final wm = _MockWatchMembers();
        final wsd = _MockWatchSched();
        final saveSlot = _MockSaveSlot();
        final delSlot = _MockDeleteSlot();
        final reorder = _MockReorderSlots();
        final saveLineup = _MockSaveLineup();
        final time = TimezoneCommunityTime('Africa/Nairobi');
        final clock = FakeClock(DateTime.utc(2026, 11, 26, 10));

        final slotCtrl = StreamController<List<Slot>>.broadcast();
        final memCtrl = StreamController<MembersData>.broadcast();
        addTearDown(slotCtrl.close);
        addTearDown(memCtrl.close);

        const g1 = MemberItem(
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
          u1,
          null,
        );

        when(() => wp('p1')).thenAnswer((_) => Stream.value(place));
        when(() => ws('p1')).thenAnswer((_) => slotCtrl.stream);
        when(() => wm('p1')).thenAnswer((_) => memCtrl.stream);
        when(
          () => wsd('p1'),
        ).thenAnswer((_) => Stream.value(ScheduleData(place, [s0], [], [u1])));
        when(
          () => saveSlot(
            placeId: any(named: 'placeId'),
            existing: any(named: 'existing'),
            startTime: any(named: 'startTime'),
            startDayOffset: any(named: 'startDayOffset'),
            durationMinutes: any(named: 'durationMinutes'),
          ),
        ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
        when(
          () => delSlot(any()),
        ).thenAnswer((_) async => const Ok<void>(null));
        when(
          () => reorder(any(), any()),
        ).thenAnswer((_) async => const Ok<void>(null));
        when(
          () => saveLineup(
            slots: any(named: 'slots'),
            activeGuards: any(named: 'activeGuards'),
            slotByUser: any(named: 'slotByUser'),
            fixedUsers: any(named: 'fixedUsers'),
          ),
        ).thenAnswer((_) async => const Ok({'u1': 0}));

        expect(const RotationSetupStarted('p1').props, ['p1']);
        expect(
          const RotationSetupSlotSaved(
            startTime: Duration(hours: 18),
            startDayOffset: 0,
            durationMinutes: 180,
          ).props,
          [null, const Duration(hours: 18), 0, 180],
        );
        expect(const RotationSetupSlotDeleted('s0').props, ['s0']);
        expect(const RotationSetupSlotsReordered(['s0']).props, [
          ['s0'],
        ]);
        expect(
          const RotationSetupGuardAssigned(
            userId: 'u1',
            slotId: 's0',
            isFixed: true,
          ).props,
          ['u1', 's0', true],
        );
        expect(const RotationSetupGuardFixedToggled('u1').props, ['u1']);
        expect(const RotationSetupGuardUnassigned('u1').props, ['u1']);

        final bloc = RotationSetupBloc(
          wp,
          ws,
          wm,
          wsd,
          saveSlot,
          delSlot,
          reorder,
          saveLineup,
          NightViewBuilder(const CoverageChecker(), time),
          clock,
        )..add(const RotationSetupStarted('p1'));
        await Future<void>.delayed(Duration.zero);
        slotCtrl.add([s0]);
        memCtrl.add(const MembersData([g1], [s0]));
        await Future<void>.delayed(Duration.zero);

        bloc
          ..add(
            const RotationSetupSlotSaved(
              startTime: Duration(hours: 20),
              startDayOffset: 0,
              durationMinutes: 60,
            ),
          )
          ..add(const RotationSetupSlotDeleted('s0'))
          ..add(const RotationSetupSlotsReordered(['s0']))
          ..add(
            const RotationSetupGuardAssigned(
              userId: 'u1',
              slotId: 's0',
              isFixed: true,
            ),
          )
          ..add(const RotationSetupGuardFixedToggled('u1'))
          ..add(const RotationSetupGuardFixedToggled('u1'))
          ..add(const RotationSetupGuardUnassigned('u1'))
          ..add(
            const RotationSetupGuardAssigned(
              userId: 'u1',
              slotId: 's0',
              isFixed: false,
            ),
          )
          ..add(const RotationSetupGenerateRequested());
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.previewLineup, {'u1': 0});

        bloc.add(const RotationSetupNavigationCleared());
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.previewLineup, isNull);

        when(
          () => saveLineup(
            slots: any(named: 'slots'),
            activeGuards: any(named: 'activeGuards'),
            slotByUser: any(named: 'slotByUser'),
            fixedUsers: any(named: 'fixedUsers'),
          ),
        ).thenAnswer(
          (_) async => const Err<Map<String, int>>(OfflineFailure()),
        );
        bloc.add(const RotationSetupGenerateRequested());
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.error, isNotNull);

        // Re-emitting empty slots removes stale slotId entries cleanly.
        slotCtrl.add(const []);
        memCtrl.add(const MembersData([], []));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.slotByUser, isEmpty);
        await bloc.close();
      },
    );
  });

  group('AddGuardBloc & schedule bloc remaining branches', () {
    test(
      'AddGuardBloc covers filters, source switching, and event props',
      () async {
        final wp = _MockWatchPicker();
        when(() => wp('p1')).thenAnswer(
          (_) => Stream.value(
            const GuardPickerData([u1], [OtherGuard(u2, 'North')]),
          ),
        );

        expect(const AddGuardStarted('p1').props, ['p1']);
        expect(const AddGuardSourceChanged(true).props, [true]);
        expect(const AddGuardQueryChanged('dan').props, ['dan']);
        expect(const RotationPreviewStarted(placeId: 'p1').props, [
          'p1',
          const <String, int>{},
        ]);
        expect(const ScheduleStarted('p1').props, ['p1']);
        expect(const ScheduleDaysMoved(1).props, [1]);
        expect(ScheduleNightSelected(DateTime.utc(2026, 11, 26)).props, [
          DateTime.utc(2026, 11, 26),
        ]);
        expect(const EditShiftStarted('s1').props, ['s1']);
        expect(
          const EditShiftStartPicked(TimeOfDay(hour: 18, minute: 0)).props,
          [const TimeOfDay(hour: 18, minute: 0)],
        );
        expect(const EditShiftEndPicked(TimeOfDay(hour: 21, minute: 0)).props, [
          const TimeOfDay(hour: 21, minute: 0),
        ]);
        expect(const EditShiftGuardAdded('u1').props, ['u1']);
        expect(const EditShiftGuardRemoved('u1').props, ['u1']);

        final bloc = AddGuardBloc(wp)..add(const AddGuardStarted('p1'));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.filteredRows.single.user.id, 'u1');

        bloc
          ..add(const AddGuardSourceChanged(true))
          ..add(const AddGuardQueryChanged('dan'));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.filteredRows.single.homePlace, 'North');
        await bloc.close();
      },
    );

    test(
      'EditShiftBloc, RotationPreviewBloc, and ScheduleBloc cover error and edge branches',
      () async {
        final time = TimezoneCommunityTime('Africa/Nairobi');
        final clock = FakeClock(DateTime.utc(2026, 11, 25, 10));

        // ScheduleBloc emits cleanly when data is null.
        final ws = _MockWatchSched();
        when(() => ws('missing')).thenAnswer((_) => Stream.value(null));
        final sb = ScheduleBloc(
          ws,
          NightViewBuilder(const CoverageChecker(), time),
          clock,
        )..add(const ScheduleStarted('missing'));
        await Future<void>.delayed(Duration.zero);
        expect(sb.state.data, isNull);
        await sb.close();

        // EditShiftBloc covers null nightDate fallback, subsequent stream updates, save/delete errors, and stream error.
        final watchEdit = _MockWatchEdit();
        final saveShift = _MockSaveShift();
        final deleteShift = _MockDeleteShift();
        final editCtrl = StreamController<EditShiftData>.broadcast();
        addTearDown(editCtrl.close);
        when(() => watchEdit('sh1')).thenAnswer((_) => editCtrl.stream);
        when(
          () => saveShift(
            shiftId: any(named: 'shiftId'),
            start: any(named: 'start'),
            end: any(named: 'end'),
            guardIds: any(named: 'guardIds'),
          ),
        ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
        when(
          () => deleteShift(any()),
        ).thenAnswer((_) async => const Err<void>(OfflineFailure()));

        final s1 = Shift(
          id: 'sh1',
          placeId: 'p1',
          start: DateTime.utc(2026, 11, 25, 20),
          end: DateTime.utc(2026, 11, 25, 22),
          source: ShiftSource.generated,
          guardIds: const ['u1'],
        );
        final eb = EditShiftBloc(
          watchEdit,
          saveShift,
          deleteShift,
          const OverlapChecker(),
          const AffectedGuardsCalculator(),
          time,
          clock,
        )..add(const EditShiftStarted('sh1'));
        await Future<void>.delayed(Duration.zero);
        editCtrl.add(
          EditShiftData(s1, [s1], const [u1], const {'p1': 'Market'}, []),
        );
        await Future<void>.delayed(Duration.zero);
        editCtrl.add(
          EditShiftData(s1, [s1], const [u1], const {'p1': 'Market'}, []),
        );
        await Future<void>.delayed(Duration.zero);
        eb
          ..add(const EditShiftStartPicked(TimeOfDay(hour: 22, minute: 0)))
          ..add(const EditShiftSaved());
        await Future<void>.delayed(Duration.zero);
        expect(eb.state.error, isNotNull);

        eb.add(const EditShiftDeleted());
        await Future<void>.delayed(Duration.zero);
        expect(eb.state.error, isNotNull);

        editCtrl.addError('stream err');
        await Future<void>.delayed(Duration.zero);
        expect(eb.state.error, contains('stream err'));
        await eb.close();

        // RotationPreviewBloc covers Preview Err, manual shift preservation, and Apply Err.
        final previewUc = _MockPreview();
        final applyUc = _MockApply();
        when(
          () => previewUc('err'),
        ).thenAnswer((_) async => const Err<RotationPreview>(OfflineFailure()));
        final errPrev = RotationPreviewBloc(
          previewUc,
          applyUc,
          const AffectedGuardsCalculator(),
          time,
          clock,
        )..add(const RotationPreviewStarted(placeId: 'err'));
        await Future<void>.delayed(Duration.zero);
        expect(errPrev.state.error, isNotNull);
        await errPrev.close();

        final night = DateTime.utc(2026, 11, 25);
        final start = DateTime.utc(2026, 11, 26, 2);
        final end = DateTime.utc(2026, 11, 26, 4);
        final prevData = RotationPreview(
          placeName: 'Market',
          nights: const [],
          shifts: [
            GeneratedShift(
              slotId: 's0',
              nightDate: night,
              start: start,
              end: end,
              guardIds: const ['u1'],
            ),
          ],
          beforeShifts: [
            Shift(
              id: 'man1',
              placeId: 'p1',
              slotId: 's0',
              nightDate: night,
              start: start,
              end: end,
              source: ShiftSource.manual,
              guardIds: const ['u2'],
            ),
          ],
          usersById: const {'u1': u1, 'u2': u2},
          from: clock.now(),
          to: end.add(const Duration(seconds: 1)),
          changedCount: 0,
          uncoveredCount: 0,
        );
        when(() => previewUc('p1')).thenAnswer((_) async => Ok(prevData));
        when(
          () => applyUc('p1', prevData),
        ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
        final apBloc = RotationPreviewBloc(
          previewUc,
          applyUc,
          const AffectedGuardsCalculator(),
          time,
          clock,
        )..add(const RotationPreviewStarted(placeId: 'p1'));
        await Future<void>.delayed(Duration.zero);
        apBloc.add(const RotationPreviewApplied());
        await Future<void>.delayed(Duration.zero);
        expect(apBloc.state.error, isNotNull);
        await apBloc.close();
      },
    );
  });
}
