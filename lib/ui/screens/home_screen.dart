import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../theme/micah_theme.dart';
import '../widgets/setup_dialogs.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _refresh() {
    if (mounted) setState(() {});
  }

  void _openMode(GameMode mode) {
    if (GameStore.hapticsEnabled) HapticFeedback.selectionClick();
    showChooseGameModeDialog(context, baseMode: mode, onStateChanged: _refresh);
  }

  void _editProfileDialog() {
    final nameCtrl = TextEditingController(text: GameStore.playerName);
    String pickedFlag = GameStore.flagEmoji;
    const flags = ['🇪🇹', '🇰🇪', '🇺🇸', '🇬🇧', '🇦🇪', '🇩🇪'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: MicahColors.midnightNavy,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: MicahColors.electricCyan, width: 2),
          ),
          title: const Text('Edit Profile', style: TextStyle(color: MicahColors.neonLime, fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  labelText: 'Player Name',
                  labelStyle: const TextStyle(color: MicahColors.steelGray),
                  filled: true,
                  fillColor: MicahColors.navySurface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final f in flags)
                    GestureDetector(
                      onTap: () => setModal(() => pickedFlag = f),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: pickedFlag == f ? MicahColors.electricBlue : MicahColors.navySurface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: pickedFlag == f ? MicahColors.neonLime : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Text(f, style: const TextStyle(fontSize: 20)),
                      ),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('ተው', style: TextStyle(color: MicahColors.steelGray)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: MicahColors.neonLime, foregroundColor: MicahColors.midnightNavy),
              onPressed: () {
                setState(() {
                  if (nameCtrl.text.trim().isNotEmpty) GameStore.playerName = nameCtrl.text.trim();
                  GameStore.flagEmoji = pickedFlag;
                });
                Navigator.pop(ctx);
              },
              child: const Text('አስቀምጥ', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }

  void _showPlayWithFriendsDialog() {
    final roomCode = (100000 + Random().nextInt(900000)).toString();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MicahColors.midnightNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: MicahColors.royalGold, width: 2),
        ),
        title: const Text('Play With Friends', style: TextStyle(color: MicahColors.royalGold, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('የግል ክፍል ኮድ (Room Code):', style: TextStyle(color: MicahColors.steelGray, fontSize: 13)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: MicahColors.navySurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MicahColors.electricCyan),
              ),
              child: Text(
                roomCode,
                style: const TextStyle(color: MicahColors.neonLime, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 4),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'አሁን በአንድ ስልክ (Pass & Play) ከጓደኞችህ ጋር መጫወት ትችላለህ፤ Online Firebase በቀጣይ ስሪት ይጨመራል።',
              textAlign: TextAlign.center,
              style: TextStyle(color: MicahColors.iceWhite, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: roomCode));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Room Code $roomCode ኮፒ ሆኗል!')));
            },
            child: const Text('Copy Code', style: TextStyle(color: MicahColors.electricCyan)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: MicahColors.neonLime, foregroundColor: MicahColors.midnightNavy),
            onPressed: () {
              Navigator.pop(ctx);
              _openMode(GameMode.classic);
            },
            child: const Text('Pass & Play ▶', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _claimBonus(int amount, {bool daily = false}) {
    if (daily && GameStore.dailyClaimed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('የዛሬው Daily Reward ተወስዷል!')));
      return;
    }
    setState(() {
      if (daily) GameStore.dailyClaimed = true;
      GameStore.coins += amount;
    });
    if (GameStore.hapticsEnabled) HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('+$amount Coins አግኝተሃል!')));
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: MicahColors.midnightNavy,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: MicahColors.electricCyan, width: 2),
          ),
          title: const Text('Settings', style: TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900)),
          content: SwitchListTile(
            title: const Text('Vibration (Haptics)', style: TextStyle(color: MicahColors.iceWhite)),
            activeColor: MicahColors.neonLime,
            value: GameStore.hapticsEnabled,
            onChanged: (v) {
              setState(() => GameStore.hapticsEnabled = v);
              setModal(() {});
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: MicahColors.bgGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              children: [
                // 1. Top Profile Bar (Avatar + LV + Flag + Coins + Settings)
                Row(
                  children: [
                    GestureDetector(
                      onTap: _editProfileDialog,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(5, 5, 10, 5),
                        decoration: BoxDecoration(
                          color: MicahColors.navySurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: MicahColors.electricCyan, width: 1.8),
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
                                Row(
                                  children: [
                                    Text(GameStore.playerName,
                                        style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900, fontSize: 12)),
                                    const SizedBox(width: 4),
                                    Text(GameStore.flagEmoji, style: const TextStyle(fontSize: 13)),
                                  ],
                                ),
                                Text(
                                  'LV. ${GameStore.level}  •  Wins: ${GameStore.totalWins}',
                                  style: const TextStyle(color: MicahColors.neonLime, fontWeight: FontWeight.w800, fontSize: 10.5),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: MicahColors.midnightNavy,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: MicahColors.royalGold, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.monetization_on_rounded, color: MicahColors.royalGold, size: 17),
                          const SizedBox(width: 4),
                          Text(
                            '${GameStore.coins}',
                            style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _showSettingsDialog,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: MicahColors.navySurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: MicahColors.electricCyan, width: 1.6),
                        ),
                        child: const Icon(Icons.settings_rounded, color: MicahColors.royalGold, size: 22),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // 2. የሚካህ ሉዶ ሎጎ
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.asset(
                    'assets/images/logo.png',
                    height: 145,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Container(
                      height: 130,
                      width: 230,
                      decoration: BoxDecoration(
                        color: MicahColors.navySurface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: MicahColors.electricCyan, width: 2),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.workspace_premium_rounded, color: MicahColors.royalGold, size: 36),
                          Text('LUDO GAME', style: TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900, fontSize: 26)),
                          Text('MICAH EDITION', style: TextStyle(color: MicahColors.neonLime, fontWeight: FontWeight.bold, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // 3. የ4ቱ ዋና ዋና ሞዶች ቁልፎች (በሚካህ ብራንድ ቀለም)
                _wideModeButton(
                  icon: Icons.smart_toy_rounded,
                  title: 'VS COMPUTER',
                  subtitle: 'Play vs Smart AI',
                  accent: MicahColors.electricCyan,
                  bgColors: const [MicahColors.electricBlue, Color(0xFF0A4399)],
                  onTap: () => _openMode(GameMode.computer),
                ),
                const SizedBox(height: 10),
                _wideModeButton(
                  icon: Icons.groups_rounded,
                  title: 'LOCAL MULTIPLAYER',
                  subtitle: '2P • 3P • 4P Pass & Play',
                  accent: MicahColors.royalGold,
                  bgColors: const [Color(0xFF153E75), MicahColors.navySurface],
                  onTap: () => _openMode(GameMode.classic),
                ),
                const SizedBox(height: 10),
                _wideModeButton(
                  icon: Icons.shield_rounded,
                  title: 'TEAM MODE (2v2)',
                  subtitle: 'Red & Yellow vs Green & Blue',
                  accent: MicahColors.neonLime,
                  bgColors: const [Color(0xFF1A5E1A), Color(0xFF0D3314)],
                  onTap: () => _openMode(GameMode.team),
                ),
                const SizedBox(height: 10),
                _wideModeButton(
                  icon: Icons.phone_android_rounded,
                  title: 'PLAY WITH FRIENDS',
                  subtitle: 'Room Code & Quick Match',
                  accent: MicahColors.electricCyan,
                  bgColors: const [Color(0xFF3A1C71), Color(0xFF1E1145)],
                  onTap: _showPlayWithFriendsDialog,
                ),

                const Spacer(),

                // 4. Bottom Action Strip (Daily Reward | Free Coins | Rules)
                Row(
                  children: [
                    Expanded(
                      child: _miniBtn(
                        icon: Icons.card_giftcard_rounded,
                        label: GameStore.dailyClaimed ? 'Claimed' : 'Daily +1000',
                        color: MicahColors.neonLime,
                        onTap: () => _claimBonus(1000, daily: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _miniBtn(
                        icon: Icons.monetization_on_rounded,
                        label: 'Free +250',
                        color: MicahColors.royalGold,
                        onTap: () => _claimBonus(250),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _miniBtn(
                        icon: Icons.help_outline_rounded,
                        label: 'Rules',
                        color: MicahColors.electricCyan,
                        onTap: () => showLudoRulesDialog(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Play  •  Roll  •  Win   |   Micah Ludo v1.0.0',
                  style: TextStyle(color: MicahColors.steelGray, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _wideModeButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required List<Color> bgColors,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: bgColors),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent, width: 2.2),
          boxShadow: [BoxShadow(color: accent.withAlpha(65), blurRadius: 14)],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: MicahColors.midnightNavy.withAlpha(200),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent, width: 1.5),
              ),
              child: Icon(icon, color: accent, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900, fontSize: 16)),
                  Text(subtitle,
                      style: const TextStyle(color: MicahColors.steelGray, fontSize: 11.5, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Icon(Icons.play_arrow_rounded, color: accent, size: 28),
          ],
        ),
      ),
    );
  }

  Widget _miniBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: MicahColors.navySurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withAlpha(170), width: 1.4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800, fontSize: 11.5)),
          ],
        ),
      ),
    );
  }
}
