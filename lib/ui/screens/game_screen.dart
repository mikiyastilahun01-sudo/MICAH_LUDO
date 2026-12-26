import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../theme/micah_theme.dart';
import '../widgets/ludo_board.dart';
import '../widgets/setup_dialogs.dart';

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final RuleVariant variant;
  final List<PlayerColor> players;
  final Set<PlayerColor> bots;
  final Map<PlayerColor, String> customNames;
  final SavedMatchSnapshot? restoreFrom;
  final VoidCallback? onFinished;

  const GameScreen({
    super.key,
    required this.mode,
    required this.variant,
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

  void _showRankingDialog() {
    final ranked = engine.rankedPlayers;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MicahColors.midnightNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: MicahColors.royalGold, width: 2),
        ),
        title: const Text(
          'CURRENT RANKING',
          style: TextStyle(color: MicahColors.royalGold, fontWeight: FontWeight.w900),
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
                        style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text(
                      '🏠 ${engine.homeCount(ranked[i])}/${engine.tokensNeededToWin}  ⚔ ${engine.captures[ranked[i]] ?? 0}',
                      style: const TextStyle(color: MicahColors.neonLime, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ዝጋ', style: TextStyle(color: MicahColors.electricCyan)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: MicahColors.bgGradient),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: engine,
            builder: (context, _) {
              return Column(
                children: [
                  const SizedBox(height: 6),
                  // Status Banner
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: MicahColors.midnightNavy.withAlpha(220),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: engine.colorValue(engine.currentPlayer), width: 1.8),
                      ),
                      child: Text(
                        engine.statusMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ),
                  ),

                  const Spacer(),

                  // የላይኛው 2 ማዕዘን ዳይሶች (Red = Left, Green = Right)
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

                  // ዋናው 15x15 Neon ሉዶ ቦርድ
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: LudoBoardWidget(engine: engine),
                  ),

                  // የታችኛው 2 ማዕዘን ዳይሶች (Blue = Left, Yellow = Right)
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

                  // ድል ከሆነ Reward Banner
                  if (engine.winnerLabel != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: MicahColors.neonLime,
                          foregroundColor: MicahColors.midnightNavy,
                        ),
                        onPressed: () {
                          _rewardHandled = false;
                          engine.resetGame();
                        },
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('+500 Coins! ድጋሚ ተጫወት', style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),

                  // Bottom Control Bar (CURRENT RANKING | ? | Refresh | Back)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: _showRankingDialog,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: MicahColors.navySurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: MicahColors.royalGold, width: 1.8),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.emoji_events_rounded, color: MicahColors.royalGold, size: 22),
                                SizedBox(width: 6),
                                Text(
                                  'CURRENT\nRANKING',
                                  style: TextStyle(
                                    color: MicahColors.iceWhite,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _squareActionBtn(
                          icon: Icons.question_mark_rounded,
                          onTap: () => showLudoRulesDialog(context),
                        ),
                        const Spacer(),
                        _squareActionBtn(
                          icon: Icons.refresh_rounded,
                          onTap: () {
                            _rewardHandled = false;
                            engine.resetGame();
                          },
                        ),
                        const SizedBox(width: 10),
                        _squareActionBtn(
                          icon: Icons.undo_rounded,
                          onTap: () {
                            widget.onFinished?.call();
                            Navigator.pop(context);
                          },
                        ),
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

  Widget _squareActionBtn({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [MicahColors.electricCyan, MicahColors.electricBlue]),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: MicahColors.royalGold, width: 1.8),
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }

  Widget _cornerPlayerDock(PlayerColor color, {required bool isRightSide}) {
    if (!engine.activePlayers.contains(color)) {
      return const SizedBox(width: 130, height: 62);
    }

    final isTurn = engine.currentPlayer == color && engine.winnerLabel == null;
    final canRoll = isTurn && !engine.hasRolled && !engine.isRolling && !engine.isMoving && !engine.isCurrentPlayerBot;
    final cVal = engine.colorValue(color);
    final team = engine.teamTag(color);

    final avatarBox = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: cVal.withAlpha(65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isTurn ? MicahColors.neonLime : cVal, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            engine.bots.contains(color) ? Icons.smart_toy_rounded : Icons.person_rounded,
            color: Colors.white,
            size: 20,
          ),
          Text(
            team.isNotEmpty ? team.replaceAll('TEAM ', 'T') : '🏅${engine.captures[color] ?? 0}',
            style: const TextStyle(color: MicahColors.royalGold, fontSize: 10, fontWeight: FontWeight.w900),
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
        scale: isTurn && engine.isRolling ? 1.14 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: 54,
          height: 54,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: isTurn ? MicahColors.navySurface : MicahColors.midnightNavy.withAlpha(180),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: canRoll ? MicahColors.neonLime : (isTurn ? MicahColors.electricCyan : MicahColors.steelGray.withAlpha(90)),
              width: canRoll ? 2.6 : 1.6,
            ),
            boxShadow: canRoll ? [BoxShadow(color: MicahColors.neonLime.withAlpha(120), blurRadius: 14)] : [],
          ),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: isTurn ? Colors.white : const Color(0xFF475569),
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
            color: MicahColors.royalGold,
            size: 26,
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
  bool shouldRepaint(covariant _CornerDicePainter old) => old.value != value || old.dotColor != dotColor;
}
