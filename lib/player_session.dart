import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Game statistics for one player.
class PlayerStats {
  final int gamesPlayed;
  final int gamesWon;

  const PlayerStats({this.gamesPlayed = 0, this.gamesWon = 0});

  PlayerStats copyWith({int? gamesPlayed, int? gamesWon}) => PlayerStats(
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      gamesWon: gamesWon ?? this.gamesWon);
}

/// Where players and their statistics are kept.
///
/// [LocalPlayerRepository] keeps everything on this device. To move to cloud
/// accounts later (for example Firebase Auth + Firestore), write another class
/// that implements this interface and pass it to [PlayerSession.init] in
/// main.dart. The game and Settings screens only talk to [PlayerSession], so
/// they will not need to change.
abstract class PlayerRepository {
  Future<List<String>> listPlayers();
  Future<void> addPlayer(String name, String password);
  Future<void> removePlayer(String name);

  /// False for players created before passwords were added (v1.8).
  Future<bool> hasPassword(String name);
  Future<bool> checkPassword(String name, String password);
  Future<void> setPassword(String name, String password);

  /// The player who was signed in last time, so the app can skip the login
  /// screen on the next launch.
  Future<String?> lastSignedInPlayer();
  Future<void> setLastSignedInPlayer(String? name);

  Future<PlayerStats> loadStats(String player);
  Future<void> saveStats(String player, PlayerStats stats);
}

/// Stores players and their stats on this device with SharedPreferences.
class LocalPlayerRepository implements PlayerRepository {
  static const _playersKey = 'players';
  static const _lastPlayerKey = 'current_player';

  //Stats saved before player profiles existed
  static const _legacyPlayedKey = 'num_games_played';
  static const _legacyWonKey = 'num_games_won';

  final SharedPreferences prefs;

  LocalPlayerRepository(this.prefs);

  String _playedKey(String player) => 'player/$player/num_games_played';
  String _wonKey(String player) => 'player/$player/num_games_won';
  String _passwordKey(String player) => 'player/$player/password';

  //Passwords are never stored. A random salt and a slow SHA-256 hash of the
  //salt and password are stored instead, as "salt:hash".
  static const _hashRounds = 10000;

  static String _newSalt() {
    final random = Random.secure();
    return base64.encode(List<int>.generate(16, (_) => random.nextInt(256)));
  }

  static String _hash(String salt, String password) {
    final input = utf8.encode('$salt:$password');
    var digest = sha256.convert(input);
    for (var i = 1; i < _hashRounds; i++) {
      digest = sha256.convert([...digest.bytes, ...input]);
    }
    return base64.encode(digest.bytes);
  }

  @override
  Future<List<String>> listPlayers() async =>
      prefs.getStringList(_playersKey)?.toList() ?? [];

  @override
  Future<void> addPlayer(String name, String password) async {
    final players = await listPlayers();
    if (players.contains(name)) return;
    await setPassword(name, password);

    //The first player created keeps the stats recorded before profiles existed
    if (players.isEmpty &&
        (prefs.containsKey(_legacyPlayedKey) ||
            prefs.containsKey(_legacyWonKey))) {
      await saveStats(
          name,
          PlayerStats(
              gamesPlayed: prefs.getInt(_legacyPlayedKey) ?? 0,
              gamesWon: prefs.getInt(_legacyWonKey) ?? 0));
      await prefs.remove(_legacyPlayedKey);
      await prefs.remove(_legacyWonKey);
    }

    players.add(name);
    await prefs.setStringList(_playersKey, players);
  }

  @override
  Future<void> removePlayer(String name) async {
    final players = await listPlayers();
    players.remove(name);
    await prefs.setStringList(_playersKey, players);
    await prefs.remove(_playedKey(name));
    await prefs.remove(_wonKey(name));
    await prefs.remove(_passwordKey(name));
    if (prefs.getString(_lastPlayerKey) == name) {
      await prefs.remove(_lastPlayerKey);
    }
  }

  @override
  Future<bool> hasPassword(String name) async =>
      prefs.containsKey(_passwordKey(name));

  @override
  Future<bool> checkPassword(String name, String password) async {
    final stored = prefs.getString(_passwordKey(name));
    if (stored == null) return false;
    final separator = stored.indexOf(':');
    if (separator < 0) return false;
    final salt = stored.substring(0, separator);
    return stored.substring(separator + 1) == _hash(salt, password);
  }

  @override
  Future<void> setPassword(String name, String password) async {
    final salt = _newSalt();
    await prefs.setString(_passwordKey(name), '$salt:${_hash(salt, password)}');
  }

  @override
  Future<String?> lastSignedInPlayer() async => prefs.getString(_lastPlayerKey);

  @override
  Future<void> setLastSignedInPlayer(String? name) async {
    if (name == null) {
      await prefs.remove(_lastPlayerKey);
    } else {
      await prefs.setString(_lastPlayerKey, name);
    }
  }

  @override
  Future<PlayerStats> loadStats(String player) async => PlayerStats(
      gamesPlayed: prefs.getInt(_playedKey(player)) ?? 0,
      gamesWon: prefs.getInt(_wonKey(player)) ?? 0);

  @override
  Future<void> saveStats(String player, PlayerStats stats) async {
    await prefs.setInt(_playedKey(player), stats.gamesPlayed);
    await prefs.setInt(_wonKey(player), stats.gamesWon);
  }
}

/// Who is signed in, and the stats calls the rest of the app uses.
class PlayerSession {
  static late PlayerRepository repository;

  /// The signed-in player, or null when no one is signed in.
  static final ValueNotifier<String?> currentPlayer = ValueNotifier(null);

  static Future<void> init(PlayerRepository repo) async {
    repository = repo;
    final last = await repo.lastSignedInPlayer();
    final players = await repo.listPlayers();
    currentPlayer.value =
        (last != null && players.contains(last)) ? last : null;
  }

  /// Signs in if the password is right. Returns false if it is wrong.
  static Future<bool> signIn(String name, String password) async {
    if (!await repository.checkPassword(name, password)) return false;
    await repository.setLastSignedInPlayer(name);
    currentPlayer.value = name;
    return true;
  }

  static Future<void> signOut() async {
    await repository.setLastSignedInPlayer(null);
    currentPlayer.value = null;
  }

  static Future<PlayerStats> stats() async {
    final player = currentPlayer.value;
    if (player == null) return const PlayerStats();
    return repository.loadStats(player);
  }

  static Future<void> recordGamePlayed() async {
    final player = currentPlayer.value;
    if (player == null) return;
    final s = await repository.loadStats(player);
    await repository.saveStats(
        player, s.copyWith(gamesPlayed: s.gamesPlayed + 1));
  }

  static Future<void> recordGameWon() async {
    final player = currentPlayer.value;
    if (player == null) return;
    final s = await repository.loadStats(player);
    await repository.saveStats(player, s.copyWith(gamesWon: s.gamesWon + 1));
  }

  /// Stats for every player added together.
  static Future<PlayerStats> allPlayersStats() async {
    int played = 0;
    int won = 0;
    for (final player in await repository.listPlayers()) {
      final s = await repository.loadStats(player);
      played += s.gamesPlayed;
      won += s.gamesWon;
    }
    return PlayerStats(gamesPlayed: played, gamesWon: won);
  }

  static Future<void> resetStats() async {
    final player = currentPlayer.value;
    if (player == null) return;
    await repository.saveStats(player, const PlayerStats());
  }
}
