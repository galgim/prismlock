import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A round left part-way: the player's own guesses (not the free first row)
/// and the row being filled in.
class SavedRound {
  const SavedRound({
    required this.guesses,
    required this.row,
    required this.cursor,
  });

  final List<List<int>> guesses;
  final List<int?> row;
  final int cursor;
}

/// The player's level, best score and unfinished round, saved on the device.
class Progress {
  Progress({this.level = 1, this.best, this.round});

  static const _levelKey = 'level';
  static const _bestKey = 'best';
  static const _roundKey = 'round';

  int level;

  /// Fewest guesses needed to crack a code, or null before the first win.
  int? best;

  /// The unfinished round on [level], or null to start it fresh.
  SavedRound? round;

  /// Loads saved progress. Falls back to a fresh start if storage fails or
  /// holds junk, so a bad save can never stop the game from opening.
  static Future<Progress> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final level = prefs.getInt(_levelKey) ?? 1;
      final best = prefs.getInt(_bestKey);
      return Progress(
        level: level < 1 ? 1 : level,
        best: best == null || best < 1 ? null : best,
        round: _readRound(prefs, level),
      );
    } catch (e) {
      debugPrint('Could not load progress: $e');
      return Progress();
    }
  }

  /// Null if there is none, it's junk, or it belongs to another level; losing
  /// a half-played round must not cost the player their level.
  static SavedRound? _readRound(SharedPreferences prefs, int level) {
    try {
      final text = prefs.getString(_roundKey);
      if (text == null) return null;
      final json = jsonDecode(text) as Map;
      if (json['level'] != level) return null;
      return SavedRound(
        guesses: [
          for (final g in json['guesses'] as List) List<int>.from(g as List),
        ],
        row: List<int?>.from(json['row'] as List),
        cursor: json['cursor'] as int,
      );
    } catch (e) {
      debugPrint('Could not read the saved round: $e');
      return null;
    }
  }

  /// Remembers an unfinished round; null forgets it.
  Future<void> saveRound(SavedRound? value) async {
    round = value;
    final text = value == null
        ? null
        : jsonEncode({
            'level': level,
            'guesses': value.guesses,
            'row': value.row,
            'cursor': value.cursor,
          });
    try {
      final prefs = await SharedPreferences.getInstance();
      if (text == null) {
        await prefs.remove(_roundKey);
      } else {
        await prefs.setString(_roundKey, text);
      }
    } catch (e) {
      debugPrint('Could not save the round: $e');
    }
  }

  /// Records a win in [steps] guesses, advances the level and saves.
  Future<void> recordWin(int steps) async {
    level++;
    round = null;
    if (best == null || steps < best!) best = steps;
    await _save();
    await saveRound(null);
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_levelKey, level);
      final b = best;
      if (b != null) await prefs.setInt(_bestKey, b);
    } catch (e) {
      // Losing one save is better than crashing mid-game.
      debugPrint('Could not save progress: $e');
    }
  }
}
