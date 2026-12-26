import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../engine/ludo_engine.dart';
import '../../theme/micah_theme.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int coins = 12500;
  int diamonds = 250;
  bool dailyClaimed = false;
  bool hapticsEnabled = true;

  void _launchGame({
    required GameMode mode,
    required List<PlayerColor> players,
    required Set<PlayerColor> bots,
  }) {
    if (hapticsEnabled) HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          mode: mode,
          players: players,
          bots: bots,
          hapticsEnabled: hapticsEnabled,
          onWinReward: () {
            if (mounted) {
              setState(() {
                coins += 500;
                diamonds += 10;
              });
            }
          },
        ),
      ),
    );
  }

  void _showClassicSheet() {
    _showOptionSheet(
      title: 'Classic Mode ምረጥ',
      accent: MicahColors.electricCyan,
      options: [
        _SheetOption(
          label: '2 Players (Red vs Yellow)',
          subtitle: 'በተቃራኒ ማዕዘን 1v1',
          onTap: () => _launchGame(
            mode: GameMode.classic,
            players: [PlayerColor.red, PlayerColor.yellow],
            bots: {},
          ),
        ),
        _SheetOption(
          label: '3 Players',
          subtitle: 'Red • Green • Yellow',
          onTap: () => _launchGame(
            mode: GameMode.classic,
            players: [PlayerColor.red, PlayerColor.green, PlayerColor.yellow],
            bots: {},
          ),
        ),
        _SheetOption(
          label: '4 Players',
          subtitle: 'ሙሉ 4 ተጫዋቾች',
          onTap: () => _launchGame(
            mode: GameMode.classic,
            players: PlayerColor.values,
            bots: {},
          ),
        ),
      ],
    );
  }

  void _showComputerSheet() {
    _showOptionSheet(
      title: 'Computer Mode (vs AI)',
      accent: MicahColors.neonLime,
      options: [
        _SheetOption(
          label: '1 vs 1 Bot',
          subtitle: 'አንተ (Red) vs AI (Yellow)',
          onTap: () => _launchGame(
            mode: GameMode.computer,
            players: [PlayerColor.red, PlayerColor.yellow],
            bots: {PlayerColor.yellow},
          ),
        ),
        _SheetOption(
          label: '1 vs 3 Bots',
          subtitle: 'አንተ (Red) vs 3 AI Bots',
          onTap: () => _launchGame(
            mode: GameMode.computer,
            players: PlayerColor.values,
            bots: {PlayerColor.green, PlayerColor.yellow, PlayerColor.blue},
          ),
        ),
      ],
    );
  }

  void _showTeamSheet() {
    _showOptionSheet(
      title: 'Team Mode (2 vs 2)',
      accent: MicahColors.royalGold,
      options: [
        _SheetOption(
          label: 'Pass & Play (4 Humans)',
          subtitle: 'Team A (Red & Yellow) vs Team B (Green & Blue)',
          onTap: () => _launchGame(
            mode: GameMode.team,
            players: PlayerColor.values,
            bots: {},
          ),
        ),
        _SheetOption(
          label: 'You + Bot vs 2 Bots',
          subtitle: 'አንተ (Red) + Yellow Bot vs Green & Blue Bots',
          onTap: () => _launchGame(
            mode: GameMode.team,
            players: PlayerColor.values,
            bots: {PlayerColor.green, PlayerColor.yellow, PlayerColor.blue},
          ),
        ),
      ],
    );
  }

  void _showOptionSheet({
    required String title,
    required Color accent,
    required List<_SheetOption> options,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: MicahColors.midnightNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(color: MicahColors.steelGray, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(color: accent, fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 14),
            for (final opt in options)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    opt.onTap();
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: MicahColors.navySurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: accent.withAlpha(160), width: 1.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(opt.label,
                            style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 3),
                        Text(opt.subtitle,
                            style: const TextStyle(color: MicahColors.steelGray, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _claimDailyReward() {
    if (dailyClaimed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('የዛሬው Daily Reward ተወስዷል! ነገ ተመልሰህ ና')),
      );
      return;
    }
    setState(() {
      dailyClaimed = true;
      coins += 1000;
      diamonds += 25;
    });
    if (hapticsEnabled) HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: MicahColors.midnightNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: MicahColors.neonLime, width: 2),
        ),
        title: const Text('Daily Reward!', style: TextStyle(color: MicahColors.neonLime, fontWeight: FontWeight.w900)),
        content: const Text(
          '+1,000 Coins እና +25 Diamonds አግኝተሃል!',
          style: TextStyle(color: MicahColors.iceWhite),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('እሺ', style: TextStyle(color: MicahColors.electricCyan, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: MicahColors.midnightNavy,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: MicahColors.electricCyan, width: 1.8),
          ),
          title: const Text('Settings', style: TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900)),
          content: SwitchListTile(
            title: const Text('Vibration (Haptics)', style: TextStyle(color: MicahColors.iceWhite)),
            activeColor: MicahColors.neonLime,
            value: hapticsEnabled,
            onChanged: (v) {
              setState(() => hapticsEnabled = v);
              setModalState(() {});
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('ዝጋ', style: TextStyle(color: MicahColors.electricCyan)),
            ),
          ],
        ),
      ),
    );
  }

  void _showLeaderboardDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: MicahColors.midnightNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: MicahColors.royalGold, width: 1.8),
        ),
        title: const Text('Top Players', style: TextStyle(color: MicahColors.royalGold, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _leaderRow('1', 'Mickyas T', '$coins Coins', true),
            _leaderRow('2', 'Abel K', '10,800 Coins', false),
            _leaderRow('3', 'Sara M', '9,450 Coins', false),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ዝጋ', style: TextStyle(color: MicahColors.electricCyan)),
          ),
        ],
      ),
    );
  }

  Widget _leaderRow(String rank, String name, String score, bool highlight) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: highlight ? MicahColors.neonLime : MicahColors.navySurface,
            child: Text(rank, style: TextStyle(color: highlight ? MicahColors.midnightNavy : Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(name, style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w700))),
          Text(score, style: const TextStyle(color: MicahColors.royalGold, fontWeight: FontWeight.bold, fontSize: 12)),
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              children: [
                // 1. Top Profile + Coins & Diamonds Bar
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                      decoration: BoxDecoration(
                        color: MicahColors.midnightNavy.withAlpha(210),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: MicahColors.electricCyan, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 17,
                            backgroundColor: MicahColors.electricBlue,
                            child: Icon(Icons.person_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Mickyas T',
                                  style: TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800, fontSize: 12.5)),
                              const Text('Level 12',
                                  style: TextStyle(color: MicahColors.neonLime, fontSize: 10.5, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Container(
                                width: 64,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: MicahColors.navySurface,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: 0.72,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: MicahColors.neonLime,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    _currencyPill(Icons.monetization_on_rounded, _formatNum(coins), MicahColors.royalGold),
                    const SizedBox(width: 6),
                    _currencyPill(Icons.diamond_rounded, '$diamonds', MicahColors.electricCyan),
                  ],
                ),

                const SizedBox(height: 14),

                // 2. የሚካህ ሉዶ ሎጎ (ምስሉ ካልተጫነ ቆንጆ Fallback ያሳያል)
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    'assets/images/logo.png',
                    height: 165,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Container(
                      height: 145,
                      width: 240,
                      decoration: BoxDecoration(
                        color: MicahColors.navySurface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: MicahColors.electricCyan, width: 2),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.workspace_premium_rounded, color: MicahColors.royalGold, size: 40),
                          Text('LUDO GAME',
                              style: TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900, fontSize: 28)),
                          Text('MICAH EDITION',
                              style: TextStyle(color: MicahColors.neonLime, fontWeight: FontWeight.bold, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // 3. Classic Mode & Computer Mode Cards
                Row(
                  children: [
                    Expanded(
                      child: _modeCard(
                        title: 'Classic Mode',
                        subtitle: 'Play with 2–4 Players',
                        icon: Icons.groups_rounded,
                        glow: MicahColors.electricCyan,
                        btnBg: MicahColors.electricBlue,
                        btnTextColor: Colors.white,
                        onTap: _showClassicSheet,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _modeCard(
                        title: 'Computer Mode',
                        subtitle: 'Play vs Computer',
                        icon: Icons.smart_toy_rounded,
                        glow: MicahColors.neonLime,
                        btnBg: MicahColors.neonLime,
                        btnTextColor: MicahColors.midnightNavy,
                        onTap: _showComputerSheet,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 4. Team Mode (2 vs 2) Card
                InkWell(
                  onTap: _showTeamSheet,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          MicahColors.teamPurple.withAlpha(110),
                          MicahColors.electricBlue.withAlpha(90),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: MicahColors.royalGold, width: 2),
                      boxShadow: [
                        BoxShadow(color: MicahColors.royalGold.withAlpha(70), blurRadius: 16),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.shield_rounded, color: MicahColors.royalGold, size: 42),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Team Mode (2 vs 2)',
                                  style: TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900, fontSize: 16)),
                              SizedBox(height: 2),
                              Text('Red & Yellow  vs  Green & Blue',
                                  style: TextStyle(color: MicahColors.steelGray, fontSize: 12)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: MicahColors.royalGold,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: const Text('Play ▶',
                              style: TextStyle(color: MicahColors.midnightNavy, fontWeight: FontWeight.w900, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(),

                // 5. Bottom Tiles (Leaderboard, Daily Reward, Settings)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _bottomTile(
                      icon: Icons.emoji_events_rounded,
                      label: 'Leaderboard',
                      color: MicahColors.royalGold,
                      onTap: _showLeaderboardDialog,
                    ),
                    _bottomTile(
                      icon: Icons.card_giftcard_rounded,
                      label: 'Daily Reward',
                      color: MicahColors.electricCyan,
                      badge: !dailyClaimed,
                      onTap: _claimDailyReward,
                    ),
                    _bottomTile(
                      icon: Icons.settings_rounded,
                      label: 'Settings',
                      color: MicahColors.iceWhite,
                      onTap: _showSettingsDialog,
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // 6. Footer Slogan
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 7),
                  decoration: BoxDecoration(
                    color: MicahColors.midnightNavy.withAlpha(220),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: MicahColors.electricCyan, width: 1.5),
                  ),
                  child: const Text(
                    'Play  •  Roll  •  Win',
                    style: TextStyle(
                      color: MicahColors.iceWhite,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatNum(int n) {
    final s = n.toString();
    if (s.length <= 3) return s;
    return '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
  }

  Widget _currencyPill(IconData icon, String amount, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: MicahColors.midnightNavy.withAlpha(220),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(180), width: 1.3),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(amount, style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _modeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color glow,
    required Color btnBg,
    required Color btnTextColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: MicahColors.midnightNavy.withAlpha(230),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: glow, width: 2.2),
          boxShadow: [
            BoxShadow(color: glow.withAlpha(80), blurRadius: 18),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: glow, size: 46),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: MicahColors.steelGray, fontSize: 11),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: btnBg,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Center(
                child: Text(
                  'Play Now ▶',
                  style: TextStyle(color: btnTextColor, fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool badge = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 102,
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: MicahColors.midnightNavy.withAlpha(220),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: MicahColors.electricCyan.withAlpha(180), width: 1.5),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(height: 5),
                Text(label,
                    style: const TextStyle(color: MicahColors.iceWhite, fontSize: 11.5, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          if (badge)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(color: MicahColors.ludoRed, shape: BoxShape.circle),
                child: const Center(
                  child: Text('1', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SheetOption {
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  _SheetOption({required this.label, required this.subtitle, required this.onTap});
}
