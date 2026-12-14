import 'dart:async';

/// Shares one source subscription between many listeners and replays the latest
/// value to late listeners. The source is started by the first listener and
/// stopped when the last one leaves.
///
/// Used for expensive mapped streams (for example every shift in the database
/// turned into domain objects) that many screens and use cases watch at once, so
/// the mapping runs once per database change instead of once per listener.
Stream<T> shareLatest<T>(Stream<T> Function() source) {
  StreamSubscription<T>? sub;
  final listeners = <MultiStreamController<T>>{};
  T? last;
  var hasValue = false;

  return Stream<T>.multi((controller) {
    listeners.add(controller);
    if (hasValue) controller.add(last as T);
    sub ??= source().listen(
      (value) {
        last = value;
        hasValue = true;
        for (final l in List.of(listeners)) {
          l.add(value);
        }
      },
      onError: (Object error, StackTrace stack) {
        for (final l in List.of(listeners)) {
          l.addError(error, stack);
        }
      },
    );
    controller.onCancel = () async {
      listeners.remove(controller);
      if (listeners.isEmpty) {
        final s = sub;
        sub = null;
        last = null;
        hasValue = false;
        await s?.cancel();
      }
    };
  });
}
