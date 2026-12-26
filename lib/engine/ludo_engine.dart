import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/micah_theme.dart';

enum GameMode { classic, computer, team }
enum PlayerColor { red, green, yellow, blue }

class Token {
  final PlayerColor owner;
  final int index;
  // -1 = በቤት (Yard), 0..50 = ዋና መስመር, 51..55 = Home Column, 56 = ቤት ገባ (Home)
  int progress;

  Token({required this.owner, required this.index, this.progress = -1});

  bool get isInYard => progress == -1;
  bool get isHome => progress == 56;
}

class LudoEngine extends ChangeNotifier {
  final GameMode mode;
  final List<PlayerColor> activePlayers;
  final Set<PlayerColor> bots;
  final bool hapticsEnabled;

  final Random _rng = Random();
  late Map<PlayerColor, List<Token>> tokens;

  int currentTurnIdx = 0;
  int diceValue = 6;
  int consecutiveSixes = 0;
  bool hasRolled = false;
  bool isRolling = false;
  bool isMoving = false;
  bool _disposed = false;

  String statusMessage = 'መሃል ያለውን ዳይስ ንካ';
  String? winnerLabel;

  // የ15x15 ቦርድ 52 ዋና መስመር coordinates (row, col) - Clockwise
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

  // Start squares እና ኮከብ ያላቸው Safe Zones
  static const Set<int> safeSquares = {0, 8, 13, 21, 26, 34, 39, 47};

  static const Map<PlayerColor, List<List<int>>> homeColumns = {
    PlayerColor.red:    [[7, 1], [7, 2], [7, 3], [7, 4], [7, 5], [7, 6]],
    PlayerColor.green:  [[1, 7], [2, 7], [3, 7], [4, 7], [5, 7], [6, 7]],
    PlayerColor.yellow: [[7, 13], [7, 12], [7, 11], [7, 10], [7, 9], [7, 8]],
    PlayerColor.blue:   [[13, 7], [12, 7], [11, 7], [10, 7], [9, 7], [8, 7]],
  };

  // የ4ቱ Yard ትክክለኛ የጠጠር መቀመጫ ቦታዎች
  static const Map<PlayerColor, List<List<double>>> yardSpots = {
    PlayerColor.red:    [[1.5, 1.5], [1.5, 3.5], [3.5, 1.5], [3.5, 3.5]],
    PlayerColor.green:  [[1.5, 10.5], [1.5, 12.5], [3.5, 10.5], [3.5, 12.5]],
    PlayerColor.yellow: [[10.5, 10.5], [10.5, 12.5], [12.5, 10.5], [12.5, 12.5]],
    PlayerColor.blue:   [[10.5, 1.5], [10.5, 3.5], [12.5, 1.5], [12.5, 3.5]],
  };

  LudoEngine({
    required this.mode,
    required this.activePlayers,
    required this.bots,
    this.hapticsEnabled = true,
  }) {
    _initTokens();
    if (bots.contains(currentPlayer)) {
      Future.delayed(const Duration(milliseconds: 650), rollDice);
    }
  }

  void _initTokens() {
    tokens = {
      for (final c in activePlayers)
        c: List.generate(4, (i) => Token(owner: c, index: i)),
    };
  }

  void resetGame() {
    currentTurnIdx = 0;
    diceValue = 6;
    consecutiveSixes = 0;
    hasRolled = false;
    isRolling = false;
    isMoving = false;
    winnerLabel = null;
    statusMessage = 'መሃል ያለውን ዳይስ ንካ';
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
    final base = switch (c) {
      PlayerColor.red => 'RED',
      PlayerColor.green => 'GREEN',
      PlayerColor.yellow => 'YELLOW',
      PlayerColor.blue => 'BLUE',
    };
    return bots.contains(c) ? '$base (BOT)' : base;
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

  // በTeam Mode አንዱ 4ቱን ጠጠር ሲያስገባ በተራው የጓደኛውን ጠጠር ያንቀሳቅሳል
  PlayerColor get controllableColor {
    if (mode == GameMode.team && tokens[currentPlayer]!.every((t) => t.isHome)) {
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
      await Future.delayed(const Duration(milliseconds: 55));
    }

    if (_disposed) return;
    isRolling = false;

    if (diceValue == 6) {
      consecutiveSixes++;
      if (consecutiveSixes == 3) {
        statusMessage = '3 ተከታታይ 6! ተራው አለፈ';
        consecutiveSixes = 0;
        _safeNotify();
        await Future.delayed(const Duration(milliseconds: 700));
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
      await Future.delayed(const Duration(milliseconds: 600));
      _nextTurn();
      return;
    }

    if (moves.length == 1 || isCurrentPlayerBot) {
      statusMessage = isCurrentPlayerBot
          ? '${playerName(currentPlayer)} እየተጫወተ ነው...'
          : 'ጠጠሩ እየተንቀሳቀሰ ነው...';
      _safeNotify();
      await Future.delayed(const Duration(milliseconds: 320));
      await moveToken(_chooseSmartMove(moves));
    } else {
      statusMessage = 'የሚንቀሳቀስ ጠጠር ምረጥ';
      _safeNotify();
    }
  }

  Token _chooseSmartMove(List<Token> moves) {
    // 1. የተቃራኒ ጠጠር መብላት ከቻለ
    for (final t in moves) {
      if (!t.isInYard && t.progress + diceValue <= 50) {
        final target = (startOffsets[t.owner]! + t.progress + diceValue) % 52;
        if (!safeSquares.contains(target) && _hasOpponentAt(target, t.owner)) {
          return t;
        }
      }
    }
    // 2. ቤት መግባት ከቻለ
    for (final t in moves) {
      if (t.progress + diceValue == 56) return t;
    }
    // 3. ወደ Safe Zone መግባት ከቻለ
    for (final t in moves) {
      if (!t.isInYard && t.progress + diceValue <= 50) {
        final target = (startOffsets[t.owner]! + t.progress + diceValue) % 52;
        if (safeSquares.contains(target)) return t;
      }
    }
    // 4. በ6 አዲስ ጠጠር ከYard ማውጣት
    for (final t in moves) {
      if (t.isInYard && diceValue == 6) return t;
    }
    // 5. ፊት የቀደመውን ጠጠር መግፋት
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
      await Future.delayed(const Duration(milliseconds: 180));
    } else {
      for (int s = 0; s < diceValue; s++) {
        if (_disposed) return;
        t.progress += 1;
        _safeNotify();
        await Future.delayed(const Duration(milliseconds: 120));
      }
    }

    if (_disposed) return;
    bool bonusTurn = (diceValue == 6 || t.isHome);
    bool captured = false;

    // የተቃራኒ ጠጠር መብላት (Capture)
    if (t.progress <= 50) {
      final idx = (startOffsets[t.owner]! + t.progress) % 52;
      if (!safeSquares.contains(idx)) {
        for (final entry in tokens.entries) {
          if (isTeammate(entry.key, t.owner)) continue;
          for (final other in entry.value) {
            if (!other.isInYard && other.progress <= 50) {
              if ((startOffsets[other.owner]! + other.progress) % 52 == idx) {
                other.progress = -1;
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
      statusMessage = winnerLabel!;
      _safeNotify();
      return;
    }

    if (bonusTurn) {
      statusMessage = captured
          ? 'ጠጠር ተበላ! ድጋሚ ተጫወት'
          : (t.isHome ? 'ቤት ገባ! ድጋሚ ተጫወት' : '6 ወጣ! ድጋሚ ዳይስ ንካ');
      _safeNotify();
      if (isCurrentPlayerBot) {
        await Future.delayed(const Duration(milliseconds: 500));
        rollDice();
      }
    } else {
      _nextTurn();
    }
  }

  void _checkWinner() {
    if (mode == GameMode.team) {
      final teamA = tokens[PlayerColor.red]!.every((t) => t.isHome) &&
          tokens[PlayerColor.yellow]!.every((t) => t.isHome);
      final teamB = tokens[PlayerColor.green]!.every((t) => t.isHome) &&
          tokens[PlayerColor.blue]!.every((t) => t.isHome);
      if (teamA) winnerLabel = 'TEAM A (Red & Yellow) አሸነፈ!';
      if (teamB) winnerLabel = 'TEAM B (Green & Blue) አሸነፈ!';
    } else {
      if (tokens[currentPlayer]!.every((t) => t.isHome)) {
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
        : 'መሃል ያለውን ዳይስ ንካ';
    _safeNotify();

    if (isCurrentPlayerBot && winnerLabel == null) {
      Future.delayed(const Duration(milliseconds: 520), rollDice);
    }
  }
}
