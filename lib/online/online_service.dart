import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../data/game_store.dart';
import '../engine/ludo_engine.dart';
import 'auth_service.dart';

class OnlineSyncException implements Exception {
  final int? statusCode;
  final String code;
  final String message;

  OnlineSyncException({
    this.statusCode,
    required this.code,
    required this.message,
  });

  bool get isAuthOrRuleRejection => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'OnlineSyncException($code, HTTP $statusCode): $message';
}

class OnlinePlayerInfo {
  final String id;
  final String name;
  final PlayerColor color;

  OnlinePlayerInfo({required this.id, required this.name, required this.color});
}

class OnlineRoom {
  final String code;
  final String hostId;
  final String activeTurnUid;
  final RuleVariant variant;
  final String status; // 'waiting' | 'playing' | 'finished'
  final int stateVersion;
  final Map<PlayerColor, OnlinePlayerInfo> players;
  final Map<String, dynamic>? gameState;

  OnlineRoom({
    required this.code,
    required this.hostId,
    required this.activeTurnUid,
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

  Map<PlayerColor, String> get uidMap => {
        for (final entry in players.entries) entry.key: entry.value.id,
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

    final host = (j['hostId'] ?? '').toString();
    return OnlineRoom(
      code: (j['code'] ?? '').toString(),
      hostId: host,
      activeTurnUid: (j['activeTurnUid'] ?? host).toString(),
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

  static Uri _roomUri(String code, {String subPath = '', String? idToken}) {
    final extra = subPath.isEmpty ? '' : '/$subPath';
    final base = Uri.parse('$_baseUrl/micah_ludo_rooms/$code$extra.json');
    if (idToken == null || idToken.isEmpty) return base;
    return base.replace(queryParameters: {'auth': idToken});
  }

  static void _ensureOk(http.Response res, String action) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    final code = (res.statusCode == 401 || res.statusCode == 403)
        ? 'UNAUTHORIZED'
        : 'HTTP_${res.statusCode}';
    throw OnlineSyncException(
      statusCode: res.statusCode,
      code: code,
      message: '$action failed with HTTP ${res.statusCode}: ${res.body}',
    );
  }

  static Future<OnlineRoom> createRoom({required RuleVariant variant}) async {
    final token = await AuthService.getValidIdToken();
    final uid = GameStore.effectiveUserId;
    final code = (100000 + Random().nextInt(900000)).toString();
    final payload = {
      'code': code,
      'hostId': uid,
      'activeTurnUid': uid,
      'variant': variant.name,
      'status': 'waiting',
      'stateVersion': 0,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'players': {
        PlayerColor.blue.name: {
          'id': uid,
          'name': GameStore.playerName,
        },
      },
    };

    final res = await http
        .put(
          _roomUri(code, idToken: token),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 10));

    _ensureOk(res, 'createRoom');
    return OnlineRoom.fromJson(payload);
  }

  static Future<OnlineRoom?> fetchRoom(String code) async {
    final token = await AuthService.getValidIdToken();
    final res = await http
        .get(_roomUri(code, idToken: token))
        .timeout(const Duration(seconds: 8));

    _ensureOk(res, 'fetchRoom');
    if (res.body.trim() == 'null' || res.body.trim().isEmpty) return null;
    final decoded = jsonDecode(res.body);
    if (decoded is! Map) return null;
    return OnlineRoom.fromJson(Map<String, dynamic>.from(decoded));
  }

  static Future<({OnlineRoom room, PlayerColor assignedColor})> joinRoom(String code) async {
    final token = await AuthService.getValidIdToken();
    final uid = GameStore.effectiveUserId;
    final room = await fetchRoom(code);
    if (room == null || room.status != 'waiting') {
      throw StateError('NOT_FOUND');
    }

    for (final entry in room.players.entries) {
      if (entry.value.id == uid) {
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
          _roomUri(code, subPath: 'players/${freeColor.name}', idToken: token),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'id': uid,
            'name': GameStore.playerName,
          }),
        )
        .timeout(const Duration(seconds: 8));

    _ensureOk(res, 'joinRoom');

    final updated = await fetchRoom(code);
    if (updated == null) throw StateError('NOT_FOUND');
    return (room: updated, assignedColor: freeColor);
  }

  static Future<void> startRoom(String code, {String? firstTurnUid}) async {
    final token = await AuthService.getValidIdToken();
    final body = <String, dynamic>{
      'status': 'playing',
      if (firstTurnUid != null && firstTurnUid.isNotEmpty) 'activeTurnUid': firstTurnUid,
    };

    final res = await http
        .patch(
          _roomUri(code, idToken: token),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 8));

    _ensureOk(res, 'startRoom');
  }

  static Future<int> pushGameState({
    required String code,
    required int version,
    int? expectedVersion,
    String? activeTurnUid,
    required Map<String, dynamic> gameState,
    bool finished = false,
  }) async {
    if (expectedVersion != null && version != expectedVersion + 1) {
      throw OnlineSyncException(
        code: 'VERSION_MISMATCH',
        message: 'Expected version ${expectedVersion + 1}, got $version.',
      );
    }

    final token = await AuthService.getValidIdToken();
    final payload = <String, dynamic>{
      'stateVersion': version,
      'status': finished ? 'finished' : 'playing',
      'gameState': gameState,
      if (activeTurnUid != null && activeTurnUid.isNotEmpty) 'activeTurnUid': activeTurnUid,
    };

    final res = await http
        .patch(
          _roomUri(code, idToken: token),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 8));

    _ensureOk(res, 'pushGameState');
    return version;
  }
}
