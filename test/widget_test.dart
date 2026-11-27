import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:poker_blinds_timer/models/blind_level.dart';
import 'package:poker_blinds_timer/models/tournament_controller.dart';
import 'package:poker_blinds_timer/screens/timer_screen.dart';

void main() {
  testWidgets('shows blinds, countdown, clock and responds to keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var now = DateTime(2026, 1, 1, 19, 45, 30);
    final controller = TournamentController(
      levels: const [
        BlindLevel(smallBlind: 100, bigBlind: 200, durationMinutes: 15),
        BlindLevel(smallBlind: 200, bigBlind: 400, durationMinutes: 15),
      ],
      clock: () => now,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TimerScreen(controller: controller, onOpenSettings: () {}),
      ),
    );

    String text(String key) =>
        (tester.widget(find.byKey(Key(key))) as Text).data!;

    expect(text('countdown'), '15:00');
    expect(text('smallBlind'), '100');
    expect(text('bigBlind'), '200');
    expect(text('wallClock'), '7:45:30 PM');

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(controller.isRunning, isTrue);
    now = now.add(const Duration(seconds: 90));
    await tester.pump(const Duration(milliseconds: 300));
    expect(text('countdown'), '13:30');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(text('smallBlind'), '200');
    expect(text('bigBlind'), '400');

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(controller.isRunning, isFalse);

    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
