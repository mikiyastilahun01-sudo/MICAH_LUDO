import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../screens/game_screen.dart';

void showLudoRulesDialog(BuildContext context) {
  final rules = [S.t('rule_1'), S.t('rule_2'), S.t('rule_3'), S.t('rule_4'), S.t('rule_5')];
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: MicahColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: MicahColors.cyanHairline),
      ),
      title: Text(
        S.t('rules_title'),
        style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in rules)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(color: MicahColors.neonLime, fontWeight: FontWeight.w900)),
                  Expanded(
                    child: Text(r, style: const TextStyle(color: MicahColors.iceWhite, fontSize: 13, height: 1.35)),
                  ),
                ],
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(S.t('got_it'), style: const TextStyle(color: MicahColors.electricCyan, fontWeight: FontWeight.w800)),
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
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: MicahColors.surfaceCard(borderColor: MicahColors.cyanHairline, radius: 22, softGlow: true),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    S.t('choose_mode'),
                    style: const TextStyle(color: MicahColors.iceWhite, fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: MicahColors.steelGray, size: 22),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _variantCard(
              title: S.t('classic_mode'),
              subtitle: S.t('classic_desc'),
              icon: Icons.grid_view_rounded,
              accent: MicahColors.electricCyan,
              locked: false,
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
            const SizedBox(height: 10),
            _variantCard(
              title: unlocked
                  ? '${S.t('quick_mode')} ⚡'
                  : '${S.t('win_twice_unlock')} (${GameStore.totalWins}/2)',
              subtitle: S.t('quick_desc'),
              icon: unlocked ? Icons.bolt_rounded : Icons.lock_rounded,
              accent: unlocked ? MicahColors.neonLime : MicahColors.steelGray,
              locked: !unlocked,
              onTap: () {
                if (!unlocked) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${S.t('quick_locked_msg')} (${GameStore.totalWins}/2)')),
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
    ),
  );
}

Widget _variantCard({
  required String title,
  required String subtitle,
  required IconData icon,
  required Color accent,
  required bool locked,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: locked ? MicahColors.midnightNavy : MicahColors.cardElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: locked ? MicahColors.subtleBorder : accent.withAlpha(140), width: 1.3),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withAlpha(30),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: locked ? MicahColors.steelGray : MicahColors.iceWhite,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: MicahColors.steelGray, fontSize: 12)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: accent),
        ],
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
  AiDifficulty aiDifficulty = GameStore.selectedAi;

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

  bool get usesAi =>
      widget.baseMode == GameMode.computer ||
      (widget.baseMode == GameMode.team && teamWithBots);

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
    GameStore.selectedAi = aiDifficulty;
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
          aiDifficulty: aiDifficulty,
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.t('no_saved_game'))));
      return;
    }
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          mode: snap.mode,
          variant: snap.variant,
          aiDifficulty: snap.aiDifficulty,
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
    final variantLabel = widget.variant == RuleVariant.quick ? S.t('quick_mode') : S.t('classic_mode');

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: MicahColors.surfaceCard(borderColor: MicahColors.cyanHairline, radius: 22, softGlow: true),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          S.t('setup_title'),
                          style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800, fontSize: 18),
                        ),
                        Text(
                          variantLabel,
                          style: const TextStyle(color: MicahColors.electricCyan, fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.help_outline_rounded, color: MicahColors.steelGray, size: 22),
                    onPressed: () => showLudoRulesDialog(context),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: MicahColors.steelGray, size: 22),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 2P / 3P / 4P ወይም Team Mode Selector
              if (widget.baseMode == GameMode.team)
                Row(
                  children: [
                    Expanded(
                      child: _pillTab(S.t('humans_4'), !teamWithBots, () => setState(() => teamWithBots = false)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _pillTab(S.t('you_plus_bots'), teamWithBots, () => setState(() => teamWithBots = true)),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(child: _pillTab('2P', playerCount == 2, () => setState(() => playerCount = 2))),
                    const SizedBox(width: 8),
                    Expanded(child: _pillTab('3P', playerCount == 3, () => setState(() => playerCount = 3))),
                    const SizedBox(width: 8),
                    Expanded(child: _pillTab('4P', playerCount == 4, () => setState(() => playerCount = 4))),
                  ],
                ),

              // 3-Level AI Difficulty Selector (Beginner / Medium / Expert)
              if (usesAi) ...[
                const SizedBox(height: 14),
                Text(
                  S.t('ai_level'),
                  style: const TextStyle(
                    color: MicahColors.steelGray,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _aiChip(AiDifficulty.beginner, S.t('ai_beginner'), MicahColors.electricCyan)),
                    const SizedBox(width: 8),
                    Expanded(child: _aiChip(AiDifficulty.medium, S.t('ai_medium'), MicahColors.royalGold)),
                    const SizedBox(width: 8),
                    Expanded(child: _aiChip(AiDifficulty.expert, S.t('ai_expert'), MicahColors.neonLime)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  switch (aiDifficulty) {
                    AiDifficulty.beginner => S.t('ai_beginner_sub'),
                    AiDifficulty.medium => S.t('ai_medium_sub'),
                    AiDifficulty.expert => S.t('ai_expert_sub'),
                  },
                  style: const TextStyle(color: MicahColors.steelGray, fontSize: 11.5),
                ),
              ],

              const SizedBox(height: 14),

              // Player Color & Name Inputs
              if (widget.baseMode != GameMode.team && playerCount == 2) ...[
                _pairBox(0, [PlayerColor.blue, PlayerColor.green]),
                const SizedBox(height: 10),
                _pairBox(1, [PlayerColor.red, PlayerColor.yellow]),
              ] else ...[
                for (final c in active) _singleNameRow(c),
              ],

              const SizedBox(height: 16),

              // Bottom Action Row: Load | PLAY
              Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        side: BorderSide(
                          color: GameStore.hasSavedMatch ? MicahColors.electricCyan : MicahColors.subtleBorder,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _loadSavedGame,
                      icon: Icon(
                        Icons.restore_rounded,
                        size: 18,
                        color: GameStore.hasSavedMatch ? MicahColors.electricCyan : MicahColors.steelGray,
                      ),
                      label: Text(
                        S.t('load'),
                        style: TextStyle(
                          color: GameStore.hasSavedMatch ? MicahColors.iceWhite : MicahColors.steelGray,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 5,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: MicahColors.neonLime,
                        foregroundColor: MicahColors.midnightNavy,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _startNewGame,
                      child: Text(
                        S.t('play'),
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _aiChip(AiDifficulty level, String label, Color accent) {
    final active = aiDifficulty == level;
    return InkWell(
      onTap: () => setState(() => aiDifficulty = level),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? accent.withAlpha(38) : MicahColors.midnightNavy,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? accent : MicahColors.subtleBorder, width: 1.3),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: active ? MicahColors.iceWhite : MicahColors.steelGray,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _pillTab(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? MicahColors.electricBlue.withAlpha(75) : MicahColors.midnightNavy,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? MicahColors.electricCyan : MicahColors.subtleBorder, width: 1.3),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: active ? MicahColors.iceWhite : MicahColors.steelGray,
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
            ),
          ),
        ),
      ),
    );
  }

  
  Widget _pairBox(int pairIndex, List<PlayerColor> pairColors) {
    final selected = twoPlayerPair == pairIndex;
    return InkWell(
      onTap: () => setState(() => twoPlayerPair = pairIndex),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? MicahColors.cardElevated : MicahColors.midnightNavy,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? MicahColors.neonLime : MicahColors.subtleBorder, width: 1.4),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? MicahColors.neonLime : MicahColors.steelGray,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(children: [for (final c in pairColors) _singleNameRow(c)]),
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
              border: Border.all(color: Colors.white70, width: 1.4),
            ),
            child: teamLabel != null
                ? Center(
                    child: Text(teamLabel,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 38,
              child: TextField(
                controller: controllers[c],
                style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w600, fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  filled: true,
                  fillColor: MicahColors.midnightNavy,
                  suffixText: isBot ? 'AI' : null,
                  suffixStyle: const TextStyle(color: MicahColors.neonLime, fontWeight: FontWeight.w800, fontSize: 11),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: MicahColors.subtleBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: MicahColors.electricCyan, width: 1.4),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
