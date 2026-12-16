import 'dart:async';

/// Emits [combine] of the latest values once every stream has emitted at least
/// once. The returned stream is broadcast: many widgets can listen to the same
/// combined stream, and a fresh subscription re-reads the sources.
Stream<R> combineLatest<R>(
  List<Stream<dynamic>> streams,
  R Function(List<dynamic> values) combine,
) {
  late StreamController<R> controller;
  final subs = <StreamSubscription<dynamic>>[];
  controller = StreamController<R>.broadcast(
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
      // Copy first: a new listener may subscribe while these cancellations are
      // still in flight, and it must not be cancelled with the old batch.
      final closing = List<StreamSubscription<dynamic>>.of(subs);
      subs.clear();
      for (final s in closing) {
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
