import 'dart:math';
import 'package:flutter/material.dart';
import '../data/game_store.dart';
import '../theme/micah_theme.dart';

enum GameMode { classic, computer, team }
enum RuleVariant { classic, quick }
enum PlayerColor { red, green, yellow, blue }

class Token {
  final PlayerColor owner;
  final int index;
  int progress; // -1 = Yard, 0..50 = Main Path, 51..55 = Home Column, 56 = Home

  Token({required this.owner, required this.index, this.progress = -1});

  bool get isInYard => progress == -1;
  bool get isHome => progress == 56;
}

class LudoEngine extends ChangeNotifier {
  final GameMode mode;
  final RuleVariant variant;
  final List<PlayerColor> activePlayers;
  final Set<PlayerColor> bots;
  final Map<PlayerColor, String> customNames;
  final bool hapticsEnabled;

  final Random _rng = Random();
  late Map<PlayerColor, List<Token>> tokens;
  late Map<PlayerColor, int> captures;

  int currentTurnIdx = 0;
  int diceValue = 6;
  int consecutiveSixes = 0;
  bool hasRolled = false;
  bool isRolling = false;
  bool isMoving = false;
  bool _disposed = false;

  String statusMessage = 'ዳይሱን ንካ';
  String? winnerLabel;

  int get tokensNeededToWin => variant == RuleVariant.quick ? 2 : 4;

  static const List<List<int>> mainPath = [
    [6, 1], [6, 2], [6, 3], [6, 4], [6, 5],
    [5, 6], [4, 6], [3, 6], [2, 6], [1, 6], [0, 6],
    [0, 7], [0, 8],
    [1, 8], [2, 8], [3, 8], [4, 8], [5, 8],
    [6, 9], [6, 10], [6, 11], [6, 12], [6, 13], [6, 14],
    [7, 14], [8, 14],
    [8, 13], [8, 12], [8, 11], [8, 10], [8, 9],
    [9, 8], [10, 8], [11, 8], [12, 8], [13, 8], [14, 8],
    [14, 7], [14, 6],
    [13, 6], [12, 6], [11, 6], [10, 6], [9, 6],
    [8, 5], [8, 4], [8, 3], [8, 2], [8, 1], [8, 0],
    [7, 0], [6, 0],
  ];

  static const Map<PlayerColor, int> startOffsets = {
    PlayerColor.red: 0,
    PlayerColor.green: 13,
    PlayerColor.yellow: 26,
    PlayerColor.blue: 39,
  };

  static const Set<int> safeSquares = {0, 8, 13, 21, 26, 34, 39, 47};

  static const Map<PlayerColor, List<List<int>>> homeColumns = {
    PlayerColor.red:    [[7, 1], [7, 2], [7, 3], [7, 4], [7, 5], [7, 6]],
    PlayerColor.green:  [[1, 7], [2, 7], [3, 7], [4, 7], [5, 7], [6, 7]],
    PlayerColor.yellow: [[7, 13], [7, 12], [7, 11], [7, 10], [7, 9], [7, 8]],
    PlayerColor.blue:   [[13, 7], [12, 7], [11, 7], [10, 7], [9, 7], [8, 7]],
  };

  static const Map<PlayerColor, List<List<double>>> yardSpots = {
    PlayerColor.red:    [[1.5, 1.5], [1.5, 3.5], [3.5, 1.5], [3.5, 3.5]],
    PlayerColor.green:  [[1.5, 10.5], [1.5, 12.5], [3.5, 10.5], [3.5, 12.5]],
    PlayerColor.yellow: [[10.5, 10.5], [10.5, 12.5], [12.5, 10.5], [12.5, 12.5]],
    PlayerColor.blue:   [[10.5, 1.5], [10.5, 3.5], [12.5, 1.5], [12.5, 3.5]],
  };

  LudoEngine({
    required this.mode,
    required this.variant,
    required this.activePlayers,
    required this.bots,
    required this.customNames,
    this.hapticsEnabled = true,
    SavedMatchSnapshot? restoreFrom,
  }) {
    if (restoreFrom != null) {
      tokens = {
        for (final c in activePlayers)
          c: List.generate(
            4,
            (i) => Token(owner: c, index: i, progress: restoreFrom.tokenProgress[c]![i]),
          ),
      };
      captures = Map<PlayerColor, int>.from(restoreFrom.captures);
      currentTurnIdx = restoreFrom.currentTurnIdx % activePlayers.length;
      diceValue = restoreFrom.diceValue;
    } else {
      _initTokens();
    }

    if (bots.contains(currentPlayer)) {
      Future.delayed(const Duration(milliseconds: 650), rollDice);
    }
  }

  void _initTokens() {
    tokens = {
      for (final c in activePlayers)
        c: List.generate(
          4,
          (i) => Token(
            owner: c,
            index: i,
            // በQuick Mode 1 ጠጠር መጀመሪያውኑ ውጪ ይሆናል
            progress: (variant == RuleVariant.quick && i == 0) ? 0 : -1,
          ),
        ),
    };
    captures = {for (final c in activePlayers) c: 0};
  }

  SavedMatchSnapshot exportSnapshot() {
    return SavedMatchSnapshot(
      mode: mode,
      variant: variant,
      activePlayers: List<PlayerColor>.from(activePlayers),
      bots: Set<PlayerColor>.from(bots),
      customNames: Map<PlayerColor, String>.from(customNames),
      tokenProgress: {
        for (final c in activePlayers) c: tokens[c]!.map((t) => t.progress).toList(),
      },
      captures: Map<PlayerColor, int>.from(captures),
      currentTurnIdx: currentTurnIdx,
      diceValue: diceValue,
    );
  }

  void resetGame() {
    currentTurnIdx = 0;
    diceValue = 6;
    consecutiveSixes = 0;
    hasRolled = false;
    isRolling = false;
    isMoving = false;
    winnerLabel = null;
    statusMessage = 'ዳይሱን ንካ';
    _initTokens();
    _safeNotify();
    if (bots.contains(currentPlayer)) {
      Future.delayed(const Duration(milliseconds: 650), rollDice);
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  PlayerColor get currentPlayer => activePlayers[currentTurnIdx];
  bool get isCurrentPlayerBot => bots.contains(currentPlayer);

  String playerName(PlayerColor c) {
    final name = customNames[c];
    if (name != null && name.trim().isNotEmpty) {
      return bots.contains(c) ? '$name (AI)' : name;
    }
    final fallback = c.name.toUpperCase();
    return bots.contains(c) ? '$fallback (AI)' : fallback;
  }

  String teamTag(PlayerColor c) {
    if (mode != GameMode.team) return '';
    return (c == PlayerColor.red || c == PlayerColor.yellow) ? 'TEAM A' : 'TEAM B';
  }

  Color colorValue(PlayerColor c) {
    return switch (c) {
      PlayerColor.red => MicahColors.ludoRed,
      PlayerColor.green => MicahColors.ludoGreen,
      PlayerColor.yellow => MicahColors.ludoYellow,
      PlayerColor.blue => MicahColors.ludoBlue,
    };
  }

  int homeCount(PlayerColor c) => tokens[c]!.where((t) => t.isHome).length;

  int playerScore(PlayerColor c) => homeCount(c) * 100 + (captures[c] ?? 0) * 25;

  List<PlayerColor> get rankedPlayers {
    final list = List<PlayerColor>.from(activePlayers);
    list.sort((a, b) {
      final scoreCmp = playerScore(b).compareTo(playerScore(a));
      if (scoreCmp != 0) return scoreCmp;
      final progA = tokens[a]!.fold<int>(0, (sum, t) => sum + (t.progress < 0 ? 0 : t.progress));
      final progB = tokens[b]!.fold<int>(0, (sum, t) => sum + (t.progress < 0 ? 0 : t.progress));
      return progB.compareTo(progA);
    });
    return list;
  }

  bool isTeammate(PlayerColor a, PlayerColor b) {
    if (a == b) return true;
    if (mode != GameMode.team) return false;
    return (a == PlayerColor.red && b == PlayerColor.yellow) ||
        (a == PlayerColor.yellow && b == PlayerColor.red) ||
        (a == PlayerColor.green && b == PlayerColor.blue) ||
        (a == PlayerColor.blue && b == PlayerColor.green);
  }

  PlayerColor teammateOf(PlayerColor c) {
    return switch (c) {
      PlayerColor.red => PlayerColor.yellow,
      PlayerColor.yellow => PlayerColor.red,
      PlayerColor.green => PlayerColor.blue,
      PlayerColor.blue => PlayerColor.green,
    };
  }

  PlayerColor get controllableColor {
    if (mode == GameMode.team && homeCount(currentPlayer) >= tokensNeededToWin) {
      return teammateOf(currentPlayer);
    }
    return currentPlayer;
  }

  List<double> tokenGridPosition(Token t) {
    if (t.isInYard) return yardSpots[t.owner]![t.index];
    if (t.progress <= 50) {
      final idx = (startOffsets[t.owner]! + t.progress) % 52;
      return [mainPath[idx][0].toDouble(), mainPath[idx][1].toDouble()];
    }
    final homeIdx = (t.progress - 51).clamp(0, 5);
    final pos = homeColumns[t.owner]![homeIdx];
    return [pos[0].toDouble(), pos[1].toDouble()];
  }

  bool canMove(Token t, int dice) {
    if (t.isHome) return false;
    if (t.isInYard) return dice == 6;
    return t.progress + dice <= 56;
  }

  List<Token> get movableTokens {
    if (!hasRolled || isMoving || winnerLabel != null) return [];
    return tokens[controllableColor]!.where((t) => canMove(t, diceValue)).toList();
  }

  Future<void> rollDice() async {
    if (hasRolled || isRolling || isMoving || winnerLabel != null || _disposed) return;

    isRolling = true;
    statusMessage = 'ዳይስ እየተወረወረ ነው...';
    _safeNotify();

    for (int i = 0; i < 7; i++) {
      if (_disposed) return;
      diceValue = _rng.nextInt(6) + 1;
      _safeNotify();
      await Future.delayed(const Duration(milliseconds: 52));
    }

    if (_disposed) return;
    isRolling = false;

    if (diceValue == 6) {
      consecutiveSixes++;
      if (consecutiveSixes == 3) {
        statusMessage = '3 ተከታታይ 6! ተራው አለፈ';
        consecutiveSixes = 0;
        _safeNotify();
        await Future.delayed(const Duration(milliseconds: 650));
        _nextTurn();
        return;
      }
    } else {
      consecutiveSixes = 0;
    }

    hasRolled = true;
    final moves = movableTokens;

    if (moves.isEmpty) {
      statusMessage = 'የሚንቀሳቀስ ጠጠር የለም';
      _safeNotify();
      await Future.delayed(const Duration(milliseconds: 550));
      _nextTurn();
      return;
    }

    if (moves.length == 1 || isCurrentPlayerBot) {
      statusMessage = isCurrentPlayerBot
          ? '${playerName(currentPlayer)} እየተጫወተ ነው...'
          : 'ጠጠሩ እየተንቀሳቀሰ ነው...';
      _safeNotify();
      await Future.delayed(const Duration(milliseconds: 300));
      await moveToken(_chooseSmartMove(moves));
    } else {
      statusMessage = 'የሚንቀሳቀስ ጠጠር ምረጥ';
      _safeNotify();
    }
  }

  Token _chooseSmartMove(List<Token> moves) {
    for (final t in moves) {
      if (!t.isInYard && t.progress + diceValue <= 50) {
        final target = (startOffsets[t.owner]! + t.progress + diceValue) % 52;
        if (!safeSquares.contains(target) && _hasOpponentAt(target, t.owner)) {
          return t;
        }
      }
    }
    for (final t in moves) {
      if (t.progress + diceValue == 56) return t;
    }
    for (final t in moves) {
      if (!t.isInYard && t.progress + diceValue <= 50) {
        final target = (startOffsets[t.owner]! + t.progress + diceValue) % 52;
        if (safeSquares.contains(target)) return t;
      }
    }
    for (final t in moves) {
      if (t.isInYard && diceValue == 6) return t;
    }
    moves.sort((a, b) => b.progress.compareTo(a.progress));
    return moves.first;
  }

  bool _hasOpponentAt(int globalIdx, PlayerColor mover) {
    for (final entry in tokens.entries) {
      if (isTeammate(entry.key, mover)) continue;
      for (final other in entry.value) {
        if (!other.isInYard && other.progress <= 50) {
          if ((startOffsets[other.owner]! + other.progress) % 52 == globalIdx) {
            return true;
          }
        }
      }
    }
    return false;
  }

  Future<void> moveToken(Token t) async {
    if (!hasRolled || isMoving || !canMove(t, diceValue) || _disposed) return;

    hasRolled = false;
    isMoving = true;
    _safeNotify();

    if (t.isInYard) {
      t.progress = 0;
      _safeNotify();
      await Future.delayed(const Duration(milliseconds: 170));
    } else {
      for (int s = 0; s < diceValue; s++) {
        if (_disposed) return;
        t.progress += 1;
        _safeNotify();
        await Future.delayed(const Duration(milliseconds: 115));
      }
    }

    if (_disposed) return;
    bool bonusTurn = (diceValue == 6 || t.isHome);
    bool captured = false;

    if (t.progress <= 50) {
      final idx = (startOffsets[t.owner]! + t.progress) % 52;
      if (!safeSquares.contains(idx)) {
        for (final entry in tokens.entries) {
          if (isTeammate(entry.key, t.owner)) continue;
          for (final other in entry.value) {
            if (!other.isInYard && other.progress <= 50) {
              if ((startOffsets[other.owner]! + other.progress) % 52 == idx) {
                other.progress = -1;
                captures[t.owner] = (captures[t.owner] ?? 0) + 1;
                captured = true;
                bonusTurn = true;
              }
            }
          }
        }
      }
    }

    isMoving = false;
    _checkWinner();

    if (winnerLabel != null) {
      GameStore.savedMatch = null;
      statusMessage = winnerLabel!;
      _safeNotify();
      return;
    }

    if (bonusTurn) {
      statusMessage = captured
          ? 'ጠጠር ተበላ! ድጋሚ ዳይስ ንካ'
          : (t.isHome ? 'ቤት ገባ! ድጋሚ ዳይስ ንካ' : '6 ወጣ! ድጋሚ ዳይስ ንካ');
      _safeNotify();
      if (isCurrentPlayerBot) {
        await Future.delayed(const Duration(milliseconds: 480));
        rollDice();
      }
    } else {
      _nextTurn();
    }
  }

  void _checkWinner() {
    final needed = tokensNeededToWin;
    if (mode == GameMode.team) {
      final teamA = homeCount(PlayerColor.red) >= needed &&
          homeCount(PlayerColor.yellow) >= needed;
      final teamB = homeCount(PlayerColor.green) >= needed &&
          homeCount(PlayerColor.blue) >= needed;
      if (teamA) winnerLabel = 'TEAM A አሸነፈ!';
      if (teamB) winnerLabel = 'TEAM B አሸነፈ!';
    } else {
      if (homeCount(currentPlayer) >= needed) {
        winnerLabel = '${playerName(currentPlayer)} አሸነፈ!';
      }
    }
  }

  void _nextTurn() {
    if (_disposed) return;
    hasRolled = false;
    consecutiveSixes = 0;
    currentTurnIdx = (currentTurnIdx + 1) % activePlayers.length;
    statusMessage = isCurrentPlayerBot
        ? '${playerName(currentPlayer)} ተራ...'
        : '${playerName(currentPlayer)} — ዳይሱን ንካ';
    _safeNotify();

    if (isCurrentPlayerBot && winnerLabel == null) {
      Future.delayed(const Duration(milliseconds: 500), rollDice);
    }
  }
}
