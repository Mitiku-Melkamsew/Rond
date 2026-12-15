import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:rond/app/injection.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/places/presentation/pages/place_updates_page.dart';
import 'package:rond/features/sync/domain/entities/shift_change.dart';
import 'package:rond/features/sync/domain/repositories/sync_repository.dart';

class _FakeSyncRepository implements SyncRepository {
  _FakeSyncRepository(this.changes);

  final List<ShiftChange> changes;
  String? markedPlaceId;
  bool? markedForMe;

  @override
  Future<Result<DateTime>> sync() async => Ok(DateTime.utc(2026, 12, 2));

  @override
  Stream<DateTime?> watchLastSynced() =>
      Stream.value(DateTime.utc(2026, 12, 2));

  @override
  Stream<List<ShiftChange>> watchShiftChanges() => Stream.value(changes);

  @override
  Future<void> markShiftChangesSeen({String? placeId, bool? forMe}) async {
    markedPlaceId = placeId;
    markedForMe = forMe;
  }
}

ShiftChange _change({
  required String id,
  required ShiftChangeKind kind,
  required bool seen,
  bool forMe = false,
  String? subjectName,
}) => ShiftChange(
  id: id,
  shiftId: 'sh$id',
  placeId: 'p1',
  placeName: 'North Gate',
  kind: kind,
  oldStart: kind == ShiftChangeKind.added
      ? null
      : DateTime.utc(2026, 12, 2, 18),
  oldEnd: kind == ShiftChangeKind.added ? null : DateTime.utc(2026, 12, 3, 0),
  newStart: kind == ShiftChangeKind.removed
      ? null
      : DateTime.utc(2026, 12, 2, 19),
  newEnd: kind == ShiftChangeKind.removed ? null : DateTime.utc(2026, 12, 3, 1),
  detectedAt: DateTime.utc(2026, 12, 2, 11),
  seen: seen,
  forMe: forMe,
  subjectName: subjectName,
);

void main() {
  setUpAll(tzdata.initializeTimeZones);
  setUp(() async => sl.reset());
  tearDown(() async => sl.reset());

  testWidgets('UPD-1 place updates show unseen changes and mark them seen', (
    tester,
  ) async {
    final repo = _FakeSyncRepository([
      _change(id: '1', kind: ShiftChangeKind.changed, seen: false),
      _change(id: '2', kind: ShiftChangeKind.removed, seen: true),
      _change(id: '3', kind: ShiftChangeKind.added, seen: false, forMe: true),
      _change(
        id: '4',
        kind: ShiftChangeKind.availabilityChanged,
        seen: true,
        subjectName: 'Guard Four',
      ),
    ]);
    sl.registerSingleton<SyncRepository>(repo);

    await tester.pumpWidget(
      RepositoryProvider<CommunityTime>.value(
        value: TimezoneCommunityTime('Africa/Addis_Ababa'),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const PlaceUpdatesPage(placeId: 'p1', placeName: 'North Gate'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Updates'), findsOneWidget);
    expect(find.text('1 new change since you last checked.'), findsOneWidget);
    expect(find.text('Shift changed'), findsOneWidget);
    expect(find.text('Shift removed'), findsOneWidget);
    expect(find.text('Guard availability changed'), findsOneWidget);
    expect(
      find.text('Guard Four is unavailable until Wed 2 Dec'),
      findsOneWidget,
    );
    expect(find.text('Shift added'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Mark all as seen')).dy,
      lessThan(tester.getTopLeft(find.text('Shift changed')).dy),
    );

    await tester.tap(find.text('Mark all as seen'));
    await tester.pumpAndSettle();
    expect(repo.markedPlaceId, 'p1');
    expect(repo.markedForMe, isFalse);
  });

  testWidgets('UPD-1 place updates are calm when there is nothing new', (
    tester,
  ) async {
    sl.registerSingleton<SyncRepository>(_FakeSyncRepository(const []));
    await tester.pumpWidget(
      RepositoryProvider<CommunityTime>.value(
        value: TimezoneCommunityTime('Africa/Addis_Ababa'),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const PlaceUpdatesPage(placeId: 'p1', placeName: 'North Gate'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No updates yet'), findsOneWidget);
    expect(find.text('Mark all as seen'), findsNothing);
  });
}
