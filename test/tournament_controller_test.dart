import 'package:flutter_test/flutter_test.dart';
import 'package:poker_blinds_timer/format.dart';
import 'package:poker_blinds_timer/models/blind_level.dart';
import 'package:poker_blinds_timer/models/tournament_controller.dart';

void main() {
  late DateTime now;
  late TournamentController c;

  const levels = [
    BlindLevel(smallBlind: 25, bigBlind: 50, durationMinutes: 10),
    BlindLevel(smallBlind: 50, bigBlind: 100, durationMinutes: 10),
    BlindLevel.breakLevel(durationMinutes: 5),
    BlindLevel(smallBlind: 100, bigBlind: 200, ante: 200, durationMinutes: 10),
  ];

  setUp(() {
    now = DateTime(2026, 1, 1, 20);
    c = TournamentController(levels: levels, clock: () => now);
  });
  tearDown(() => c.dispose());

  test('counts down from wall clock and pauses', () {
    c.start();
    now = now.add(const Duration(minutes: 3));
    expect(c.remaining, const Duration(minutes: 7));
    c.pause();
    now = now.add(const Duration(minutes: 5));
    expect(c.remaining, const Duration(minutes: 7));
  });

  test('auto-advances with overflow, skipping across multiple levels', () {
    c.start();
    now = now.add(const Duration(minutes: 22));
    c.tick();
    expect(c.currentIndex, 2);
    expect(c.currentLevel.isBreak, isTrue);
    expect(c.remaining, const Duration(minutes: 3));
    expect(c.isRunning, isTrue);
  });

  test('finishes and stops at the end of the last level', () {
    c.start();
    now = now.add(const Duration(hours: 2));
    c.tick();
    expect(c.currentIndex, 3);
    expect(c.isFinished, isTrue);
    expect(c.isRunning, isFalse);
    expect(c.remaining, Duration.zero);
  });

  test('manual navigation, time adjustment and info getters', () {
    c.adjustTime(const Duration(minutes: -15));
    expect(c.remaining, Duration.zero);
    c.adjustTime(const Duration(minutes: 2));
    expect(c.remaining, const Duration(minutes: 2));
    expect(c.timeUntilNextBreak, const Duration(minutes: 12));

    c.nextLevelNow();
    c.nextLevelNow();
    expect(c.currentLevel.isBreak, isTrue);
    expect(c.playingLevelNumber, 2);
    expect(c.nextPlayingLevel?.smallBlind, 100);
    c.nextLevelNow();
    expect(c.playingLevelNumber, 3);
    c.nextLevelNow(); // already last: no-op
    expect(c.currentIndex, 3);
    c.previousLevel();
    expect(c.currentIndex, 2);
    expect(c.remaining, const Duration(minutes: 5));
  });

  test('updateStructure keeps position and caps remaining time', () {
    c.nextLevelNow();
    c.updateStructure(
      levels: const [
        BlindLevel(smallBlind: 10, bigBlind: 20, durationMinutes: 15),
        BlindLevel(smallBlind: 20, bigBlind: 40, durationMinutes: 4),
      ],
      title: 'Friday Game',
    );
    expect(c.title, 'Friday Game');
    expect(c.currentIndex, 1);
    expect(c.remaining, const Duration(minutes: 4));
  });

  test(
    'generateLevels produces strictly increasing nice blinds with breaks',
    () {
      final g = generateLevels(
        startingSmallBlind: 25,
        multiplier: 1.5,
        levelCount: 12,
        levelMinutes: 20,
        breakEvery: 4,
        anteFromLevel: 5,
      );
      final playing = g.where((l) => !l.isBreak).toList();
      expect(playing, hasLength(12));
      expect(g.where((l) => l.isBreak), hasLength(2));
      expect(g[4].isBreak, isTrue);
      expect(playing.first.smallBlind, 25);
      for (var i = 1; i < playing.length; i++) {
        expect(playing[i].smallBlind, greaterThan(playing[i - 1].smallBlind));
        expect(playing[i].bigBlind, playing[i].smallBlind * 2);
      }
      expect(playing[3].ante, 0);
      expect(playing[4].ante, playing[4].bigBlind);
    },
  );

  test('formatting helpers', () {
    expect(formatCountdown(const Duration(minutes: 20)), '20:00');
    expect(formatCountdown(const Duration(milliseconds: 59001)), '1:00');
    expect(formatCountdown(const Duration(hours: 1, seconds: 5)), '1:00:05');
    expect(formatClock(DateTime(2026, 1, 1, 0, 5, 9)), '12:05:09 AM');
    expect(formatClock(DateTime(2026, 1, 1, 21, 30)), '9:30:00 PM');
    expect(formatChips(1500000), '1,500,000');
    expect(niceRound(37), 40);
    expect(niceRound(1800), 2000);
  });
}
