import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../engine/ludo_engine.dart';

enum AppLang { en, am }

class SavedMatchSnapshot {
  final GameMode mode;
  final RuleVariant variant;
  final AiDifficulty aiDifficulty;
  final List<PlayerColor> activePlayers;
  final Set<PlayerColor> bots;
  final Map<PlayerColor, String> customNames;
  final Map<PlayerColor, List<int>> tokenProgress;
  final Map<PlayerColor, int> captures;
  final int currentTurnIdx;
  final int diceValue;

  SavedMatchSnapshot({
    required this.mode,
    required this.variant,
    required this.aiDifficulty,
    required this.activePlayers,
    required this.bots,
    required this.customNames,
    required this.tokenProgress,
    required this.captures,
    required this.currentTurnIdx,
    required this.diceValue,
  });

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'variant': variant.name,
        'aiDifficulty': aiDifficulty.name,
        'activePlayers': activePlayers.map((e) => e.name).toList(),
        'bots': bots.map((e) => e.name).toList(),
        'customNames': {for (final e in customNames.entries) e.key.name: e.value},
        'tokenProgress': {for (final e in tokenProgress.entries) e.key.name: e.value},
        'captures': {for (final e in captures.entries) e.key.name: e.value},
        'currentTurnIdx': currentTurnIdx,
        'diceValue': diceValue,
      };

  static PlayerColor _parseColor(String s) =>
      PlayerColor.values.firstWhere((e) => e.name == s, orElse: () => PlayerColor.blue);

  factory SavedMatchSnapshot.fromJson(Map<String, dynamic> j) {
    final active = (j['activePlayers'] as List).map((e) => _parseColor(e.toString())).toList();
    final botSet = (j['bots'] as List).map((e) => _parseColor(e.toString())).toSet();
    final rawNames = Map<String, dynamic>.from(j['customNames'] ?? {});
    final rawProg = Map<String, dynamic>.from(j['tokenProgress'] ?? {});
    final rawCaps = Map<String, dynamic>.from(j['captures'] ?? {});

    return SavedMatchSnapshot(
      mode: GameMode.values.firstWhere((e) => e.name == j['mode'], orElse: () => GameMode.classic),
      variant: RuleVariant.values.firstWhere((e) => e.name == j['variant'], orElse: () => RuleVariant.classic),
      aiDifficulty: AiDifficulty.values.firstWhere(
        (e) => e.name == j['aiDifficulty'],
        orElse: () => AiDifficulty.medium,
      ),
      activePlayers: active,
      bots: botSet,
      customNames: {for (final e in rawNames.entries) _parseColor(e.key): e.value.toString()},
      tokenProgress: {
        for (final e in rawProg.entries)
          _parseColor(e.key): (e.value as List).map((n) => (n as num).toInt()).toList(),
      },
      captures: {for (final e in rawCaps.entries) _parseColor(e.key): (e.value as num).toInt()},
      currentTurnIdx: (j['currentTurnIdx'] as num?)?.toInt() ?? 0,
      diceValue: (j['diceValue'] as num?)?.toInt() ?? 6,
    );
  }
}

class GameStore {
  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);
  static SharedPreferences? _prefs;

  static const String defaultOnlineDbUrl = 'https://micah-ludo-default-rtdb.firebaseio.com';
  // ከFirebase Project Settings -> General -> Web API Key ካገኘህ እዚህ በቋሚነት ማስገባት ትችላለህ
  static const String defaultFirebaseWebApiKey = 'AIzaSyA8jnYzjYlU3tNm6aeSDYiP70lVLTW2rZ0';


  static AppLang lang = AppLang.en;

  // Player Profile
  static String playerName = 'Player Name 1';
  static String flagEmoji = '🇪🇹';
  static int level = 2;
  static int xp = 40;
  static int coins = 12500;
  static int diamonds = 250;
  static int totalWins = 0;

  // Settings & Online
  static AiDifficulty _selectedAi = AiDifficulty.medium;
  static String _lastDailyDate = '';
  static bool hapticsEnabled = true;
  static bool sfxEnabled = true;
  static bool musicEnabled = true;

  static String onlineDbUrl = defaultOnlineDbUrl;
  static String firebaseWebApiKey = defaultFirebaseWebApiKey;
  static String localClientId = '';

  // Firebase Auth Session
  static String authUid = '';
  static String authIdToken = '';
  static String authRefreshToken = '';
  static int authExpiresAtMs = 0;

  static SavedMatchSnapshot? _savedMatch;

  static AiDifficulty get selectedAi => _selectedAi;
  static set selectedAi(AiDifficulty value) {
    _selectedAi = value;
    save();
  }

  static SavedMatchSnapshot? get savedMatch => _savedMatch;
  static set savedMatch(SavedMatchSnapshot? value) {
    _savedMatch = value;
    save();
  }

  static bool get dailyClaimed => _lastDailyDate == _todayKey();
  static set dailyClaimed(bool claimed) {
    _lastDailyDate = claimed ? _todayKey() : '';
    save();
  }

  static bool get isQuickModeUnlocked => totalWins >= 2;
  static bool get hasSavedMatch => _savedMatch != null;
  static bool get isOnlineConfigured =>
      onlineDbUrl.trim().toLowerCase().startsWith('https://');
  static bool get hasFirebaseAuthConfig => firebaseWebApiKey.trim().isNotEmpty;
  static bool get isAuthenticated => authUid.isNotEmpty && authIdToken.isNotEmpty;
  static String get effectiveUserId => authUid.isNotEmpty ? authUid : localClientId;
  static double get xpRatio => (xp.clamp(0, 100)) / 100.0;

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;

    lang = p.getString('lang') == 'am' ? AppLang.am : AppLang.en;
    playerName = p.getString('playerName') ?? 'Mickyas T';
    flagEmoji = p.getString('flagEmoji') ?? '🇪🇹';
    level = p.getInt('level') ?? 2;
    xp = p.getInt('xp') ?? 40;
    coins = p.getInt('coins') ?? 12500;
    diamonds = p.getInt('diamonds') ?? 250;
    totalWins = p.getInt('totalWins') ?? 0;
    _lastDailyDate = p.getString('lastDailyDate') ?? '';
    hapticsEnabled = p.getBool('hapticsEnabled') ?? true;
    sfxEnabled = p.getBool('sfxEnabled') ?? true;
    musicEnabled = p.getBool('musicEnabled') ?? true;

    final savedUrl = (p.getString('onlineDbUrl') ?? '').trim();
    onlineDbUrl = savedUrl.isEmpty ? defaultOnlineDbUrl : savedUrl;

    final savedApiKey = (p.getString('firebaseWebApiKey') ?? '').trim();
    firebaseWebApiKey = savedApiKey.isEmpty ? defaultFirebaseWebApiKey : savedApiKey;

    authUid = p.getString('authUid') ?? '';
    authIdToken = p.getString('authIdToken') ?? '';
    authRefreshToken = p.getString('authRefreshToken') ?? '';
    authExpiresAtMs = p.getInt('authExpiresAtMs') ?? 0;

    final aiName = p.getString('selectedAi');
    _selectedAi = AiDifficulty.values.firstWhere(
      (e) => e.name == aiName,
      orElse: () => AiDifficulty.medium,
    );

    localClientId = p.getString('localClientId') ?? '';
    if (localClientId.isEmpty) {
      localClientId = 'micah_${100000 + Random().nextInt(899999)}';
      await p.setString('localClientId', localClientId);
    }

    final rawMatch = p.getString('savedMatch');
    if (rawMatch != null && rawMatch.isNotEmpty) {
      try {
        _savedMatch = SavedMatchSnapshot.fromJson(
          Map<String, dynamic>.from(jsonDecode(rawMatch)),
        );
      } catch (_) {
        _savedMatch = null;
      }
    }
  }

  static Future<void> save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setString('lang', lang.name);
    await p.setString('playerName', playerName);
    await p.setString('flagEmoji', flagEmoji);
    await p.setInt('level', level);
    await p.setInt('xp', xp);
    await p.setInt('coins', coins);
    await p.setInt('diamonds', diamonds);
    await p.setInt('totalWins', totalWins);
    await p.setString('lastDailyDate', _lastDailyDate);
    await p.setBool('hapticsEnabled', hapticsEnabled);
    await p.setBool('sfxEnabled', sfxEnabled);
    await p.setBool('musicEnabled', musicEnabled);
    await p.setString('selectedAi', _selectedAi.name);
    await p.setString('onlineDbUrl', onlineDbUrl.trim());
    await p.setString('firebaseWebApiKey', firebaseWebApiKey.trim());
    await p.setString('authUid', authUid);
    await p.setString('authIdToken', authIdToken);
    await p.setString('authRefreshToken', authRefreshToken);
    await p.setInt('authExpiresAtMs', authExpiresAtMs);
    if (_savedMatch != null) {
      await p.setString('savedMatch', jsonEncode(_savedMatch!.toJson()));
    } else {
      await p.remove('savedMatch');
    }
  }

  static Future<void> setAuthSession({
    required String uid,
    required String idToken,
    required String refreshToken,
    required int expiresAtMs,
  }) async {
    authUid = uid;
    authIdToken = idToken;
    authRefreshToken = refreshToken;
    authExpiresAtMs = expiresAtMs;
    await save();
    notifier.value++;
  }

  static Future<void> clearAuthSession() async {
    authUid = '';
    authIdToken = '';
    authRefreshToken = '';
    authExpiresAtMs = 0;
    await save();
    notifier.value++;
  }

  static void notify() {
    save();
    notifier.value++;
  }

  static void setLanguage(AppLang newLang) {
    if (lang == newLang) return;
    lang = newLang;
    notify();
  }

  static void setHaptics(bool value) {
    hapticsEnabled = value;
    notify();
  }

  static void setOnlineDbUrl(String url) {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    onlineDbUrl = cleaned.isEmpty ? defaultOnlineDbUrl : cleaned;
    notify();
  }

  static void setFirebaseWebApiKey(String key) {
    firebaseWebApiKey = key.trim();
    if (firebaseWebApiKey.isEmpty) {
      authUid = '';
      authIdToken = '';
      authRefreshToken = '';
      authExpiresAtMs = 0;
    }
    notify();
  }

  static void recordWin({int rewardCoins = 500}) {
    totalWins += 1;
    coins += rewardCoins;
    diamonds += 10;
    xp += 50;
    if (xp >= 100) {
      level += 1;
      xp -= 100;
    }
    notify();
  }
}
