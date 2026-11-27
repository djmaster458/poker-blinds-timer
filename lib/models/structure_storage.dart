import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'blind_level.dart';

class TournamentStructure {
  const TournamentStructure({required this.title, required this.levels});

  final String title;
  final List<BlindLevel> levels;

  static TournamentStructure get defaults =>
      TournamentStructure(title: 'Poker Tournament', levels: defaultLevels());
}

/// Persists the tournament structure (localStorage on web, a file on Linux).
class StructureStorage {
  static const _key = 'tournament_structure_v1';

  Future<TournamentStructure> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return TournamentStructure.defaults;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final levels = (json['levels'] as List)
          .map((e) => BlindLevel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (levels.isEmpty) return TournamentStructure.defaults;
      return TournamentStructure(
        title: json['title'] as String? ?? 'Poker Tournament',
        levels: levels,
      );
    } catch (_) {
      return TournamentStructure.defaults;
    }
  }

  Future<void> save(TournamentStructure structure) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'title': structure.title,
        'levels': structure.levels.map((l) => l.toJson()).toList(),
      }),
    );
  }
}
