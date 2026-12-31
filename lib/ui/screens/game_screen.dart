import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../widgets/ludo_board.dart';
import '../widgets/setup_dialogs.dart';

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final RuleVariant variant;
  final AiDifficulty aiDifficulty;
  final List<PlayerColor> players;
  final Set<PlayerColor> bots;
  final Map<PlayerColor, String> customNames;
  final SavedMatchSnapshot? restoreFrom;
  final VoidCallback? onFinished;

  const GameScreen({
    super.key,
    required this.mode,
    required this.variant,
    this.aiDifficulty = AiDifficulty.medium,
    required this.players,
    required this.bots,
    required this.customNames,
    this.restoreFrom,
    this.onFinished,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final LudoEngine engine;
  bool _rewardHandled = false;

  @override
  void initState() {
    super.initState();
    engine = LudoEngine(
      mode: widget.mode,
      variant: widget.variant,
      aiDifficulty: widget.aiDifficulty,
      activePlayers: widget.players,
      bots: widget.bots,
      customNames: widget.customNames,
      hapticsEnabled: GameStore.hapticsEnabled,
      restoreFrom: widget.restoreFrom,
    );
    engine.addListener(_onUpdate);
  }

  void _onUpdate() {
    if (engine.winnerLabel != null && !_rewardHandled) {
      _rewardHandled = true;
      GameStore.recordWin(rewardCoins: 500);
      widget.onFinished?.call();
      if (GameStore.hapticsEnabled) HapticFeedback.heavyImpact();
    }
  }

  @override
  void dispose() {
    if (engine.winnerLabel == null) {
      GameStore.savedMatch = engine.exportSnapshot();
    }
    engine.removeListener(_onUpdate);
    engine.dispose();
    super.dispose();
  }

  String get _aiBadgeText {
    return switch (widget.aiDifficulty) {
      AiDifficulty.beginner => 'AI: ${S.t('ai_beginner').toUpperCase()}',
      AiDifficulty.medium => 'AI: ${S.t('ai_medium').toUpperCase()}',
      AiDifficulty.expert => 'AI: ${S.t('ai_expert').toUpperCase()}',
    };
  }

  void _showRankingDialog() {
    final ranked = engine.rankedPlayers;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MicahColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: MicahColors.cyanHairline),
        ),
        title: Text(
          S.t('current_ranking'),
          style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < ranked.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: engine.colorValue(ranked[i]),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        engine.playerName(ranked[i]),
                        style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '🏠 ${engine.homeCount(ranked[i])}/${engine.tokensNeededToWin}  ⚔ ${engine.captures[ranked[i]] ?? 0}',
                      style: const TextStyle(color: MicahColors.neonLime, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(S.t('close'), style: const TextStyle(color: MicahColors.electricCyan)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = MicahLayout.isCompact(context);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: MicahColors.bgGradient),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: engine,
            builder: (context, _) {
              final turnColor = engine.colorValue(engine.currentPlayer);
              return Column(
                children: [
                  // 1. Top Status & AI Level Bar
                  Padding(
                    padding: EdgeInsets.fromLTRB(12, compact ? 4 : 8, 12, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: MicahColors.surfaceCard(
                              borderColor: turnColor.withAlpha(180),
                              radius: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(color: turnColor, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    engine.statusMessage,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: MicahColors.iceWhite,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (widget.bots.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: MicahColors.surfaceCard(
                              borderColor: MicahColors.cyanHairline,
                              radius: 14,
                            ),
                            child: Text(
                              _aiBadgeText,
                              style: const TextStyle(
                                color: MicahColors.neonLime,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const Spacer(),

                  // 2. Top Corner Docks (Red & Green)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _cornerPlayerDock(PlayerColor.red, isRightSide: false),
                        _cornerPlayerDock(PlayerColor.green, isRightSide: true),
                      ],
                    ),
                  ),

                  // 3. Responsive Ludo Board
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: LudoBoardWidget(engine: engine),
                    ),
                  ),

                  // 4. Bottom Corner Docks (Blue & Yellow)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _cornerPlayerDock(PlayerColor.blue, isRightSide: false),
                        _cornerPlayerDock(PlayerColor.yellow, isRightSide: true),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Winner Action
                  if (engine.winnerLabel != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: MicahColors.neonLime,
                          foregroundColor: MicahColors.midnightNavy,
                        ),
                        onPressed: () {
                          _rewardHandled = false;
                          engine.resetGame();
                        },
                        icon: const Icon(Icons.replay_rounded),
                        label: Text(
                          S.t('play_again_reward'),
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),

                  // 5. Clean Bottom Control Bar
                  Padding(
                    padding: EdgeInsets.fromLTRB(12, 4, 12, compact ? 8 : 12),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: _showRankingDialog,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: MicahColors.surfaceCard(borderColor: MicahColors.subtleBorder, radius: 14),
                            child: Row(
                              children: [
                                const Icon(Icons.emoji_events_rounded, color: MicahColors.royalGold, size: 19),
                                const SizedBox(width: 6),
                                Text(
                                  S.t('ranking_short'),
                                  style: const TextStyle(
                                    color: MicahColors.iceWhite,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _iconBtn(Icons.help_outline_rounded, () => showLudoRulesDialog(context)),
                        const Spacer(),
                        _iconBtn(Icons.refresh_rounded, () {
                          _rewardHandled = false;
                          engine.resetGame();
                        }),
                        const SizedBox(width: 8),
                        _iconBtn(Icons.arrow_back_rounded, () {
                          widget.onFinished?.call();
                          Navigator.pop(context);
                        }),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 44,
        height: 44,
        decoration: MicahColors.surfaceCard(borderColor: MicahColors.subtleBorder, radius: 14),
        child: Icon(icon, color: MicahColors.electricCyan, size: 21),
      ),
    );
  }

  Widget _cornerPlayerDock(PlayerColor color, {required bool isRightSide}) {
    if (!engine.activePlayers.contains(color)) {
      return const SizedBox(width: 128, height: 58);
    }

    final isTurn = engine.currentPlayer == color && engine.winnerLabel == null;
    final canRoll = isTurn && !engine.hasRolled && !engine.isRolling && !engine.isMoving && !engine.isCurrentPlayerBot;
    final cVal = engine.colorValue(color);
    final team = engine.teamTag(color);

    final avatarBox = Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: cVal.withAlpha(48),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: isTurn ? MicahColors.neonLime : cVal.withAlpha(170), width: isTurn ? 1.8 : 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            engine.bots.contains(color) ? Icons.smart_toy_rounded : Icons.person_rounded,
            color: Colors.white,
            size: 19,
          ),
          Text(
            team.isNotEmpty ? team.replaceAll('TEAM ', 'T') : '⚔${engine.captures[color] ?? 0}',
            style: const TextStyle(color: MicahColors.royalGold, fontSize: 10, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );

    final diceBox = GestureDetector(
      onTap: canRoll
          ? () {
              if (GameStore.hapticsEnabled) HapticFeedback.mediumImpact();
              engine.rollDice();
            }
          : null,
      child: AnimatedScale(
        scale: isTurn && engine.isRolling ? 1.12 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: isTurn ? MicahColors.cardElevated : MicahColors.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: canRoll ? MicahColors.neonLime : (isTurn ? MicahColors.electricCyan : MicahColors.subtleBorder),
              width: canRoll ? 2.0 : 1.2,
            ),
            boxShadow: canRoll ? [BoxShadow(color: MicahColors.neonLime.withAlpha(80), blurRadius: 12)] : [],
          ),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: isTurn ? MicahColors.iceWhite : const Color(0xFF334155),
              borderRadius: BorderRadius.circular(8),
            ),
            child: CustomPaint(
              painter: _CornerDicePainter(
                value: isTurn ? engine.diceValue : 6,
                dotColor: isTurn ? MicahColors.midnightNavy : MicahColors.deepNavy,
              ),
            ),
          ),
        ),
      ),
    );

    final turnArrow = canRoll
        ? Icon(
            isRightSide ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
            color: MicahColors.neonLime,
            size: 22,
          )
        : const SizedBox(width: 22);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: isRightSide
          ? [turnArrow, const SizedBox(width: 4), diceBox, const SizedBox(width: 6), avatarBox]
          : [avatarBox, const SizedBox(width: 6), diceBox, const SizedBox(width: 4), turnArrow],
    );
  }
}

class _CornerDicePainter extends CustomPainter {
  final int value;
  final Color dotColor;
  _CornerDicePainter({required this.value, required this.dotColor});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = dotColor;
    final r = size.width * 0.13;
    final tl = Offset(size.width * 0.23, size.height * 0.23);
    final tr = Offset(size.width * 0.77, size.height * 0.23);
    final ml = Offset(size.width * 0.23, size.height * 0.50);
    final mc = Offset(size.width * 0.50, size.height * 0.50);
    final mr = Offset(size.width * 0.77, size.height * 0.50);
    final bl = Offset(size.width * 0.23, size.height * 0.77);
    final br = Offset(size.width * 0.77, size.height * 0.77);

    final dots = switch (value) {
      1 => [mc],
      2 => [tl, br],
      3 => [tl, mc, br],
      4 => [tl, tr, bl, br],
      5 => [tl, tr, mc, bl, br],
      _ => [tl, tr, ml, mr, bl, br],
    };
    for (final d in dots) {
      canvas.drawCircle(d, r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _CornerDicePainter old) =>
      old.value != value || old.dotColor != dotColor;
}
