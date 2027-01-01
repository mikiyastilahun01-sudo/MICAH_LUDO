import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../engine/ludo_engine.dart';

enum AppLang { en, am }

class DailyMissionItem {
  final String id;
  final String titleKey;
  final int progress;
  final int target;
  final int rewardCoins;
  final bool claimed;

  const DailyMissionItem({
    required this.id,
    required this.titleKey,
    required this.progress,
    required this.target,
    required this.rewardCoins,
    required this.claimed,
  });

  bool get isCompleted => progress >= target;
  bool get canClaim => isCompleted && !claimed;
}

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
  static const String defaultFirebaseWebApiKey = 'AIzaSyA8jnYzjYlU3tNm6aeSDYiP70lVLTW2rZ0';
  static const List<int> dailyStreakRewards = [30, 50, 75, 100, 125, 150, 350];

  static AppLang lang = AppLang.en;

  // Player Profile & Onboarding
  static bool isProfileSetupDone = false;
  static String playerName = 'Player';
  static int avatarIndex = 0;
  static String flagEmoji = '🇪🇹';

  // Hard Economy & Pro Career Stats
  static int level = 1;
  static int xp = 0;
  static int coins = 0;
  static int diamonds = 0;
  static int totalMatches = 0;
  static int totalWins = 0;
  static int totalCaptures = 0;
  static int currentWinStreak = 0;
  static int bestWinStreak = 0;

  // 7-Day Daily Streak & Hard Daily Missions
  static String _lastDailyDate = '';
  static int dailyStreakCount = 0;
  static String _missionDate = '';
  static int missionSixes = 0;
  static int missionCaptures = 0;
  static int missionHardWins = 0;
  static Set<String> claimedMissions = {};

  // Theme & Dice Skin Shop State
  static String selectedBoardTheme = 'cyber_neon';
  static Set<String> ownedBoardThemes = {'cyber_neon'};
  static String selectedDiceSkin = 'classic_white';
  static Set<String> ownedDiceSkins = {'classic_white'};

  // Settings & Online
  static AiDifficulty _selectedAi = AiDifficulty.medium;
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

  static String _dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static String _todayKey() => _dateKey(DateTime.now());

  static DateTime? _parseDateKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime.utc(y, m, d);
  }

  static bool get dailyClaimed {
    if (_lastDailyDate.isEmpty) return false;
    final last = _parseDateKey(_lastDailyDate);
    final today = _parseDateKey(_todayKey());
    return last != null && today != null && today.difference(last).inDays == 0;
  }

  static set dailyClaimed(bool claimed) {
    _lastDailyDate = claimed ? _todayKey() : '';
    save();
  }

  static int get effectiveDailyStreak {
    if (_lastDailyDate.isEmpty) return 0;
    final last = _parseDateKey(_lastDailyDate);
    final today = _parseDateKey(_todayKey());
    if (last == null || today == null) return 0;
    final diff = today.difference(last).inDays;
    if (diff == 0 || diff == 1) return dailyStreakCount.clamp(0, 7);
    return 0;
  }

  static int get nextStreakDay {
    final eff = effectiveDailyStreak;
    if (dailyClaimed) return eff.clamp(1, 7);
    return (eff % 7) + 1;
  }

  static int claimDailyStreak() {
    if (dailyClaimed) return 0;
    final day = (effectiveDailyStreak % 7) + 1;
    final reward = dailyStreakRewards[day - 1];
    dailyStreakCount = day;
    _lastDailyDate = _todayKey();
    coins += reward;
    notify();
    return reward;
  }

  static void _ensureMissionsFresh() {
    final today = _todayKey();
    if (_missionDate != today) {
      _missionDate = today;
      missionSixes = 0;
      missionCaptures = 0;
      missionHardWins = 0;
      claimedMissions = {};
    }
  }

  static List<DailyMissionItem> get dailyMissions {
    _ensureMissionsFresh();
    return [
      DailyMissionItem(
        id: 'roll_six',
        titleKey: 'mission_roll_six',
        progress: missionSixes.clamp(0, 5),
        target: 5,
        rewardCoins: 40,
        claimed: claimedMissions.contains('roll_six'),
      ),
      DailyMissionItem(
        id: 'capture_tokens',
        titleKey: 'mission_capture',
        progress: missionCaptures.clamp(0, 4),
        target: 4,
        rewardCoins: 80,
        claimed: claimedMissions.contains('capture_tokens'),
      ),
      DailyMissionItem(
        id: 'hard_win',
        titleKey: 'mission_hard_win',
        progress: missionHardWins.clamp(0, 1),
        target: 1,
        rewardCoins: 150,
        claimed: claimedMissions.contains('hard_win'),
      ),
    ];
  }

  static bool get hasClaimableRewards =>
      !dailyClaimed || dailyMissions.any((m) => m.canClaim);

  static void recordSixRolled() {
    _ensureMissionsFresh();
    missionSixes += 1;
    notify();
  }

  static void recordCapture() {
    _ensureMissionsFresh();
    totalCaptures += 1;
    missionCaptures += 1;
    notify();
  }

  static int claimMission(String id) {
    _ensureMissionsFresh();
    final found = dailyMissions.where((m) => m.id == id).toList();
    if (found.isEmpty || !found.first.canClaim) return 0;
    final reward = found.first.rewardCoins;
    claimedMissions.add(id);
    coins += reward;
    notify();
    return reward;
  }

  static bool isBoardThemeOwned(String id) => ownedBoardThemes.contains(id);
  static bool isDiceSkinOwned(String id) => ownedDiceSkins.contains(id);

  static bool buyOrSelectBoardTheme(String id, int price) {
    if (ownedBoardThemes.contains(id)) {
      selectedBoardTheme = id;
      notify();
      return true;
    }
    if (coins < price) return false;
    coins -= price;
    ownedBoardThemes.add(id);
    selectedBoardTheme = id;
    notify();
    return true;
  }

  static bool buyOrSelectDiceSkin(String id, int price) {
    if (ownedDiceSkins.contains(id)) {
      selectedDiceSkin = id;
      notify();
      return true;
    }
    if (coins < price) return false;
    coins -= price;
    ownedDiceSkins.add(id);
    selectedDiceSkin = id;
    notify();
    return true;
  }

  static String get rankTierKey {
    if (totalWins >= 50) return 'rank_grandmaster';
    if (totalWins >= 30) return 'rank_diamond';
    if (totalWins >= 16) return 'rank_platinum';
    if (totalWins >= 8) return 'rank_gold';
    if (totalWins >= 3) return 'rank_silver';
    return 'rank_bronze';
  }

  static int get winRatePercent {
    if (totalMatches <= 0) return 0;
    return ((totalWins * 100) / totalMatches).round().clamp(0, 100);
  }

  static bool get isQuickModeUnlocked => totalWins >= 2;
  static bool get hasSavedMatch => _savedMatch != null;
  static bool get isOnlineConfigured =>
      onlineDbUrl.trim().toLowerCase().startsWith('https://');
  static bool get hasFirebaseAuthConfig => firebaseWebApiKey.trim().isNotEmpty;
  static bool get isAuthenticated => authUid.isNotEmpty && authIdToken.isNotEmpty;
  static String get effectiveUserId => authUid.isNotEmpty ? authUid : localClientId;
  static double get xpRatio => (xp.clamp(0, 100)) / 100.0;

  static void _addXp(int amount) {
    xp += amount;
    while (xp >= 100) {
      level += 1;
      xp -= 100;
    }
  }

  static int recordMatchResult({
    required bool won,
    required bool isOnline,
    required GameMode mode,
    required AiDifficulty aiDifficulty,
    required bool hasBots,
  }) {
    _ensureMissionsFresh();
    totalMatches += 1;
    int earnedCoins = 0;

    if (won) {
      totalWins += 1;
      currentWinStreak += 1;
      if (currentWinStreak > bestWinStreak) {
        bestWinStreak = currentWinStreak;
      }

      if (isOnline) {
        earnedCoins = 150;
        missionHardWins += 1;
        diamonds += 2;
        _addXp(75);
      } else if (hasBots) {
        switch (aiDifficulty) {
          case AiDifficulty.beginner:
            earnedCoins = 25;
            _addXp(20);
          case AiDifficulty.medium:
            earnedCoins = 60;
            _addXp(35);
          case AiDifficulty.expert:
            earnedCoins = 120;
            missionHardWins += 1;
            diamonds += 1;
            _addXp(60);
        }
      } else {
        earnedCoins = 0;
        _addXp(15);
      }
      coins += earnedCoins;
    } else {
      currentWinStreak = 0;
      _addXp(10);
    }

    notify();
    return earnedCoins;
  }

  static void recordWin({int rewardCoins = 60}) {
    totalMatches += 1;
    totalWins += 1;
    currentWinStreak += 1;
    if (currentWinStreak > bestWinStreak) bestWinStreak = currentWinStreak;
    coins += rewardCoins;
    _addXp(35);
    notify();
  }

  static void completeOnboarding({
    required String name,
    required int avatar,
    required String flag,
  }) {
    playerName = name.trim().isEmpty ? 'Player' : name.trim();
    avatarIndex = avatar.clamp(0, 7);
    flagEmoji = flag;
    isProfileSetupDone = true;
    notify();
  }

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;

    lang = p.getString('lang') == 'am' ? AppLang.am : AppLang.en;

    final migrated = p.getBool('economyMigratedV2') ?? false;
    if (!migrated) {
      isProfileSetupDone = false;
      playerName = 'Player';
      avatarIndex = 0;
      flagEmoji = '🇪🇹';
      level = 1;
      xp = 0;
      coins = 0;
      diamonds = 0;
      totalMatches = 0;
      totalWins = 0;
      totalCaptures = 0;
      currentWinStreak = 0;
      bestWinStreak = 0;
      _lastDailyDate = '';
      dailyStreakCount = 0;
      _missionDate = _todayKey();
      missionSixes = 0;
      missionCaptures = 0;
      missionHardWins = 0;
      claimedMissions = {};
      selectedBoardTheme = 'cyber_neon';
      ownedBoardThemes = {'cyber_neon'};
      selectedDiceSkin = 'classic_white';
      ownedDiceSkins = {'classic_white'};
      await p.setBool('economyMigratedV2', true);
    } else {
      isProfileSetupDone = p.getBool('isProfileSetupDone') ?? false;
      playerName = p.getString('playerName') ?? 'Player';
      avatarIndex = p.getInt('avatarIndex') ?? 0;
      flagEmoji = p.getString('flagEmoji') ?? '🇪🇹';
      level = p.getInt('level') ?? 1;
      xp = p.getInt('xp') ?? 0;
      coins = p.getInt('coins') ?? 0;
      diamonds = p.getInt('diamonds') ?? 0;
      totalMatches = p.getInt('totalMatches') ?? 0;
      totalWins = p.getInt('totalWins') ?? 0;
      totalCaptures = p.getInt('totalCaptures') ?? 0;
      currentWinStreak = p.getInt('currentWinStreak') ?? 0;
      bestWinStreak = p.getInt('bestWinStreak') ?? 0;
      _lastDailyDate = p.getString('lastDailyDate') ?? '';
      dailyStreakCount = p.getInt('dailyStreakCount') ?? 0;
      _missionDate = p.getString('missionDate') ?? '';
      missionSixes = p.getInt('missionSixes') ?? 0;
      missionCaptures = p.getInt('missionCaptures') ?? 0;
      missionHardWins = p.getInt('missionHardWins') ?? 0;
      claimedMissions = (p.getStringList('claimedMissions') ?? []).toSet();
      selectedBoardTheme = p.getString('selectedBoardTheme') ?? 'cyber_neon';
      ownedBoardThemes = (p.getStringList('ownedBoardThemes') ?? ['cyber_neon']).toSet();
      selectedDiceSkin = p.getString('selectedDiceSkin') ?? 'classic_white';
      ownedDiceSkins = (p.getStringList('ownedDiceSkins') ?? ['classic_white']).toSet();
    }

    _ensureMissionsFresh();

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

    if (!migrated) {
      await save();
    }
  }

  static Future<void> save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setString('lang', lang.name);
    await p.setBool('isProfileSetupDone', isProfileSetupDone);
    await p.setString('playerName', playerName);
    await p.setInt('avatarIndex', avatarIndex);
    await p.setString('flagEmoji', flagEmoji);
    await p.setInt('level', level);
    await p.setInt('xp', xp);
    await p.setInt('coins', coins);
    await p.setInt('diamonds', diamonds);
    await p.setInt('totalMatches', totalMatches);
    await p.setInt('totalWins', totalWins);
    await p.setInt('totalCaptures', totalCaptures);
    await p.setInt('currentWinStreak', currentWinStreak);
    await p.setInt('bestWinStreak', bestWinStreak);
    await p.setString('lastDailyDate', _lastDailyDate);
    await p.setInt('dailyStreakCount', dailyStreakCount);
    await p.setString('missionDate', _missionDate);
    await p.setInt('missionSixes', missionSixes);
    await p.setInt('missionCaptures', missionCaptures);
    await p.setInt('missionHardWins', missionHardWins);
    await p.setStringList('claimedMissions', claimedMissions.toList());
    await p.setString('selectedBoardTheme', selectedBoardTheme);
    await p.setStringList('ownedBoardThemes', ownedBoardThemes.toList());
    await p.setString('selectedDiceSkin', selectedDiceSkin);
    await p.setStringList('ownedDiceSkins', ownedDiceSkins.toList());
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
}
