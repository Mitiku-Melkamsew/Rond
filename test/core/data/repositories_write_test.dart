import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/connectivity/connectivity_monitor.dart';
import 'package:rond/core/data/app_database.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/announcements/data/datasources/announcements_local_datasource.dart';
import 'package:rond/features/announcements/data/datasources/announcements_remote_datasource.dart';
import 'package:rond/features/announcements/data/repositories/announcements_repository_impl.dart';
import 'package:rond/features/members/data/datasources/members_local_datasource.dart';
import 'package:rond/features/members/data/datasources/members_remote_datasource.dart';
import 'package:rond/features/members/data/repositories/members_repository_impl.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/places/data/datasources/places_local_datasource.dart';
import 'package:rond/features/places/data/datasources/places_remote_datasource.dart';
import 'package:rond/features/places/data/repositories/places_repository_impl.dart';
import 'package:rond/features/schedule/data/datasources/schedule_local_datasource.dart';
import 'package:rond/features/schedule/data/datasources/schedule_remote_datasource.dart';
import 'package:rond/features/schedule/data/repositories/schedule_repository_impl.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:rond/features/settings/data/datasources/settings_remote_datasource.dart';
import 'package:rond/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockClient extends Mock implements SupabaseClient {}

class _MockFunctions extends Mock implements FunctionsClient {}

class _MockConnectivity extends Mock implements Connectivity {}

class _FakeTransform<T> extends Fake implements PostgrestTransformBuilder<T> {
  _FakeTransform(this._value);
  final T _value;

  @override
  PostgrestTransformBuilder<PostgrestMap> single() =>
      _FakeTransform<PostgrestMap>((_value as List).first as PostgrestMap);

  @override
  Future<U> then<U>(
    FutureOr<U> Function(T value) onValue, {
    Function? onError,
  }) => Future.value(_value).then(onValue, onError: onError);
}

class _FakeFilter extends Fake implements PostgrestFilterBuilder<dynamic> {
  _FakeFilter(this._result);
  final dynamic _result;

  @override
  PostgrestFilterBuilder<dynamic> eq(String column, Object value) => this;

  @override
  PostgrestTransformBuilder<PostgrestList> select([String columns = '*']) =>
      _FakeTransform<PostgrestList>(_result as PostgrestList);

  @override
  Future<U> then<U>(
    FutureOr<U> Function(dynamic value) onValue, {
    Function? onError,
  }) => Future.value(_result).then(onValue, onError: onError);
}

class _FakeQuery extends Fake implements SupabaseQueryBuilder {
  _FakeQuery(this.calls, this.result);
  final List<(String op, Object? payload)> calls;
  final dynamic result;

  @override
  PostgrestFilterBuilder<dynamic> insert(
    Object values, {
    bool defaultToNull = true,
  }) {
    calls.add(('insert', values));
    return _FakeFilter(result);
  }

  @override
  PostgrestFilterBuilder<dynamic> update(Map<dynamic, dynamic> values) {
    calls.add(('update', values));
    return _FakeFilter(result);
  }

  @override
  PostgrestFilterBuilder<dynamic> delete() {
    calls.add(('delete', null));
    return _FakeFilter(result);
  }
}

void main() {
  late AppDatabase db;
  late _MockClient client;
  late _MockFunctions functions;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    client = _MockClient();
    functions = _MockFunctions();
    when(() => client.functions).thenReturn(functions);
  });

  tearDown(() => db.close());

  test(
    'PlacesRepositoryImpl, MembersRepositoryImpl, AnnouncementsRepositoryImpl, SettingsRepositoryImpl, ScheduleRepositoryImpl writes',
    () async {
      final ops = <(String, Object?)>[];
      when(() => client.from(any())).thenAnswer(
        (_) => _FakeQuery(ops, <Map<String, dynamic>>[
          {'id': 'row-1'},
        ]),
      );
      when(
        () => client.rpc<dynamic>(any(), params: any(named: 'params')),
      ).thenAnswer((_) => _FakeFilter(null));
      when(
        () => client.rpc<void>(any(), params: any(named: 'params')),
      ).thenAnswer((_) => _FakeFilter(null));
      when(
        () => functions.invoke(any(), body: any(named: 'body')),
      ).thenAnswer((_) async => FunctionResponse(status: 200, data: const {}));

      final places = PlacesRepositoryImpl(
        DriftPlacesLocalDataSource(db),
        SupabasePlacesRemoteDataSource(client),
      );
      final created = await places.createPlace(
        name: 'Market',
        guardsPerSlot: 2,
        anchorDate: DateTime.utc(2026, 11, 25),
      );
      expect((created as Ok<String>).value, 'row-1');
      expect(
        await places.updatePlace(
          id: 'p1',
          name: 'North',
          guardsPerSlot: 1,
          anchorDate: DateTime.utc(2026, 11, 26),
        ),
        isA<Ok<void>>(),
      );
      expect(await places.deletePlace('p1'), isA<Ok<void>>());
      expect(
        await places.addSlot(
          placeId: 'p1',
          position: 0,
          startTime: const Duration(hours: 5),
          startDayOffset: 1,
          durationMinutes: 120,
        ),
        isA<Ok<void>>(),
      );
      expect(
        await places.updateSlot(
          id: 'sl1',
          startTime: const Duration(hours: 6),
          startDayOffset: 1,
          durationMinutes: 90,
        ),
        isA<Ok<void>>(),
      );
      expect(await places.deleteSlot('sl1'), isA<Ok<void>>());
      expect(
        await places.reorderSlots('p1', const ['s1', 's0']),
        isA<Ok<void>>(),
      );

      final members = MembersRepositoryImpl(
        DriftMembersLocalDataSource(db),
        SupabaseMembersRemoteDataSource(client),
      );
      expect(
        await members.addMember(
          placeId: 'p1',
          userId: 'u1',
          isGuard: true,
          rotationOrder: 0,
        ),
        isA<Ok<void>>(),
      );
      expect(
        await members.updateMembership(
          id: 'm1',
          isGuard: true,
          isCoordinator: false,
          rotationOrder: 1,
        ),
        isA<Ok<void>>(),
      );
      expect(await members.removeMember('m1'), isA<Ok<void>>());
      expect(
        await members.swapRotationOrder(
          const Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
          const Membership(
            id: 'm2',
            placeId: 'p1',
            userId: 'u2',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 1,
          ),
        ),
        isA<Ok<void>>(),
      );
      expect(
        await members.createUser(
          firstName: 'dan',
          lastName: 'alemu',
          phone: '0911000001',
          hasSmartphone: true,
          password: 'secret',
        ),
        isA<Ok<void>>(),
      );
      expect(
        await members.updateUser(
          userId: 'u1',
          firstName: 'dan',
          lastName: 'alemu',
          phone: '0911000002',
          hasSmartphone: true,
          isGeneralAdmin: false,
          isActive: true,
        ),
        isA<Ok<void>>(),
      );
      expect(
        await members.resetPassword(userId: 'u1', password: 'secret'),
        isA<Ok<void>>(),
      );
      expect(
        await members.setUserActive(userId: 'u1', active: false),
        isA<Ok<void>>(),
      );

      final news = AnnouncementsRepositoryImpl(
        DriftAnnouncementsLocalDataSource(db),
        SupabaseAnnouncementsRemoteDataSource(client),
      );
      expect(
        await news.create(title: 'Hi', body: 'All', createdBy: 'u1'),
        isA<Ok<void>>(),
      );
      expect(
        await news.update(id: 'a1', title: 'Hi2', body: 'All2'),
        isA<Ok<void>>(),
      );
      expect(await news.delete('a1'), isA<Ok<void>>());

      final settings = SettingsRepositoryImpl(
        DriftSettingsLocalDataSource(db),
        SupabaseSettingsRemoteDataSource(client),
      );
      expect(await settings.setTimeZone('Africa/Nairobi'), isA<Ok<void>>());

      final schedule = ScheduleRepositoryImpl(
        DriftScheduleLocalDataSource(db),
        SupabaseScheduleRemoteDataSource(client),
      );
      expect(
        await schedule.saveShift(
          shiftId: 'sh1',
          start: DateTime.utc(2026, 11, 26, 2),
          end: DateTime.utc(2026, 11, 26, 4),
          guardIds: const ['u1'],
        ),
        isA<Ok<void>>(),
      );
      expect(await schedule.deleteShift('sh1'), isA<Ok<void>>());
      expect(
        await schedule.replaceGeneratedShifts(
          placeId: 'p1',
          from: DateTime.utc(2026, 11, 25),
          to: DateTime.utc(2026, 12, 25),
          shifts: [
            GeneratedShift(
              slotId: 'sl1',
              nightDate: DateTime.utc(2026, 11, 25),
              start: DateTime.utc(2026, 11, 26, 2),
              end: DateTime.utc(2026, 11, 26, 4),
              guardIds: const ['u1'],
            ),
          ],
        ),
        isA<Ok<void>>(),
      );

      verify(
        () => functions.invoke('create-user', body: any(named: 'body')),
      ).called(1);
      verify(
        () => functions.invoke(
          'reset-password',
          body: {'user_id': 'u1', 'password': 'secret'},
        ),
      ).called(1);
      verify(
        () => client.rpc<void>('save_shift', params: any(named: 'params')),
      ).called(1);
      verify(
        () => client.rpc<void>(
          'reorder_place_slots',
          params: any(named: 'params'),
        ),
      ).called(1);
      verify(
        () => client.rpc<void>(
          'replace_generated_shifts',
          params: any(named: 'params'),
        ),
      ).called(1);
      expect(ops, isNotEmpty);
    },
  );

  test(
    'ConnectivityPlusMonitor maps connectivity results and distinct stream changes',
    () async {
      final conn = _MockConnectivity();
      when(
        () => conn.checkConnectivity(),
      ).thenAnswer((_) async => [ConnectivityResult.wifi]);
      when(() => conn.onConnectivityChanged).thenAnswer(
        (_) => Stream.fromIterable([
          [ConnectivityResult.none],
          [ConnectivityResult.none],
          [ConnectivityResult.mobile],
        ]),
      );

      final monitor = ConnectivityPlusMonitor(conn);
      expect(await monitor.isOnline, isTrue);
      expect(await monitor.onChanged.toList(), [false, true]);
    },
  );
}
