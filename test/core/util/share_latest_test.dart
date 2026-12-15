import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/util/share_latest.dart';

void main() {
  test(
    'NFR-MNT-1 runs the source once for many listeners and replays the latest value',
    () async {
      var starts = 0;
      final controller = StreamController<int>.broadcast();
      final shared = shareLatest<int>(() {
        starts++;
        return controller.stream;
      });

      final a = <int>[];
      final b = <int>[];
      final subA = shared.listen(a.add);
      controller.add(1);
      await pumpEventQueue();
      final subB = shared.listen(b.add); // late listener gets the latest value
      await pumpEventQueue();
      controller.add(2);
      await pumpEventQueue();

      expect(starts, 1);
      expect(a, [1, 2]);
      expect(b, [1, 2]);

      await subA.cancel();
      await subB.cancel();
      expect(
        controller.hasListener,
        isFalse,
      ); // source stopped with the last listener
    },
  );

  test('NFR-MNT-1 restarts the source after everyone left', () async {
    var starts = 0;
    final shared = shareLatest<int>(() {
      starts++;
      return Stream.value(starts);
    });
    expect(await shared.first, 1);
    expect(await shared.first, 2);
  });
}
