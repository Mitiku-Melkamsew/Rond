import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/util/combine_latest.dart';

void main() {
  test(
    'NFR-MNT-1 combineLatest is broadcast and resubscribes after re-listening',
    () async {
      final a = StreamController<int>.broadcast();
      final b = StreamController<int>.broadcast();
      final combined = combineLatest<List<int>>([
        a.stream,
        b.stream,
      ], (values) => [values[0] as int, values[1] as int]);

      final first = <List<int>>[];
      final second = <List<int>>[];
      final sub1 = combined.listen(first.add);
      final sub2 = combined.listen(second.add);

      a.add(1);
      await pumpEventQueue();
      b.add(2);
      await pumpEventQueue();

      expect(first, [
        [1, 2],
      ]);
      expect(second, [
        [1, 2],
      ]);

      await sub1.cancel();
      await sub2.cancel();

      // The same stream instance must work for a later listener.
      final third = <List<int>>[];
      final sub3 = combined.listen(third.add);
      a.add(3);
      b.add(4);
      await pumpEventQueue();

      expect(third, [
        [3, 4],
      ]);

      await sub3.cancel();
      await a.close();
      await b.close();
    },
  );
}
