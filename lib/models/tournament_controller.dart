import 'dart:async';

import 'package:flutter/foundation.dart';

import 'blind_level.dart';

typedef Clock = DateTime Function();

/// Drives the tournament clock. Time is derived from the wall clock (not by
/// counting ticks) so the countdown never drifts, even if frames are dropped.
class TournamentController extends ChangeNotifier {
  TournamentController({
    required List<BlindLevel> levels,
    this._title = 'Poker Tournament',
    Clock? clock,
    this.tickInterval = const Duration(milliseconds: 200),
  }) : _clock = clock ?? DateTime.now,
       _levels = List.unmodifiable(levels) {
    assert(levels.isNotEmpty);
    _remaining = _levels.first.duration;
  }

  final Clock _clock;
  final Duration tickInterval;

  String _title;
  List<BlindLevel> _levels;
  int _index = 0;
  late Duration _remaining;
  DateTime? _levelEndsAt;
  Timer? _ticker;
  bool _finished = false;

  String get title => _title;
  List<BlindLevel> get levels => _levels;
  int get currentIndex => _index;
  BlindLevel get currentLevel => _levels[_index];
  bool get isRunning => _levelEndsAt != null;
  bool get isFinished => _finished;
  DateTime get now => _clock();

  /// The next level, or null if the current level is the last.
  BlindLevel? get nextLevel =>
      _index + 1 < _levels.length ? _levels[_index + 1] : null;

  /// The next non-break level after the current one, or null.
  BlindLevel? get nextPlayingLevel {
    for (var i = _index + 1; i < _levels.length; i++) {
      if (!_levels[i].isBreak) return _levels[i];
    }
    return null;
  }

  /// 1-based number of the current playing level (breaks are not counted).
  /// For a break, returns the number of the preceding playing level.
  int get playingLevelNumber {
    var n = 0;
    for (var i = 0; i <= _index; i++) {
      if (!_levels[i].isBreak) n++;
    }
    return n;
  }

  /// Time until the next break begins (including the current level's remaining
  /// time), or null if there are no further breaks or we're on one.
  Duration? get timeUntilNextBreak {
    if (currentLevel.isBreak) return null;
    var total = remaining;
    for (var i = _index + 1; i < _levels.length; i++) {
      if (_levels[i].isBreak) return total;
      total += _levels[i].duration;
    }
    return null;
  }

  Duration get remaining {
    final endsAt = _levelEndsAt;
    if (endsAt == null) return _remaining;
    final r = endsAt.difference(_clock());
    return r.isNegative ? Duration.zero : r;
  }

  void start() {
    if (isRunning || _finished) return;
    _levelEndsAt = _clock().add(_remaining);
    _ticker = Timer.periodic(tickInterval, (_) => tick());
    notifyListeners();
  }

  void pause() {
    if (!isRunning) return;
    _remaining = remaining;
    _levelEndsAt = null;
    _ticker?.cancel();
    _ticker = null;
    notifyListeners();
  }

  void toggle() => isRunning ? pause() : start();

  /// Advances levels if the current one has expired. Called by the internal
  /// ticker, and exposed so tests can drive time deterministically.
  @visibleForTesting
  void tick() {
    final endsAt = _levelEndsAt;
    if (endsAt != null) {
      var overflow = _clock().difference(endsAt);
      while (!overflow.isNegative && _levelEndsAt != null) {
        if (_index + 1 >= _levels.length) {
          _finished = true;
          pause();
          _remaining = Duration.zero;
          break;
        }
        _index++;
        final next = _levels[_index].duration;
        _levelEndsAt = _clock().add(next - overflow);
        overflow -= next;
      }
    }
    notifyListeners();
  }

  void nextLevelNow() {
    if (_index + 1 >= _levels.length) return;
    _goTo(_index + 1);
  }

  void previousLevel() {
    if (_index == 0) {
      resetLevel();
      return;
    }
    _goTo(_index - 1);
  }

  /// Restarts the current level's countdown.
  void resetLevel() => _goTo(_index);

  /// Returns to level 1, paused.
  void resetTournament() {
    pause();
    _finished = false;
    _index = 0;
    _remaining = currentLevel.duration;
    notifyListeners();
  }

  /// Adds (or with a negative value, removes) time from the current level.
  void adjustTime(Duration delta) {
    if (_finished) return;
    final endsAt = _levelEndsAt;
    if (endsAt != null) {
      final newEnd = endsAt.add(delta);
      _levelEndsAt = newEnd.isBefore(_clock()) ? _clock() : newEnd;
    } else {
      final r = _remaining + delta;
      _remaining = r.isNegative ? Duration.zero : r;
    }
    notifyListeners();
  }

  /// Replaces the structure. The current level position is kept (clamped), and
  /// its remaining time is capped at the (possibly new) level duration.
  void updateStructure({required List<BlindLevel> levels, String? title}) {
    assert(levels.isNotEmpty);
    if (title != null) _title = title;
    final oldLevel = currentLevel;
    final wasRunning = isRunning;
    final keep = remaining;
    pause();
    _levels = List.unmodifiable(levels);
    _index = _index.clamp(0, _levels.length - 1);
    if (_levels[_index] != oldLevel) {
      final max = currentLevel.duration;
      _remaining = keep > max ? max : keep;
    }
    _finished = false;
    if (wasRunning) start();
    notifyListeners();
  }

  void _goTo(int index) {
    final wasRunning = isRunning;
    pause();
    _finished = false;
    _index = index;
    _remaining = currentLevel.duration;
    if (wasRunning) start();
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
