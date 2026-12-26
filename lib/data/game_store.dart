import '../engine/ludo_engine.dart';

class SavedMatchSnapshot {
  final GameMode mode;
  final RuleVariant variant;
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
  static String playerName = 'Mickyas T';
  static String flagEmoji = '🇪🇹';
  static int level = 2;
  static int coins = 12500;
  static int diamonds = 250;
  static int totalWins = 0; // 2 ሲደርስ Quick Mode ይከፈታል
  static bool dailyClaimed = false;
  static bool hapticsEnabled = true;

  static SavedMatchSnapshot? savedMatch;

  static bool get isQuickModeUnlocked => totalWins >= 2;
  static bool get hasSavedMatch => savedMatch != null;

  static void recordWin({int rewardCoins = 500}) {
    totalWins += 1;
    coins += rewardCoins;
    diamonds += 10;
    if (totalWins % 2 == 0) level += 1;
  }
}
