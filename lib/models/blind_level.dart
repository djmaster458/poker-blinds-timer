import 'dart:math' as math;

/// A single level in a tournament structure. A level is either a playing
/// level with blinds (and optional ante) or a break.
class BlindLevel {
  const BlindLevel({
    required this.smallBlind,
    required this.bigBlind,
    this.ante = 0,
    required this.durationMinutes,
  }) : isBreak = false;

  const BlindLevel.breakLevel({required this.durationMinutes})
    : smallBlind = 0,
      bigBlind = 0,
      ante = 0,
      isBreak = true;

  final int smallBlind;
  final int bigBlind;
  final int ante;
  final int durationMinutes;
  final bool isBreak;

  Duration get duration => Duration(minutes: durationMinutes);

  Map<String, dynamic> toJson() => {
    'smallBlind': smallBlind,
    'bigBlind': bigBlind,
    'ante': ante,
    'durationMinutes': durationMinutes,
    'isBreak': isBreak,
  };

  factory BlindLevel.fromJson(Map<String, dynamic> json) {
    final minutes = (json['durationMinutes'] as num).toInt();
    if (json['isBreak'] == true) {
      return BlindLevel.breakLevel(durationMinutes: minutes);
    }
    return BlindLevel(
      smallBlind: (json['smallBlind'] as num).toInt(),
      bigBlind: (json['bigBlind'] as num).toInt(),
      ante: (json['ante'] as num?)?.toInt() ?? 0,
      durationMinutes: minutes,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BlindLevel &&
      other.smallBlind == smallBlind &&
      other.bigBlind == bigBlind &&
      other.ante == ante &&
      other.durationMinutes == durationMinutes &&
      other.isBreak == isBreak;

  @override
  int get hashCode =>
      Object.hash(smallBlind, bigBlind, ante, durationMinutes, isBreak);

  @override
  String toString() => isBreak
      ? 'Break(${durationMinutes}m)'
      : 'Level($smallBlind/$bigBlind ante $ante, ${durationMinutes}m)';
}

/// A standard home-game structure used when nothing has been configured.
List<BlindLevel> defaultLevels() {
  const pairs = [
    [25, 50],
    [50, 100],
    [75, 150],
    [100, 200],
    null,
    [150, 300],
    [200, 400],
    [300, 600],
    [400, 800],
    null,
    [500, 1000],
    [600, 1200],
    [800, 1600],
    [1000, 2000],
    null,
    [1500, 3000],
    [2000, 4000],
    [3000, 6000],
    [4000, 8000],
    [5000, 10000],
  ];
  return [
    for (final p in pairs)
      p == null
          ? const BlindLevel.breakLevel(durationMinutes: 10)
          : BlindLevel(smallBlind: p[0], bigBlind: p[1], durationMinutes: 20),
  ];
}

/// Rounds [value] to a "nice" chip amount (e.g. 37 -> 40, 1800 -> 2000).
int niceRound(num value) {
  if (value <= 0) return 0;
  if (value < 10) return value.round();
  const steps = [1.0, 1.2, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0, 6.0, 8.0, 10.0];
  final magnitude = math.pow(10, (math.log(value) / math.ln10).floor());
  final normalized = value / magnitude;
  var best = steps.first;
  for (final s in steps) {
    if ((s - normalized).abs() < (best - normalized).abs()) best = s;
  }
  return (best * magnitude).round();
}

/// Generates a blind progression.
///
/// Each level's small blind grows by [multiplier] (rounded to a nice value and
/// always strictly increasing). The big blind is twice the small blind. When
/// [anteFromLevel] is > 0, an ante equal to the big blind is added from that
/// (1-based, playing) level onward. A break is inserted after every
/// [breakEvery] playing levels when [breakEvery] > 0.
List<BlindLevel> generateLevels({
  required int startingSmallBlind,
  required double multiplier,
  required int levelCount,
  required int levelMinutes,
  int breakEvery = 0,
  int breakMinutes = 10,
  int anteFromLevel = 0,
}) {
  final levels = <BlindLevel>[];
  var sb = startingSmallBlind.toDouble();
  var lastSb = 0;
  for (var i = 1; i <= levelCount; i++) {
    var rounded = i == 1 ? startingSmallBlind : niceRound(sb);
    if (rounded <= lastSb) rounded = niceRound(lastSb * 1.25);
    if (rounded <= lastSb) rounded = lastSb + 1;
    final bb = rounded * 2;
    levels.add(
      BlindLevel(
        smallBlind: rounded,
        bigBlind: bb,
        ante: anteFromLevel > 0 && i >= anteFromLevel ? bb : 0,
        durationMinutes: levelMinutes,
      ),
    );
    lastSb = rounded;
    sb = rounded * multiplier;
    if (breakEvery > 0 && i % breakEvery == 0 && i < levelCount) {
      levels.add(BlindLevel.breakLevel(durationMinutes: breakMinutes));
    }
  }
  return levels;
}
