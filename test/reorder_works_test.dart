import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reorderables_ce/reorderables.dart';

Widget _box(String id) => SizedBox(
      key: ValueKey(id),
      width: 80,
      height: 60,
      child: Text(id),
    );

Future<void> _drag(WidgetTester tester, String from, Offset by,
    {int steps = 10}) async {
  final gesture = await tester.startGesture(tester.getCenter(find.text(from)));
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
  for (var i = 1; i <= steps; i++) {
    await gesture.moveBy(by / steps.toDouble());
    await tester.pump(const Duration(milliseconds: 200));
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ReorderableColumn moves first item down', (tester) async {
    final items = ['A', 'B', 'C'];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => ReorderableColumn(
            onReorder: (o, n) =>
                setState(() => items.insert(n, items.removeAt(o))),
            children: [for (final i in items) _box(i)],
          ),
        ),
      ),
    ));
    await _drag(tester, 'A', const Offset(0, 130));
    expect(items, ['B', 'C', 'A']);
  });

  testWidgets('ReorderableWrap moves first item to the end', (tester) async {
    final items = ['A', 'B', 'C'];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => ReorderableWrap(
            onReorder: (o, n) =>
                setState(() => items.insert(n, items.removeAt(o))),
            children: [for (final i in items) _box(i)],
          ),
        ),
      ),
    ));
    await _drag(tester, 'A', const Offset(170, 0));
    expect(items.first, isNot('A'));
  });

  testWidgets(
      'ReorderableWrap inside a primary scroll view does not share '
      'the PrimaryScrollController (#193)', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: PrimaryScrollController(
        controller: ScrollController(),
        child: Scaffold(
          body: ListView(
            primary: true,
            children: [
              ReorderableWrap(
                onReorder: (o, n) {},
                children: [_box('A'), _box('B')],
              ),
            ],
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    await _drag(tester, 'A', const Offset(90, 0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ReorderableWrap keeps a non-reorderable item in place (#89)',
      (tester) async {
    final items = ['A', 'B', 'C'];
    final moves = <List<int>>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => ReorderableWrap(
            onReorder: (o, n) {
              moves.add([o, n]);
              if (n < items.length) {
                setState(() => items.insert(n, items.removeAt(o)));
              }
            },
            children: [
              for (final i in items) _box(i),
              ReorderableWidget(
                key: const ValueKey('+'),
                reorderable: false,
                child: _box('+'),
              ),
            ],
          ),
        ),
      ),
    ));
    final plus = tester.getTopLeft(find.text('+'));
    await _drag(
        tester,
        'A',
        tester.getCenter(find.text('+')) -
            tester.getCenter(find.text('A')) +
            const Offset(30, 0),
        steps: 30);
    expect(moves.every((m) => m[1] < 3), isTrue, reason: '$moves');
    expect(tester.getTopLeft(find.text('+')), plus);
    await _drag(tester, '+', const Offset(-250, 0));
    expect(tester.getTopLeft(find.text('+')), plus);
  });
}
