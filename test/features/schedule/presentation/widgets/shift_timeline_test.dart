import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/features/schedule/domain/entities/night_rotation_planner.dart';
import 'package:rond/features/schedule/presentation/widgets/shift_timeline.dart';

NightShiftDraft _d(int startMinutes, int duration) => NightShiftDraft(
  startTime: Duration(minutes: startMinutes % 1440),
  startDayOffset: startMinutes ~/ 1440,
  durationMinutes: duration,
  guardIds: const [],
);

Future<List<(int, int)>> _pump(
  WidgetTester tester,
  List<NightShiftDraft> drafts, {
  List<int>? pickedBoundaries,
}) async {
  final nudges = <(int, int)>[];
  await tester.binding.setSurfaceSize(const Size(500, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(brightness: Brightness.dark),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ShiftTimeline(
            drafts: drafts,
            onNudge: (b, d) => nudges.add((b, d)),
            onPickBoundary: (boundary) => pickedBoundaries?.add(boundary),
            cardBuilder: (context, i, minHeight) => ShiftTimelineCard(
              key: ValueKey('card$i'),
              minHeight: minHeight,
              title: 'Shift ${i + 1}',
              subtitle: shiftRangeLabel(drafts[i]),
            ),
          ),
        ),
      ),
    ),
  );
  return nudges;
}

void main() {
  testWidgets('SHF-2 longer shifts get taller cards', (tester) async {
    await _pump(tester, [_d(1080, 120), _d(1200, 240), _d(1440, 60)]);
    final h0 = tester.getSize(find.byKey(const ValueKey('card0'))).height;
    final h1 = tester.getSize(find.byKey(const ValueKey('card1'))).height;
    final h2 = tester.getSize(find.byKey(const ValueKey('card2'))).height;
    expect(h1, greaterThan(h0));
    expect(h0, greaterThanOrEqualTo(120 / 60 * 44));
    expect(
      h2,
      greaterThanOrEqualTo(84),
    ); // short shifts keep a readable minimum
  });

  testWidgets(
    'SHF-2 drag resizes cards even when they contain guard controls',
    (tester) async {
      var drafts = [_d(1080, 240), _d(1320, 240)];
      await tester.binding.setSurfaceSize(const Size(500, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) => ShiftTimeline(
                  drafts: drafts,
                  onNudge: (boundary, delta) {
                    if (boundary != 1) return;
                    setState(() {
                      final firstMinutes =
                          drafts.first.startTime.inMinutes +
                          drafts.first.startDayOffset * 1440;
                      drafts = [
                        _d(firstMinutes, drafts.first.durationMinutes + delta),
                        _d(
                          firstMinutes + drafts.first.durationMinutes + delta,
                          drafts.last.durationMinutes - delta,
                        ),
                      ];
                    });
                  },
                  onPickBoundary: (_) {},
                  cardBuilder: (context, i, minHeight) => ShiftTimelineCard(
                    key: ValueKey('resizable-card$i'),
                    minHeight: minHeight,
                    title: 'Shift ${i + 1}',
                    subtitle: shiftRangeLabel(drafts[i]),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Wrap(
                          children: [InputChip(label: Text('Guard A'))],
                        ),
                        TextButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.add),
                          label: const Text('Add guard'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final firstCard = find.byKey(const ValueKey('resizable-card0'));
      final secondCard = find.byKey(const ValueKey('resizable-card1'));
      final firstHeight = tester.getSize(firstCard).height;
      final secondHeight = tester.getSize(secondCard).height;

      await tester.drag(find.byIcon(Icons.drag_handle), const Offset(0, 24));
      await tester.pumpAndSettle();

      expect(tester.getSize(firstCard).height, greaterThan(firstHeight));
      expect(tester.getSize(secondCard).height, lessThan(secondHeight));
    },
  );

  testWidgets(
    'SHF-2 tap nudges 5 minutes, long press 30, end of night included',
    (tester) async {
      final nudges = await _pump(tester, [_d(1080, 120), _d(1200, 240)]);
      await tester.tap(find.byTooltip('5 minutes later').first);
      await tester.tap(find.byTooltip('5 minutes earlier').last);
      await tester.longPress(find.byTooltip('5 minutes later').first);
      expect(nudges, [(1, 5), (2, -5), (1, 30)]);
    },
  );

  testWidgets('SHF-2 buttons disable at the minimum shift length', (
    tester,
  ) async {
    final nudges = await _pump(tester, [_d(1080, 30), _d(1110, 30)]);
    await tester.tap(find.byTooltip('5 minutes earlier').first);
    await tester.tap(find.byTooltip('5 minutes later').first);
    expect(nudges, isEmpty);
  });

  testWidgets(
    'SHF-2 dragging a boundary is retained and moves in 5-minute steps',
    (tester) async {
      final nudges = await _pump(tester, [_d(1080, 120), _d(1200, 240)]);
      await tester.drag(find.byIcon(Icons.drag_handle), const Offset(0, 40));
      expect(nudges, isNotEmpty);
      expect(nudges.every((n) => n.$1 == 1 && n.$2 % 5 == 0), isTrue);
    },
  );

  testWidgets('SHF-2 tapping a boundary still opens its exact-time picker', (
    tester,
  ) async {
    final picked = <int>[];
    await _pump(tester, [
      _d(1080, 120),
      _d(1200, 240),
    ], pickedBoundaries: picked);
    await tester.tap(
      find.byTooltip('Drag to move this time · tap to set exactly'),
    );
    expect(picked, [1]);
  });
}
