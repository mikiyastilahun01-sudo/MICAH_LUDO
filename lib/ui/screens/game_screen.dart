import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../engine/ludo_engine.dart';
import '../../theme/micah_theme.dart';
import '../widgets/ludo_board.dart';

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final List<PlayerColor> players;
  final Set<PlayerColor> bots;
  final bool hapticsEnabled;
  final VoidCallback? onWinReward;

  const GameScreen({
    super.key,
    required this.mode,
    required this.players,
    required this.bots,
    this.hapticsEnabled = true,
    this.onWinReward,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final LudoEngine engine;
  bool _rewardGranted = false;

  @override
  void initState() {
    super.initState();
    engine = LudoEngine(
      mode: widget.mode,
      activePlayers: widget.players,
      bots: widget.bots,
      hapticsEnabled: widget.hapticsEnabled,
    );
    engine.addListener(_onEngineUpdate);
  }

  void _onEngineUpdate() {
    if (engine.winnerLabel != null && !_rewardGranted) {
      _rewardGranted = true;
      widget.onWinReward?.call();
      if (widget.hapticsEnabled) HapticFeedback.heavyImpact();
    }
  }

  @override
  void dispose() {
    engine.removeListener(_onEngineUpdate);
    engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modeTitle = switch (widget.mode) {
      GameMode.classic => 'CLASSIC MODE',
      GameMode.computer => 'VS COMPUTER',
      GameMode.team => 'TEAM MODE (2v2)',
    };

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
                  // 1. Top App Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: MicahColors.iceWhite),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Text(
                            modeTitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: MicahColors.iceWhite,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh_rounded, color: MicahColors.electricCyan),
                          tooltip: 'እንደገና ጀምር',
                          onPressed: () {
                            _rewardGranted = false;
                            engine.resetGame();
                          },
                        ),
                      ],
                    ),
                  ),

                  // 2. የላይ ተጫዋቾች (Red & Green)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _playerBadge(PlayerColor.red),
                        _playerBadge(PlayerColor.green),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // 3. ዋናው 15x15 Neon ሉዶ ቦርድ
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: LudoBoardWidget(engine: engine),
                  ),

                  const Spacer(),

                  // 4. የታች ተጫዋቾች (Blue & Yellow)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _playerBadge(PlayerColor.blue),
                        _playerBadge(PlayerColor.yellow),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // 5. Status Bar & Roll Button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: MicahColors.midnightNavy.withAlpha(220),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: turnColor, width: 2),
                        boxShadow: [
                          BoxShadow(color: turnColor.withAlpha(90), blurRadius: 14),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(color: turnColor, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              engine.statusMessage,
                              style: const TextStyle(
                                color: MicahColors.iceWhite,
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          if (engine.winnerLabel != null)
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: MicahColors.neonLime,
                                foregroundColor: MicahColors.midnightNavy,
                              ),
                              onPressed: () {
                                _rewardGranted = false;
                                engine.resetGame();
                              },
                              child: const Text('ድጋሚ ተጫወት', style: TextStyle(fontWeight: FontWeight.w900)),
                            )
                          else if (!engine.isCurrentPlayerBot && !engine.hasRolled && !engine.isRolling && !engine.isMoving)
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: MicahColors.neonLime,
                                foregroundColor: MicahColors.midnightNavy,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              ),
                              onPressed: () {
                                if (widget.hapticsEnabled) HapticFeedback.mediumImpact();
                                engine.rollDice();
                              },
                              child: const Text('ROLL', style: TextStyle(fontWeight: FontWeight.w900)),
                            ),
                        ],
                      ),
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

  Widget _playerBadge(PlayerColor color) {
    final active = engine.activePlayers.contains(color);
    if (!active) return const SizedBox(width: 140);

    final isTurn = engine.currentPlayer == color;
    final cVal = engine.colorValue(color);
    final homeCount = engine.tokens[color]!.where((t) => t.isHome).length;
    final team = engine.teamTag(color);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: 152,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isTurn ? cVal.withAlpha(55) : MicahColors.midnightNavy.withAlpha(200),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTurn ? MicahColors.neonLime : cVal.withAlpha(150),
          width: isTurn ? 2.4 : 1.3,
        ),
        boxShadow: isTurn ? [BoxShadow(color: cVal.withAlpha(110), blurRadius: 12)] : [],
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: cVal,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Icon(
              engine.bots.contains(color) ? Icons.smart_toy_rounded : Icons.person_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  engine.playerName(color),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: MicahColors.iceWhite,
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
                Text(
                  team.isNotEmpty ? '$team • $homeCount/4' : 'Home: $homeCount/4',
                  style: TextStyle(
                    color: isTurn ? MicahColors.neonLime : MicahColors.steelGray,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
