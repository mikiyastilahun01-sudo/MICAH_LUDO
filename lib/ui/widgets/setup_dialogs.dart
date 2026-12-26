import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../theme/micah_theme.dart';
import '../screens/game_screen.dart';

void showLudoRulesDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: MicahColors.midnightNavy,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: MicahColors.electricCyan, width: 2),
      ),
      title: const Text(
        'የጨዋታው ህግጋት',
        style: TextStyle(color: MicahColors.neonLime, fontWeight: FontWeight.w900),
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ጠጠር ከቤት ለማውጣት 6 መውጣት አለበት።', style: TextStyle(color: MicahColors.iceWhite, fontSize: 13)),
          SizedBox(height: 6),
          Text('• 6 ሲወጣ፣ ጠጠር ስትበላ ወይም ቤት ስታስገባ ድጋሚ ተራ ታገኛለህ።', style: TextStyle(color: MicahColors.iceWhite, fontSize: 13)),
          SizedBox(height: 6),
          Text('• ኮከብ (☆) እና የመነሻ ቀለም ሳጥኖች Safe Zone ናቸው።', style: TextStyle(color: MicahColors.iceWhite, fontSize: 13)),
          SizedBox(height: 6),
          Text('• Quick Mode (2 ድል ሲሞላ ይከፈታል)፦ 1 ጠጠር ውጪ ይጀምራል፤ 2 ጠጠር ቀድሞ ያስገባ ያሸንፋል።', style: TextStyle(color: MicahColors.iceWhite, fontSize: 13)),
          SizedBox(height: 6),
          Text('• Team Mode (2v2)፦ ቀይ+ቢጫ vs አረንጓዴ+ሰማያዊ። ጓደኛህን አትበላም።', style: TextStyle(color: MicahColors.iceWhite, fontSize: 13)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('ገባኝ', style: TextStyle(color: MicahColors.electricCyan, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

void showChooseGameModeDialog(
  BuildContext context, {
  required GameMode baseMode,
  required VoidCallback onStateChanged,
}) {
  final unlocked = GameStore.isQuickModeUnlocked;

  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: MicahColors.bgGradient,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: MicahColors.electricCyan, width: 2.5),
              boxShadow: [BoxShadow(color: MicahColors.electricCyan.withAlpha(90), blurRadius: 24)],
            ),
            child: Column(
              children: [
                const Text(
                  'Choose Game Mode',
                  style: TextStyle(
                    color: MicahColors.royalGold,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 18),
                // CLASSIC MODE BUTTON
                _bigModeBtn(
                  label: 'CLASSIC MODE',
                  bgGradient: const LinearGradient(colors: [MicahColors.electricCyan, MicahColors.electricBlue]),
                  textColor: Colors.white,
                  borderColor: MicahColors.iceWhite,
                  onTap: () {
                    Navigator.pop(ctx);
                    showChooseColorAndNameDialog(
                      context,
                      baseMode: baseMode,
                      variant: RuleVariant.classic,
                      onStateChanged: onStateChanged,
                    );
                  },
                ),
                const SizedBox(height: 14),
                // QUICK MODE (WIN TWICE TO UNLOCK)
                _bigModeBtn(
                  label: unlocked
                      ? 'QUICK MODE ⚡'
                      : 'WIN TWICE TO UNLOCK (${GameStore.totalWins}/2)',
                  bgGradient: unlocked
                      ? const LinearGradient(colors: [MicahColors.neonLime, MicahColors.limeDark])
                      : const LinearGradient(colors: [Color(0xFF0E2924), Color(0xFF091B18)]),
                  textColor: unlocked ? MicahColors.midnightNavy : MicahColors.neonLime,
                  borderColor: unlocked ? MicahColors.neonLime : MicahColors.steelGray,
                  onTap: () {
                    if (!unlocked) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Quick Mode ለመክፈት 2 ጨዋታ አሸንፍ (አሁን: ${GameStore.totalWins}/2)'),
                        ),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    showChooseColorAndNameDialog(
                      context,
                      baseMode: baseMode,
                      variant: RuleVariant.quick,
                      onStateChanged: onStateChanged,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // BACK BUTTON
          InkWell(
            onTap: () => Navigator.pop(ctx),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: MicahColors.electricBlue,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MicahColors.royalGold, width: 2),
              ),
              child: const Icon(Icons.undo_rounded, color: MicahColors.royalGold, size: 28),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _bigModeBtn({
  required String label,
  required Gradient bgGradient,
  required Color textColor,
  required Color borderColor,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        gradient: bgGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Center(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 17),
        ),
      ),
    ),
  );
}

void showChooseColorAndNameDialog(
  BuildContext context, {
  required GameMode baseMode,
  required RuleVariant variant,
  required VoidCallback onStateChanged,
}) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _ColorAndNameDialog(
      baseMode: baseMode,
      variant: variant,
      onStateChanged: onStateChanged,
    ),
  );
}

class _ColorAndNameDialog extends StatefulWidget {
  final GameMode baseMode;
  final RuleVariant variant;
  final VoidCallback onStateChanged;

  const _ColorAndNameDialog({
    required this.baseMode,
    required this.variant,
    required this.onStateChanged,
  });

  @override
  State<_ColorAndNameDialog> createState() => _ColorAndNameDialogState();
}

class _ColorAndNameDialogState extends State<_ColorAndNameDialog> {
  int playerCount = 2;
  int twoPlayerPair = 0; // 0 = Blue & Green, 1 = Red & Yellow
  bool teamWithBots = false;

  late final Map<PlayerColor, TextEditingController> controllers;

  @override
  void initState() {
    super.initState();
    if (widget.baseMode == GameMode.team) playerCount = 4;
    controllers = {
      PlayerColor.blue: TextEditingController(text: GameStore.playerName),
      PlayerColor.green: TextEditingController(text: 'PLAYER 2'),
      PlayerColor.red: TextEditingController(text: GameStore.playerName),
      PlayerColor.yellow: TextEditingController(text: 'PLAYER 2'),
    };
  }

  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<PlayerColor> get selectedColors {
    if (widget.baseMode == GameMode.team || playerCount == 4) {
      return [PlayerColor.blue, PlayerColor.red, PlayerColor.green, PlayerColor.yellow];
    }
    if (playerCount == 3) {
      return [PlayerColor.blue, PlayerColor.red, PlayerColor.green];
    }
    return twoPlayerPair == 0
        ? [PlayerColor.blue, PlayerColor.green]
        : [PlayerColor.red, PlayerColor.yellow];
  }

  Set<PlayerColor> get selectedBots {
    final active = selectedColors;
    if (widget.baseMode == GameMode.computer) {
      return active.skip(1).toSet();
    }
    if (widget.baseMode == GameMode.team && teamWithBots) {
      return {PlayerColor.red, PlayerColor.green, PlayerColor.yellow};
    }
    return {};
  }

  Color _colorOf(PlayerColor c) {
    return switch (c) {
      PlayerColor.red => MicahColors.ludoRed,
      PlayerColor.green => MicahColors.ludoGreen,
      PlayerColor.yellow => MicahColors.ludoYellow,
      PlayerColor.blue => MicahColors.ludoBlue,
    };
  }

  void _startNewGame() {
    if (GameStore.hapticsEnabled) HapticFeedback.selectionClick();
    final active = selectedColors;
    final names = {
      for (int i = 0; i < active.length; i++)
        active[i]: controllers[active[i]]!.text.trim().isEmpty
            ? 'PLAYER ${i + 1}'
            : controllers[active[i]]!.text.trim(),
    };
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          mode: widget.baseMode,
          variant: widget.variant,
          players: active,
          bots: selectedBots,
          customNames: names,
          onFinished: widget.onStateChanged,
        ),
      ),
    );
  }

  void _loadSavedGame() {
    final snap = GameStore.savedMatch;
    if (snap == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('የተቀመጠ ጨዋታ የለም — አዲስ ጨዋታ ጀምር')),
      );
      return;
    }
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          mode: snap.mode,
          variant: snap.variant,
          players: snap.activePlayers,
          bots: snap.bots,
          customNames: snap.customNames,
          restoreFrom: snap,
          onFinished: widget.onStateChanged,
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final active = selectedColors;
    final titleTag = widget.variant == RuleVariant.quick ? 'QUICK MODE' : 'CLASSIC MODE';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Mode Badge + ? Rules Button
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  titleTag,
                  style: const TextStyle(color: MicahColors.royalGold, fontWeight: FontWeight.w900, fontSize: 18),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => showLudoRulesDialog(context),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: MicahColors.electricBlue,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: MicahColors.royalGold, width: 1.5),
                    ),
                    child: const Center(
                      child: Text('?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: MicahColors.bgGradient,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: MicahColors.electricCyan, width: 2.4),
                boxShadow: [BoxShadow(color: MicahColors.electricCyan.withAlpha(80), blurRadius: 20)],
              ),
              child: Column(
                children: [
                  const Text(
                    'Choose Color And Name',
                    style: TextStyle(color: MicahColors.royalGold, fontWeight: FontWeight.w900, fontSize: 18),
                  ),
                  const SizedBox(height: 14),

                  // 2P Pair Selector ወይም 3P/4P List
                  if (widget.baseMode != GameMode.team && playerCount == 2) ...[
                    _pairBox(0, [PlayerColor.blue, PlayerColor.green]),
                    const SizedBox(height: 10),
                    _pairBox(1, [PlayerColor.red, PlayerColor.yellow]),
                  ] else ...[
                    for (final c in active) _singleNameRow(c),
                  ],

                  const SizedBox(height: 14),

                  // 2P / 3P / 4P ወይም Team Mode Buttons
                  if (widget.baseMode == GameMode.team)
                    Row(
                      children: [
                        Expanded(
                          child: _countBtn('4 Humans', !teamWithBots, () => setState(() => teamWithBots = false)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _countBtn('You + Bots', teamWithBots, () => setState(() => teamWithBots = true)),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(child: _countBtn('2P', playerCount == 2, () => setState(() => playerCount = 2))),
                        const SizedBox(width: 8),
                        Expanded(child: _countBtn('3P', playerCount == 3, () => setState(() => playerCount = 3))),
                        const SizedBox(width: 8),
                        Expanded(child: _countBtn('4P', playerCount == 4, () => setState(() => playerCount = 4))),
                      ],
                    ),

                  const SizedBox(height: 16),

                  // Bottom Row: Back | Load | PLAY
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: MicahColors.electricBlue,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: MicahColors.royalGold, width: 1.8),
                          ),
                          child: const Icon(Icons.undo_rounded, color: MicahColors.royalGold, size: 24),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: _loadSavedGame,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: GameStore.hasSavedMatch ? MicahColors.navySurface : MicahColors.deepNavy,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: GameStore.hasSavedMatch ? MicahColors.royalGold : MicahColors.steelGray,
                                width: 1.8,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.save_rounded,
                                    color: GameStore.hasSavedMatch ? MicahColors.royalGold : MicahColors.steelGray,
                                    size: 18),
                                const SizedBox(width: 5),
                                Text(
                                  'Load',
                                  style: TextStyle(
                                    color: GameStore.hasSavedMatch ? MicahColors.iceWhite : MicahColors.steelGray,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: _startNewGame,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [MicahColors.neonLime, MicahColors.limeDark]),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white, width: 1.8),
                            ),
                            child: const Center(
                              child: Text(
                                'PLAY',
                                style: TextStyle(
                                  color: MicahColors.midnightNavy,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pairBox(int pairIndex, List<PlayerColor> pairColors) {
    final selected = twoPlayerPair == pairIndex;
    return InkWell(
      onTap: () => setState(() => twoPlayerPair = pairIndex),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: MicahColors.navySurface.withAlpha(selected ? 235 : 130),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? MicahColors.neonLime : MicahColors.steelGray.withAlpha(110),
            width: selected ? 2.2 : 1.3,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: selected ? MicahColors.neonLime : MicahColors.midnightNavy,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: MicahColors.electricCyan),
              ),
              child: selected
                  ? const Icon(Icons.check_rounded, color: MicahColors.midnightNavy, size: 22)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  for (final c in pairColors) _singleNameRow(c),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _singleNameRow(PlayerColor c) {
    final isBot = selectedBots.contains(c);
    final teamLabel = widget.baseMode == GameMode.team
        ? ((c == PlayerColor.red || c == PlayerColor.yellow) ? 'A' : 'B')
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: _colorOf(c),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.6),
            ),
            child: teamLabel != null
                ? Center(
                    child: Text(teamLabel,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                  )
                : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 36,
              child: TextField(
                controller: controllers[c],
                style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w700, fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  filled: true,
                  fillColor: MicahColors.midnightNavy,
                  suffixText: isBot ? 'AI' : null,
                  suffixStyle: const TextStyle(color: MicahColors.neonLime, fontWeight: FontWeight.bold, fontSize: 11),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: MicahColors.electricCyan.withAlpha(110)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: MicahColors.neonLime, width: 1.5),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _countBtn(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(colors: [MicahColors.electricCyan, MicahColors.electricBlue])
              : null,
          color: active ? null : MicahColors.midnightNavy,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? MicahColors.royalGold : MicahColors.steelGray.withAlpha(140),
            width: active ? 2 : 1.3,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : MicahColors.steelGray,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}
