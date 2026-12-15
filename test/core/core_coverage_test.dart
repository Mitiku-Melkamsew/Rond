import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/connectivity/connectivity_monitor.dart';
import 'package:rond/core/data/error_mapper.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/theme/app_colors.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/core/widgets/call_button.dart';
import 'package:rond/core/widgets/confirm_dialog.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:rond/features/sync/presentation/widgets/online_builder.dart';
import 'package:rond/features/sync/presentation/widgets/sync_chip.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tzdata;

class _MockSyncBloc extends MockBloc<SyncStatusEvent, SyncStatus>
    implements SyncStatusBloc {}

void main() {
  setUpAll(tzdata.initializeTimeZones);
  test(
    'NFR-MNT-1 Result.when, AuthException error mapping, and ConnectivityPlusMonitor default constructor',
    () {
      const ok = Ok<int>(7);
      const err = Err<int>(OfflineFailure());
      expect(ok.when(ok: (v) => v + 1, err: (_) => -1), 8);
      expect(
        err.when(ok: (v) => v, err: (f) => f.message.length),
        greaterThan(0),
      );

      expect(
        mapError(const AuthException('Invalid login credentials')),
        isA<UnauthorizedFailure>(),
      );
      expect(
        mapError(const AuthException('Some other server auth error')),
        isA<ServerFailure>(),
      );
      expect(ConnectivityPlusMonitor(), isNotNull);
    },
  );

  testWidgets(
    'NFR-MNT-1 AppColors lerp/copyWith, confirmDialog cancel, CallButton tap, ensureOnline offline, and SyncChip states',
    (tester) async {
      final syncBloc = _MockSyncBloc();
      when(
        () => syncBloc.state,
      ).thenReturn(const SyncStatus(isOnline: true, isSyncing: true));

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/url_launcher'),
            (_) async => true,
          );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/url_launcher'),
              null,
            ),
      );

      final time = TimezoneCommunityTime('Africa/Nairobi');
      Widget wrap(Widget home) => BlocProvider<SyncStatusBloc>.value(
        value: syncBloc,
        child: RepositoryProvider<CommunityTime>.value(
          value: time,
          child: MaterialApp(
            key: UniqueKey(),
            theme: buildAppTheme(),
            home: home,
          ),
        ),
      );

      bool? cancelResult;
      bool? onlineCheck;
      await tester.pumpWidget(
        wrap(
          Scaffold(
            body: Builder(
              builder: (ctx) {
                final c = ctx.colors;
                expect(c.copyWith().background, c.background);
                expect(c.copyWith(primary: c.danger).primary, c.danger);
                expect(c.lerp(c, 0.5).primary, c.primary);
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      const SyncChip(),
                      const CallButton(name: 'Dan', phone: '0911'),
                      TextButton(
                        onPressed: () async {
                          cancelResult = await confirmDialog(
                            ctx,
                            title: 'Delete?',
                            message: 'Sure?',
                            confirmLabel: 'Yes',
                          );
                        },
                        child: const Text('OpenConfirm'),
                      ),
                      TextButton(
                        onPressed: () {
                          onlineCheck = ensureOnline(ctx);
                        },
                        child: const Text('CheckOnline'),
                      ),
                      OnlineBuilder(
                        builder: (_, online) => Text('online=$online'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(SyncChip), findsOneWidget);

      await tester.tap(find.byType(CallButton));
      await tester.pump();

      await tester.tap(find.text('OpenConfirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(cancelResult, isFalse);

      // Cover SyncChip error tooltip/tap & ensureOnline offline warning.
      when(() => syncBloc.state).thenReturn(
        const SyncStatus(
          isOnline: false,
          isSyncing: false,
          failure: OfflineFailure(),
        ),
      );
      await tester.pumpWidget(
        wrap(
          Scaffold(
            body: Builder(
              builder: (ctx) => Column(
                children: [
                  const SyncChip(),
                  TextButton(
                    onPressed: () => onlineCheck = ensureOnline(ctx),
                    child: const Text('CheckOffline'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('CheckOffline'));
      await tester.pump();
      expect(onlineCheck, isFalse);

      when(() => syncBloc.state).thenReturn(
        const SyncStatus(
          isOnline: true,
          isSyncing: false,
          failure: OfflineFailure(),
        ),
      );
      await tester.pumpWidget(wrap(const Scaffold(body: SyncChip())));
      await tester.pump();
      await tester.tap(find.byType(SyncChip));
      verify(() => syncBloc.add(const SyncRefreshRequested())).called(1);
    },
  );
}
