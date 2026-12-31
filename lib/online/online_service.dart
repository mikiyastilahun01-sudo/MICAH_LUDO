import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../data/game_store.dart';
import '../engine/ludo_engine.dart';

class OnlinePlayerInfo {
  final String id;
  final String name;
  final PlayerColor color;

  OnlinePlayerInfo({required this.id, required this.name, required this.color});
}

class OnlineRoom {
  final String code;
  final String hostId;
  final RuleVariant variant;
  final String status; // 'waiting' | 'playing' | 'finished'
  final int stateVersion;
  final Map<PlayerColor, OnlinePlayerInfo> players;
  final Map<String, dynamic>? gameState;

  OnlineRoom({
    required this.code,
    required this.hostId,
    required this.variant,
    required this.status,
    required this.stateVersion,
    required this.players,
    this.gameState,
  });

  List<PlayerColor> get orderedColors {
    const clockwise = [PlayerColor.blue, PlayerColor.red, PlayerColor.green, PlayerColor.yellow];
    return clockwise.where((c) => players.containsKey(c)).toList();
  }

  Map<PlayerColor, String> get nameMap => {
        for (final entry in players.entries) entry.key: entry.value.name,
      };

  static PlayerColor _parseColor(String name) =>
      PlayerColor.values.firstWhere((e) => e.name == name, orElse: () => PlayerColor.blue);

  factory OnlineRoom.fromJson(Map<String, dynamic> j) {
    final rawPlayers = Map<String, dynamic>.from(j['players'] ?? {});
    final parsedPlayers = <PlayerColor, OnlinePlayerInfo>{};
    for (final entry in rawPlayers.entries) {
      final col = _parseColor(entry.key);
      final pMap = Map<String, dynamic>.from(entry.value ?? {});
      parsedPlayers[col] = OnlinePlayerInfo(
        id: (pMap['id'] ?? '').toString(),
        name: (pMap['name'] ?? col.name.toUpperCase()).toString(),
        color: col,
      );
    }

    return OnlineRoom(
      code: (j['code'] ?? '').toString(),
      hostId: (j['hostId'] ?? '').toString(),
      variant: j['variant'] == 'quick' ? RuleVariant.quick : RuleVariant.classic,
      status: (j['status'] ?? 'waiting').toString(),
      stateVersion: (j['stateVersion'] as num?)?.toInt() ?? 0,
      players: parsedPlayers,
      gameState: j['gameState'] != null ? Map<String, dynamic>.from(j['gameState']) : null,
    );
  }
}

class OnlineService {
  static const List<PlayerColor> _joinOrder = [
    PlayerColor.blue,
    PlayerColor.green,
    PlayerColor.red,
    PlayerColor.yellow,
  ];

  static String get _baseUrl => GameStore.onlineDbUrl.trim().replaceAll(RegExp(r'/+$'), '');

  static Uri _roomUri(String code, [String subPath = '']) {
    final extra = subPath.isEmpty ? '' : '/$subPath';
    return Uri.parse('$_baseUrl/micah_ludo_rooms/$code$extra.json');
  }

  static Future<OnlineRoom> createRoom({required RuleVariant variant}) async {
    final code = (100000 + Random().nextInt(900000)).toString();
    final payload = {
      'code': code,
      'hostId': GameStore.localClientId,
      'variant': variant.name,
      'status': 'waiting',
      'stateVersion': 0,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'players': {
        PlayerColor.blue.name: {
          'id': GameStore.localClientId,
          'name': GameStore.playerName,
        },
      },
    };

    final res = await http
        .put(
          _roomUri(code),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}');
    }
    return OnlineRoom.fromJson(payload);
  }

  static Future<OnlineRoom?> fetchRoom(String code) async {
    final res = await http.get(_roomUri(code)).timeout(const Duration(seconds: 8));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}');
    }
    if (res.body.trim() == 'null' || res.body.trim().isEmpty) return null;
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) return null;
    return OnlineRoom.fromJson(Map<String, dynamic>.from(decoded));
  }

  static Future<({OnlineRoom room, PlayerColor assignedColor})> joinRoom(String code) async {
    final room = await fetchRoom(code);
    if (room == null || room.status != 'waiting') {
      throw StateError('NOT_FOUND');
    }

    // ቀድሞ የገባ ከሆነ ያንኑ ቀለም መልስ
    for (final entry in room.players.entries) {
      if (entry.value.id == GameStore.localClientId) {
        return (room: room, assignedColor: entry.key);
      }
    }

    PlayerColor? freeColor;
    for (final c in _joinOrder) {
      if (!room.players.containsKey(c)) {
        freeColor = c;
        break;
      }
    }
    if (freeColor == null) throw StateError('ROOM_FULL');

    final res = await http
        .put(
          _roomUri(code, 'players/${freeColor.name}'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'id': GameStore.localClientId,
            'name': GameStore.playerName,
          }),
        )
        .timeout(const Duration(seconds: 8));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}');
    }

    final updated = await fetchRoom(code);
    if (updated == null) throw StateError('NOT_FOUND');
    return (room: updated, assignedColor: freeColor);
  }

  static Future<void> startRoom(String code) async {
    final res = await http
        .patch(
          _roomUri(code),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'status': 'playing'}),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}');
    }
  }

  static Future<void> pushGameState({
    required String code,
    required int version,
    required Map<String, dynamic> gameState,
    bool finished = false,
  }) async {
    await http
        .patch(
          _roomUri(code),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'stateVersion': version,
            'status': finished ? 'finished' : 'playing',
            'gameState': gameState,
          }),
        )
        .timeout(const Duration(seconds: 8));
  }
}
