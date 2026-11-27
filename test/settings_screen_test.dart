import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:poker_blinds_timer/models/blind_level.dart';
import 'package:poker_blinds_timer/models/structure_storage.dart';
import 'package:poker_blinds_timer/screens/settings_screen.dart';

void main() {
  Future<TournamentStructure? Function()> openEditor(
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    TournamentStructure? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.push(
                context,
                MaterialPageRoute<TournamentStructure>(
                  builder: (_) => const SettingsScreen(
                    initial: TournamentStructure(
                      title: 'Home Game',
                      levels: [
                        BlindLevel(
                          smallBlind: 25,
                          bigBlind: 50,
                          durationMinutes: 20,
                        ),
                        BlindLevel.breakLevel(durationMinutes: 10),
                      ],
                    ),
                  ),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return () => result;
  }

  testWidgets('editing small blind updates big blind; save returns levels', (
    tester,
  ) async {
    final result = await openEditor(tester);

    await tester.enterText(find.widgetWithText(TextField, '25'), '30');
    await tester.pump();
    expect(find.widgetWithText(TextField, '60'), findsOneWidget);

    await tester.tap(find.text('Add level'));
    await tester.pump();
    await tester.tap(find.text('Save (Ctrl+S)'));
    await tester.pumpAndSettle();

    expect(result()!.title, 'Home Game');
    expect(result()!.levels, const [
      BlindLevel(smallBlind: 30, bigBlind: 60, durationMinutes: 20),
      BlindLevel.breakLevel(durationMinutes: 10),
      BlindLevel(smallBlind: 40, bigBlind: 80, durationMinutes: 20),
    ]);
  });

  testWidgets('invalid level blocks save', (tester) async {
    final result = await openEditor(tester);

    await tester.enterText(find.widgetWithText(TextField, '50'), '10');
    await tester.tap(find.text('Save (Ctrl+S)'));
    await tester.pumpAndSettle();

    expect(find.text('Big blind must be at least the small blind'), findsOne);
    expect(result(), isNull);
  });

  testWidgets('generator replaces the structure', (tester) async {
    final result = await openEditor(tester);

    await tester.tap(find.text('Generate…'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Number of levels'),
      '6',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Generate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save (Ctrl+S)'));
    await tester.pumpAndSettle();

    final levels = result()!.levels;
    expect(levels.where((l) => !l.isBreak), hasLength(6));
    expect(levels[4].isBreak, isTrue);
  });
}
