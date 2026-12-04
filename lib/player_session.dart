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

/// One player's results on one deal. Games started but not won count as lost.
class DealRecord {
  final int played;
  final int won;

  const DealRecord({this.played = 0, this.won = 0});

  int get lost => played - won;
}

/// Every player's results on one deal, by player name.
class DealHistory {
  final Map<String, DealRecord> byPlayer;

  const DealHistory(this.byPlayer);

  DealRecord? forPlayer(String player) => byPlayer[player];

  /// Other players who have won this deal at least once.
  int otherPlayersWhoWon(String player) => byPlayer.entries
      .where((e) => e.key != player && e.value.won > 0)
      .length;

  /// Other players who have played this deal but never won it.
  int otherPlayersWhoNeverWon(String player) => byPlayer.entries
      .where((e) => e.key != player && e.value.played > 0 && e.value.won == 0)
      .length;

  /// A short ID for a deal, made from the order of the shuffled deck, such as
  /// ["A♠", "10♥", ...]. The same deal always gets the same ID.
  static String idFor(List<String> cardOrder) => base64Url
      .encode(sha256.convert(utf8.encode(cardOrder.join(','))).bytes)
      .substring(0, 22);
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

  /// Results of every player on one deal.
  Future<DealHistory> dealHistory(String dealId);
  Future<void> recordDealPlayed(String dealId, String player);
  Future<void> recordDealWon(String dealId, String player);
}

/// Stores players and their stats on this device with SharedPreferences.
class LocalPlayerRepository implements PlayerRepository {
  static const _playersKey = 'players';
  static const _lastPlayerKey = 'current_player';

  //JSON: {dealId: {player: [played, won]}}
  static const _dealHistoryKey = 'deal_history';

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

    //Remove the player from every deal's history too
    final deals = _loadAllDeals();
    for (final players in deals.values) {
      players.remove(name);
    }
    deals.removeWhere((_, players) => players.isEmpty);
    await _saveAllDeals(deals);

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

  Map<String, Map<String, List<int>>> _loadAllDeals() {
    final json = prefs.getString(_dealHistoryKey);
    if (json == null) return {};
    final decoded = jsonDecode(json) as Map<String, dynamic>;
    return decoded.map((dealId, players) => MapEntry(
        dealId,
        (players as Map<String, dynamic>).map((player, counts) => MapEntry(
            player, (counts as List).map((c) => c as int).toList()))));
  }

  Future<void> _saveAllDeals(Map<String, Map<String, List<int>>> deals) =>
      prefs.setString(_dealHistoryKey, jsonEncode(deals));

  @override
  Future<DealHistory> dealHistory(String dealId) async {
    final players = _loadAllDeals()[dealId] ?? {};
    return DealHistory(players.map((player, counts) =>
        MapEntry(player, DealRecord(played: counts[0], won: counts[1]))));
  }

  @override
  Future<void> recordDealPlayed(String dealId, String player) async {
    final deals = _loadAllDeals();
    final counts = deals.putIfAbsent(dealId, () => {}).putIfAbsent(player, () => [0, 0]);
    counts[0]++;
    await _saveAllDeals(deals);
  }

  @override
  Future<void> recordDealWon(String dealId, String player) async {
    final deals = _loadAllDeals();
    final counts = deals.putIfAbsent(dealId, () => {}).putIfAbsent(player, () => [0, 0]);
    counts[1]++;
    await _saveAllDeals(deals);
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

  /// Call when a deal is dealt. Returns everyone's history on this deal from
  /// before this game, then counts this game as played.
  static Future<DealHistory> startDeal(String dealId) async {
    final history = await repository.dealHistory(dealId);
    final player = currentPlayer.value;
    if (player != null) {
      await repository.recordDealPlayed(dealId, player);
      await recordGamePlayed();
    }
    return history;
  }

  /// Call once when the current player wins [dealId].
  static Future<void> recordDealWon(String dealId) async {
    final player = currentPlayer.value;
    if (player == null) return;
    await repository.recordDealWon(dealId, player);
    await recordGameWon();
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
