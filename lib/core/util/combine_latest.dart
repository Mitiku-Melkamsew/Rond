import 'dart:async';

/// Emits [combine] of the latest values once every stream has emitted at least once.
Stream<R> combineLatest<R>(
  List<Stream<dynamic>> streams,
  R Function(List<dynamic> values) combine,
) {
  late StreamController<R> controller;
  final subs = <StreamSubscription<dynamic>>[];
  controller = StreamController<R>(
    onListen: () {
      final values = List<dynamic>.filled(streams.length, null);
      final has = List<bool>.filled(streams.length, false);
      for (var i = 0; i < streams.length; i++) {
        subs.add(
          streams[i].listen((v) {
            values[i] = v;
            has[i] = true;
            if (has.every((h) => h)) {
              controller.add(combine(List<dynamic>.of(values)));
            }
          }, onError: controller.addError),
        );
      }
    },
    onCancel: () async {
      for (final s in subs) {
        await s.cancel();
      }
    },
  );
  return controller.stream;
}

/// Emits immediately, then every [period]. Used to refresh "on duty now" at shift boundaries.
Stream<int> ticks(Duration period) async* {
  yield 0;
  yield* Stream<int>.periodic(period, (i) => i + 1);
}
