import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../audio/sound_manager.dart';
import '../data/game_store.dart';
import '../l10n/app_strings.dart';
import '../theme/shop_catalog.dart';

enum GameMode { classic, computer, team }
enum RuleVariant { classic, quick }
enum AiDifficulty { beginner, medium, expert }
enum PlayerColor { red, green, yellow, blue }

class Token {
  final PlayerColor owner;
  final int index;
  int progress; // -1 = Yard, 0..50 = Main Path, 51..55 = Home Column, 56 = Home

  Token({required this.owner, required this.index, this.progress = -1});

  bool get isInYard => progress == -1;
  bool get isHome => progress == 56;
}

class MovePreview {
  final Token token;
  final List<double> pos;
  final Color color;
  final bool isCapture;
  final bool isSafeOrHome;

  const MovePreview({
    required this.token,
    required this.pos,
    required this.color,
    required this.isCapture,
    required this.isSafeOrHome,
  });
}

class LudoEngine extends ChangeNotifier {
  final GameMode mode;
  final RuleVariant variant;
  final AiDifficulty aiDifficulty;
  final List<PlayerColor> activePlayers;
  final Set<PlayerColor> bots;
  final Map<PlayerColor, String> customNames;
  final bool hapticsEnabled;

  final PlayerColor? localOnlineColor;
  final void Function(Map<String, dynamic> state)? onOnlineSync;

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

  Token? hoppingToken;
  int hopTick = 0;
  int captureEventId = 0;
  List<double>? lastCapturePos;
  Color? lastCaptureColor;
  int sixBonusEventId = 0;
  Color? lastSixColor;

  String statusMessage = '';
  String? winnerLabel;

  int get tokensNeededToWin => variant == RuleVariant.quick ? 2 : 4;
  bool get isOnline => localOnlineColor != null;
  bool get isLocalPlayersTurn => !isOnline || currentPlayer == localOnlineColor;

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
    this.aiDifficulty = AiDifficulty.medium,
    this.hapticsEnabled = true,
    this.localOnlineColor,
    this.onOnlineSync,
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

    statusMessage = isOnline
        ? (isLocalPlayersTurn ? S.t('online_your_turn') : S.t('online_waiting_turn'))
        : _turnPrompt();

    if (!isOnline && bots.contains(currentPlayer)) {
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
      aiDifficulty: aiDifficulty,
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

  Map<String, dynamic> exportOnlineState() => {
        'currentTurnIdx': currentTurnIdx,
        'diceValue': diceValue,
        'consecutiveSixes': consecutiveSixes,
        'hasRolled': hasRolled,
        'winnerLabel': winnerLabel,
        'captureEventId': captureEventId,
        'sixBonusEventId': sixBonusEventId,
        'tokens': {
          for (final c in activePlayers) c.name: tokens[c]!.map((t) => t.progress).toList(),
        },
        'captures': {
          for (final c in activePlayers) c.name: captures[c] ?? 0,
        },
      };

  void applyRemoteState(Map<String, dynamic> state) {
    if (_disposed || isRolling || isMoving) return;

    final nextTurn = ((state['currentTurnIdx'] as num?)?.toInt() ?? 0) % activePlayers.length;
    final nextDice = (state['diceValue'] as num?)?.toInt() ?? diceValue;
    final nextRolled = state['hasRolled'] == true;
    final nextCapId = (state['captureEventId'] as num?)?.toInt() ?? captureEventId;
    final nextSixId = (state['sixBonusEventId'] as num?)?.toInt() ?? sixBonusEventId;
    final nextWinner = state['winnerLabel']?.toString();

    bool movedAny = false;
    final rawTokens = Map<String, dynamic>.from(state['tokens'] ?? {});
    for (final c in activePlayers) {
      final list = rawTokens[c.name];
      if (list is List && list.length == 4) {
        for (int i = 0; i < 4; i++) {
          final newP = (list[i] as num).toInt();
          if (tokens[c]![i].progress != newP) {
            tokens[c]![i].progress = newP;
            movedAny = true;
          }
        }
      }
    }

    final rawCaps = Map<String, dynamic>.from(state['captures'] ?? {});
    for (final c in activePlayers) {
      if (rawCaps.containsKey(c.name)) {
        captures[c] = (rawCaps[c.name] as num).toInt();
      }
    }

    if (nextDice != diceValue || (nextRolled && !hasRolled)) {
      SoundManager.instance.playDiceRoll();
    }
    if (movedAny) {
      SoundManager.instance.playStep();
    }
    if (nextCapId > captureEventId) {
      captureEventId = nextCapId;
      SoundManager.instance.playCapture();
    }
    if (nextSixId > sixBonusEventId) {
      sixBonusEventId = nextSixId;
      lastSixColor = colorValue(activePlayers[nextTurn]);
      SoundManager.instance.playSixBonus();
    }
    if (nextWinner != null && nextWinner.isNotEmpty && winnerLabel == null) {
      winnerLabel = nextWinner;
      SoundManager.instance.playWin();
    }

    currentTurnIdx = nextTurn;
    diceValue = nextDice;
    consecutiveSixes = (state['consecutiveSixes'] as num?)?.toInt() ?? 0;
    hasRolled = nextRolled;

    if (winnerLabel != null) {
      statusMessage = winnerLabel!;
    } else if (isLocalPlayersTurn) {
      statusMessage = hasRolled ? S.t('select_token') : S.t('online_your_turn');
    } else {
      statusMessage = '${playerName(currentPlayer)} — ${S.t('online_waiting_turn')}';
    }
    _safeNotify();
  }

  void _emitOnline() {
    if (isOnline && onOnlineSync != null) {
      onOnlineSync!(exportOnlineState());
    }
  }

  void resetGame() {
    currentTurnIdx = 0;
    diceValue = 6;
    consecutiveSixes = 0;
    hasRolled = false;
    isRolling = false;
    isMoving = false;
    hoppingToken = null;
    captureEventId = 0;
    sixBonusEventId = 0;
    winnerLabel = null;
    _initTokens();
    statusMessage = isOnline
        ? (isLocalPlayersTurn ? S.t('online_your_turn') : S.t('online_waiting_turn'))
        : _turnPrompt();
    _safeNotify();
    if (isOnline) _emitOnline();
    if (!isOnline && bots.contains(currentPlayer)) {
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
  bool get isCurrentPlayerBot => !isOnline && bots.contains(currentPlayer);

  bool isPlayerAssisting(PlayerColor c) {
    if (mode != GameMode.team || winnerLabel != null) return false;
    return homeCount(c) >= tokensNeededToWin &&
        homeCount(teammateOf(c)) < tokensNeededToWin;
  }

  bool get isAssistingTeammate => isPlayerAssisting(currentPlayer);

  String _turnPrompt() {
    if (isAssistingTeammate) {
      final mate = teammateOf(currentPlayer);
      return '${playerName(currentPlayer)} ${S.t('assisting_label')} ${playerName(mate)}';
    }
    return isCurrentPlayerBot
        ? '${playerName(currentPlayer)} ${S.t('bot_playing')}'
        : '${playerName(currentPlayer)} ${S.t('turn_suffix')}';
  }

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
    final theme = ShopCatalog.boardThemeById(GameStore.selectedBoardTheme);
    return switch (c) {
      PlayerColor.red => theme.redColor,
      PlayerColor.green => theme.greenColor,
      PlayerColor.yellow => theme.yellowColor,
      PlayerColor.blue => theme.blueColor,
    };
  }

  int _teamGroupId(PlayerColor c) {
    if (mode == GameMode.team) {
      return (c == PlayerColor.red || c == PlayerColor.yellow) ? 0 : 1;
    }
    return c.index;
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
    if (isAssistingTeammate) {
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

  bool isBlockedByOpponent(int globalIdx, PlayerColor mover) {
    if (safeSquares.contains(globalIdx)) return false;
    final Map<int, int> oppGroupCounts = {};
    for (final entry in tokens.entries) {
      if (isTeammate(entry.key, mover)) continue;
      final groupId = _teamGroupId(entry.key);
      for (final other in entry.value) {
        if (!other.isInYard && other.progress <= 50) {
          if ((startOffsets[other.owner]! + other.progress) % 52 == globalIdx) {
            final count = (oppGroupCounts[groupId] ?? 0) + 1;
            oppGroupCounts[groupId] = count;
            if (count >= 2) return true;
          }
        }
      }
    }
    return false;
  }

  List<({List<double> pos, Color color})> get activeBlockades {
    final Map<int, Map<int, List<PlayerColor>>> bySquare = {};
    for (final entry in tokens.entries) {
      final groupId = _teamGroupId(entry.key);
      for (final t in entry.value) {
        if (!t.isInYard && t.progress <= 50) {
          final gIdx = (startOffsets[t.owner]! + t.progress) % 52;
          if (safeSquares.contains(gIdx)) continue;
          bySquare.putIfAbsent(gIdx, () => {});
          bySquare[gIdx]!.putIfAbsent(groupId, () => []).add(t.owner);
        }
      }
    }

    final result = <({List<double> pos, Color color})>[];
    for (final sq in bySquare.entries) {
      for (final grp in sq.value.values) {
        if (grp.length >= 2) {
          final coords = mainPath[sq.key];
          result.add((
            pos: [coords[0].toDouble(), coords[1].toDouble()],
            color: colorValue(grp.first),
          ));
          break;
        }
      }
    }
    return result;
  }

  int _friendlyCountAt(int globalIdx, PlayerColor owner, {Token? exclude}) {
    int count = 0;
    for (final entry in tokens.entries) {
      if (!isTeammate(entry.key, owner)) continue;
      for (final other in entry.value) {
        if (identical(other, exclude)) continue;
        if (!other.isInYard && other.progress <= 50) {
          if ((startOffsets[other.owner]! + other.progress) % 52 == globalIdx) {
            count++;
          }
        }
      }
    }
    return count;
  }

  bool canMove(Token t, int dice) {
    if (t.isHome) return false;
    if (t.isInYard) return dice == 6;
    if (t.progress + dice > 56) return false;

    for (int s = 1; s <= dice; s++) {
      final nextP = t.progress + s;
      if (nextP > 50) break;
      final globalIdx = (startOffsets[t.owner]! + nextP) % 52;
      if (isBlockedByOpponent(globalIdx, t.owner)) {
        return false;
      }
    }
    return true;
  }

  List<Token> get movableTokens {
    if (!hasRolled || isMoving || winnerLabel != null || !isLocalPlayersTurn) return [];
    return tokens[controllableColor]!.where((t) => canMove(t, diceValue)).toList();
  }

  /// Move Destination Preview: የሚንቀሳቀሱ ጠጠሮች የሚያርፉበትን ሳጥን (መብላት/Safe/መደበኛ) ይጠቁማል
  List<MovePreview> get moveDestinationPreviews {
    if (!hasRolled || isMoving || isRolling || winnerLabel != null || !isLocalPlayersTurn || isCurrentPlayerBot) {
      return const [];
    }
    final moves = movableTokens;
    if (moves.isEmpty) return const [];

    final previews = <MovePreview>[];
    for (final t in moves) {
      final nextProg = t.isInYard ? 0 : t.progress + diceValue;
      late final List<double> destPos;
      bool isCap = false;
      bool isSafe = false;

      if (nextProg <= 50) {
        final gIdx = (startOffsets[t.owner]! + nextProg) % 52;
        destPos = [mainPath[gIdx][0].toDouble(), mainPath[gIdx][1].toDouble()];
        isSafe = safeSquares.contains(gIdx);
        if (!isSafe && !isBlockedByOpponent(gIdx, t.owner)) {
          isCap = _bestOpponentAt(gIdx, t.owner) != null;
        }
      } else {
        final hIdx = (nextProg - 51).clamp(0, 5);
        final hc = homeColumns[t.owner]![hIdx];
        destPos = [hc[0].toDouble(), hc[1].toDouble()];
        isSafe = true;
      }

      previews.add(MovePreview(
        token: t,
        pos: destPos,
        color: colorValue(t.owner),
        isCapture: isCap,
        isSafeOrHome: isSafe,
      ));
    }
    return previews;
  }

  /// ለOnline-Only 15s Timer ሰዓት ሲያልቅ ዳይሱን ወይም ጠጠሩን በራሱ ያጫውታል
  Future<void> forceAutoPlayOnTimeout() async {
    if (!isOnline || !isLocalPlayersTurn || isRolling || isMoving || winnerLabel != null || _disposed) {
      return;
    }
    if (!hasRolled) {
      await rollDice();
      return;
    }
    final moves = movableTokens;
    if (moves.isNotEmpty) {
      await moveToken(_chooseExpertMove(moves));
    }
  }

  Future<void> rollDice() async {
    if (hasRolled || isRolling || isMoving || winnerLabel != null || _disposed || !isLocalPlayersTurn) {
      return;
    }

    isRolling = true;
    statusMessage = S.t('rolling_dice');
    SoundManager.instance.playDiceRoll();
    _safeNotify();

    const delays = [40, 45, 50, 60, 75, 95, 115];
    for (final ms in delays) {
      if (_disposed) return;
      diceValue = _rng.nextInt(6) + 1;
      _safeNotify();
      await Future.delayed(Duration(milliseconds: ms));
    }

    if (_disposed) return;
    isRolling = false;

    if (diceValue == 6) {
      consecutiveSixes++;
      if (consecutiveSixes == 3) {
        statusMessage = S.t('three_sixes');
        consecutiveSixes = 0;
        _safeNotify();
        await Future.delayed(const Duration(milliseconds: 650));
        _nextTurn();
        return;
      }
      sixBonusEventId++;
      lastSixColor = colorValue(currentPlayer);
      SoundManager.instance.playSixBonus();
      if (GameStore.hapticsEnabled) HapticFeedback.mediumImpact();
    } else {
      consecutiveSixes = 0;
    }

    hasRolled = true;
    final moves = movableTokens;

    if (moves.isEmpty) {
      statusMessage = S.t('no_moves');
      _safeNotify();
      await Future.delayed(const Duration(milliseconds: 550));
      _nextTurn();
      return;
    }

    if (moves.length == 1 || isCurrentPlayerBot) {
      statusMessage = isCurrentPlayerBot
          ? '${playerName(currentPlayer)} ${S.t('bot_playing')}'
          : S.t('moving_token');
      _safeNotify();
      await Future.delayed(const Duration(milliseconds: 300));
      await moveToken(isCurrentPlayerBot ? _chooseAiMove(moves) : moves.first);
    } else {
      statusMessage = isAssistingTeammate
          ? '${playerName(currentPlayer)} ${S.t('assisting_label')} ${playerName(controllableColor)}'
          : S.t('select_token');
      _safeNotify();
      _emitOnline();
    }
  }

  Token _chooseAiMove(List<Token> moves) {
    if (moves.length == 1) return moves.first;
    switch (aiDifficulty) {
      case AiDifficulty.beginner:
        if (_rng.nextDouble() < 0.70) return moves[_rng.nextInt(moves.length)];
        return _chooseMediumMove(moves);
      case AiDifficulty.medium:
        return _chooseMediumMove(moves);
      case AiDifficulty.expert:
        return _chooseExpertMove(moves);
    }
  }

  Token _chooseMediumMove(List<Token> moves) {
    for (final t in moves) {
      if (!t.isInYard && t.progress + diceValue <= 50) {
        final target = (startOffsets[t.owner]! + t.progress + diceValue) % 52;
        if (!safeSquares.contains(target) &&
            !isBlockedByOpponent(target, t.owner) &&
            _bestOpponentAt(target, t.owner) != null) {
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
    final sorted = List<Token>.from(moves)..sort((a, b) => b.progress.compareTo(a.progress));
    return sorted.first;
  }

  Token _chooseExpertMove(List<Token> moves) {
    Token best = moves.first;
    double bestScore = -1e9;

    for (final t in moves) {
      double score = 0;
      final nextProg = t.isInYard ? 0 : t.progress + diceValue;

      if (!t.isInYard && t.progress <= 50) {
        final curGlobal = (startOffsets[t.owner]! + t.progress) % 52;
        final isPartOfBlock =
            !safeSquares.contains(curGlobal) && _friendlyCountAt(curGlobal, t.owner, exclude: t) >= 1;
        if (isPartOfBlock) {
          score -= 22;
        } else if (_isThreatened(curGlobal, t.owner)) {
          score += 75 + t.progress * 0.8;
        }
        if (safeSquares.contains(curGlobal)) score -= 18;
      }

      if (nextProg == 56) {
        score += 135;
      } else if (nextProg > 50) {
        score += 90 + (nextProg - 50) * 4;
      } else {
        final targetGlobal = (startOffsets[t.owner]! + nextProg) % 52;
        if (t.isInYard) score += 55;
        if (!safeSquares.contains(targetGlobal)) {
          final victim = _bestOpponentAt(targetGlobal, t.owner);
          if (victim != null) score += 140 + victim.progress * 1.6;
        }
        if (safeSquares.contains(targetGlobal)) {
          score += 52;
        } else if (_friendlyCountAt(targetGlobal, t.owner, exclude: t) >= 1) {
          score += 64;
        } else if (_isThreatened(targetGlobal, t.owner)) {
          score -= (60 + nextProg * 0.7);
        }
        score += nextProg * 0.55;
      }

      if (score > bestScore) {
        bestScore = score;
        best = t;
      }
    }
    return best;
  }

  Token? _bestOpponentAt(int globalIdx, PlayerColor mover) {
    if (isBlockedByOpponent(globalIdx, mover)) return null;
    Token? bestVictim;
    for (final entry in tokens.entries) {
      if (isTeammate(entry.key, mover)) continue;
      for (final other in entry.value) {
        if (!other.isInYard && other.progress <= 50) {
          if ((startOffsets[other.owner]! + other.progress) % 52 == globalIdx) {
            if (bestVictim == null || other.progress > bestVictim.progress) {
              bestVictim = other;
            }
          }
        }
      }
    }
    return bestVictim;
  }

  bool _isThreatened(int globalIdx, PlayerColor owner) {
    if (safeSquares.contains(globalIdx)) return false;
    for (final entry in tokens.entries) {
      if (isTeammate(entry.key, owner)) continue;
      for (final other in entry.value) {
        if (!other.isInYard && other.progress <= 50) {
          final oppGlobal = (startOffsets[other.owner]! + other.progress) % 52;
          final dist = (globalIdx - oppGlobal + 52) % 52;
          if (dist >= 1 && dist <= 6 && (other.progress + dist) <= 50) return true;
        }
      }
    }
    return false;
  }
  Future<void> moveToken(Token t) async {
    if (!hasRolled || isMoving || !canMove(t, diceValue) || _disposed || !isLocalPlayersTurn) {
      return;
    }

    hasRolled = false;
    isMoving = true;
    hoppingToken = t;
    _safeNotify();

    if (t.isInYard) {
      t.progress = 0;
      hopTick++;
      SoundManager.instance.playStep();
      _safeNotify();
      await Future.delayed(const Duration(milliseconds: 210));
    } else {
      for (int s = 0; s < diceValue; s++) {
        if (_disposed) return;
        t.progress += 1;
        hopTick++;
        SoundManager.instance.playStep();
        _safeNotify();
        await Future.delayed(const Duration(milliseconds: 145));
      }
    }

    hoppingToken = null;
    if (_disposed) return;

    bool bonusTurn = (diceValue == 6 || t.isHome);
    bool captured = false;

    if (t.isHome) {
      SoundManager.instance.playHome();
      if (GameStore.hapticsEnabled) HapticFeedback.mediumImpact();
    }

    if (t.progress <= 50) {
      final idx = (startOffsets[t.owner]! + t.progress) % 52;
      if (!safeSquares.contains(idx) && !isBlockedByOpponent(idx, t.owner)) {
        for (final entry in tokens.entries) {
          if (isTeammate(entry.key, t.owner)) continue;
          for (final other in entry.value) {
            if (!other.isInYard && other.progress <= 50) {
              if ((startOffsets[other.owner]! + other.progress) % 52 == idx) {
                lastCapturePos = tokenGridPosition(other);
                lastCaptureColor = colorValue(other.owner);
                captureEventId++;
                other.progress = -1;
                captures[currentPlayer] = (captures[currentPlayer] ?? 0) + 1;
                captured = true;
                bonusTurn = true;
              }
            }
          }
        }
      }
    }

    if (captured) {
      SoundManager.instance.playCapture();
      if (GameStore.hapticsEnabled) HapticFeedback.heavyImpact();
    }

    isMoving = false;
    _checkWinner();

    if (winnerLabel != null) {
      if (!isOnline) GameStore.savedMatch = null;
      statusMessage = winnerLabel!;
      SoundManager.instance.playWin();
      _safeNotify();
      _emitOnline();
      return;
    }

    if (bonusTurn) {
      statusMessage = captured
          ? S.t('captured_bonus')
          : (t.isHome ? S.t('home_bonus') : S.t('six_bonus'));
      _safeNotify();
      _emitOnline();
      if (isCurrentPlayerBot) {
        await Future.delayed(const Duration(milliseconds: 520));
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
      if (teamA) winnerLabel = 'TEAM A ${S.t('won_suffix')}';
      if (teamB) winnerLabel = 'TEAM B ${S.t('won_suffix')}';
    } else {
      if (homeCount(currentPlayer) >= needed) {
        winnerLabel = '${playerName(currentPlayer)} ${S.t('won_suffix')}';
      }
    }
  }

  void _nextTurn() {
    if (_disposed) return;
    hasRolled = false;
    consecutiveSixes = 0;
    currentTurnIdx = (currentTurnIdx + 1) % activePlayers.length;
    if (isOnline) {
      statusMessage = isLocalPlayersTurn
          ? S.t('online_your_turn')
          : '${playerName(currentPlayer)} — ${S.t('online_waiting_turn')}';
      _safeNotify();
      _emitOnline();
      return;
    }

    statusMessage = _turnPrompt();
    _safeNotify();

    if (isCurrentPlayerBot && winnerLabel == null) {
      Future.delayed(const Duration(milliseconds: 500), rollDice);
    }
  }
}
