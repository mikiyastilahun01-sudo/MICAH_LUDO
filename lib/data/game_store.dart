import 'package:flutter/foundation.dart';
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
}

class GameStore {
  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  // ቋንቋ (English ዋናው፣ አማርኛ ሁለተኛው)
  static AppLang lang = AppLang.en;

  // Player Profile
  static String playerName = 'Mickyas T';
  static String flagEmoji = '🇪🇹';
  static int level = 2;
  static int xp = 40;
  static int coins = 12500;
  static int diamonds = 250;
  static int totalWins = 0;

  // Preferences & AI
  static AiDifficulty selectedAi = AiDifficulty.medium;
  static bool dailyClaimed = false;
  static bool hapticsEnabled = true;
  static bool sfxEnabled = true;
  static bool musicEnabled = true;

  static SavedMatchSnapshot? savedMatch;

  static bool get isQuickModeUnlocked => totalWins >= 2;
  static bool get hasSavedMatch => savedMatch != null;
  static double get xpRatio => (xp.clamp(0, 100)) / 100.0;

  static void notify() => notifier.value++;

  static void setLanguage(AppLang newLang) {
    if (lang == newLang) return;
    lang = newLang;
    notify();
  }

  static void setHaptics(bool value) {
    hapticsEnabled = value;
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
