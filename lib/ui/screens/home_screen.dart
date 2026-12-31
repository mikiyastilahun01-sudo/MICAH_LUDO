import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../audio/sound_manager.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../widgets/setup_dialogs.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    SoundManager.instance.syncMusic();
  }

  void _refresh() => GameStore.notify();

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
          backgroundColor: MicahColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: MicahColors.cyanHairline),
          ),
          title: Text(
            S.t('edit_profile'),
            style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  labelText: S.t('player_name'),
                  labelStyle: const TextStyle(color: MicahColors.steelGray),
                  filled: true,
                  fillColor: MicahColors.midnightNavy,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in flags)
                    GestureDetector(
                      onTap: () => setModal(() => pickedFlag = f),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: pickedFlag == f ? MicahColors.electricBlue.withAlpha(70) : MicahColors.midnightNavy,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: pickedFlag == f ? MicahColors.neonLime : MicahColors.subtleBorder,
                            width: 1.4,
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
              child: Text(S.t('cancel'), style: const TextStyle(color: MicahColors.steelGray)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: MicahColors.neonLime,
                foregroundColor: MicahColors.midnightNavy,
              ),
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty) {
                  GameStore.playerName = nameCtrl.text.trim();
                }
                GameStore.flagEmoji = pickedFlag;
                GameStore.notify();
                Navigator.pop(ctx);
              },
              child: Text(S.t('save'), style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: MicahColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: MicahColors.cyanHairline),
          ),
          title: Text(
            S.t('settings'),
            style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.t('language'),
                  style: const TextStyle(color: MicahColors.steelGray, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _langChip('English', GameStore.lang == AppLang.en, () {
                        GameStore.setLanguage(AppLang.en);
                        setModal(() {});
                      }),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _langChip('አማርኛ', GameStore.lang == AppLang.am, () {
                        GameStore.setLanguage(AppLang.am);
                        setModal(() {});
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    S.t('vibration'),
                    style: const TextStyle(color: MicahColors.iceWhite, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    S.t('vibration_sub'),
                    style: const TextStyle(color: MicahColors.steelGray, fontSize: 11.5),
                  ),
                  activeColor: MicahColors.neonLime,
                  value: GameStore.hapticsEnabled,
                  onChanged: (v) {
                    GameStore.setHaptics(v);
                    setModal(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    S.t('sound_effects'),
                    style: const TextStyle(color: MicahColors.iceWhite, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    S.t('sound_effects_sub'),
                    style: const TextStyle(color: MicahColors.steelGray, fontSize: 11.5),
                  ),
                  activeColor: MicahColors.neonLime,
                  value: GameStore.sfxEnabled,
                  onChanged: (v) {
                    GameStore.sfxEnabled = v;
                    GameStore.notify();
                    setModal(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    S.t('bg_music'),
                    style: const TextStyle(color: MicahColors.iceWhite, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    S.t('bg_music_sub'),
                    style: const TextStyle(color: MicahColors.steelGray, fontSize: 11.5),
                  ),
                  activeColor: MicahColors.neonLime,
                  value: GameStore.musicEnabled,
                  onChanged: (v) {
                    GameStore.musicEnabled = v;
                    SoundManager.instance.syncMusic();
                    GameStore.notify();
                    setModal(() {});
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                S.t('close'),
                style: const TextStyle(color: MicahColors.electricCyan, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _langChip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? MicahColors.electricBlue.withAlpha(75) : MicahColors.midnightNavy,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? MicahColors.electricCyan : MicahColors.subtleBorder,
            width: 1.3,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: active ? MicahColors.iceWhite : MicahColors.steelGray,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  void _showPlayWithFriendsDialog() {
    final roomCode = (100000 + Random().nextInt(900000)).toString();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MicahColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: MicahColors.cyanHairline),
        ),
        title: Text(
          S.t('room_title'),
          style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(S.t('room_code_label'), style: const TextStyle(color: MicahColors.steelGray, fontSize: 12.5)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: MicahColors.midnightNavy,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MicahColors.cyanHairline),
              ),
              child: Text(
                roomCode,
                style: const TextStyle(
                  color: MicahColors.neonLime,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              S.t('room_hint'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: MicahColors.steelGray, fontSize: 12, height: 1.35),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: roomCode));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.t('code_copied'))));
            },
            child: Text(S.t('copy_code'), style: const TextStyle(color: MicahColors.electricCyan)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: MicahColors.neonLime,
              foregroundColor: MicahColors.midnightNavy,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _openMode(GameMode.classic);
            },
            child: Text(S.t('pass_play'), style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  void _claimBonus(int amount, {bool daily = false}) {
    if (daily && GameStore.dailyClaimed) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.t('daily_done'))));
      return;
    }
    if (daily) GameStore.dailyClaimed = true;
    GameStore.coins += amount;
    GameStore.notify();
    if (GameStore.hapticsEnabled) HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('+$amount ${S.t('coins_added')}')));
  }

  @override
  Widget build(BuildContext context) {
    final compact = MicahLayout.isCompact(context);
    final pad = MicahLayout.hPad(context);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: MicahColors.bgGradient),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: pad, vertical: compact ? 8 : 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. ግልጽ Player Profile Card + Settings
                          _buildProfileHeader(),

                          SizedBox(height: compact ? 12 : 18),

                          // 2. Hero Logo (Responsive Height)
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                'assets/images/logo.png',
                                height: compact ? 112 : 138,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => _logoFallback(),
                              ),
                            ),
                          ),

                          SizedBox(height: compact ? 14 : 20),

                          // 3. Section Header + Language Switch
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                S.t('play_modes'),
                                style: const TextStyle(
                                  color: MicahColors.steelGray,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              InkWell(
                                onTap: () => GameStore.setLanguage(
                                  GameStore.lang == AppLang.en ? AppLang.am : AppLang.en,
                                ),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: MicahColors.cardElevated,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: MicahColors.subtleBorder),
                                  ),
                                  child: Text(
                                    GameStore.lang == AppLang.en ? 'EN  •  አማ' : 'አማ  •  EN',
                                    style: const TextStyle(
                                      color: MicahColors.electricCyan,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // 4. የተመጣጠኑ የጨዋታ ቁልፎች
                          _modeButton(
                            icon: Icons.smart_toy_rounded,
                            title: S.t('vs_computer'),
                            subtitle: S.t('vs_computer_sub'),
                            accent: MicahColors.electricCyan,
                            isPrimary: true,
                            onTap: () => _openMode(GameMode.computer),
                          ),
                          const SizedBox(height: 10),
                          _modeButton(
                            icon: Icons.groups_rounded,
                            title: S.t('local_multi'),
                            subtitle: S.t('local_multi_sub'),
                            accent: MicahColors.electricBlue,
                            onTap: () => _openMode(GameMode.classic),
                          ),
                          const SizedBox(height: 10),
                          _modeButton(
                            icon: Icons.shield_rounded,
                            title: S.t('team_mode'),
                            subtitle: S.t('team_mode_sub'),
                            accent: MicahColors.neonLime,
                            onTap: () => _openMode(GameMode.team),
                          ),
                          const SizedBox(height: 10),
                          _modeButton(
                            icon: Icons.wifi_tethering_rounded,
                            title: S.t('play_friends'),
                            subtitle: S.t('play_friends_sub'),
                            accent: MicahColors.royalGold,
                            onTap: _showPlayWithFriendsDialog,
                          ),

                          const Spacer(),
                          SizedBox(height: compact ? 12 : 16),

                          // 5. Bottom Utility Row
                          Row(
                            children: [
                              Expanded(
                                child: _utilityBtn(
                                  icon: Icons.card_giftcard_rounded,
                                  label: GameStore.dailyClaimed ? S.t('claimed') : S.t('daily_reward'),
                                  accent: MicahColors.neonLime,
                                  showDot: !GameStore.dailyClaimed,
                                  onTap: () => _claimBonus(1000, daily: true),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _utilityBtn(
                                  icon: Icons.monetization_on_rounded,
                                  label: S.t('free_coins'),
                                  accent: MicahColors.royalGold,
                                  onTap: () => _claimBonus(250),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _utilityBtn(
                                  icon: Icons.menu_book_rounded,
                                  label: S.t('rules'),
                                  accent: MicahColors.electricCyan,
                                  onTap: () => showLudoRulesDialog(context),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // 6. Clean Footer
                          Text(
                            '${S.t('slogan')}  •  MICAH LUDO',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: MicahColors.steelGray,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: MicahColors.surfaceCard(borderColor: MicahColors.subtleBorder, radius: 18),
      child: Row(
        children: [
          GestureDetector(
            onTap: _editProfileDialog,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [MicahColors.electricCyan, MicahColors.electricBlue],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.person_rounded, color: Colors.white, size: 26),
                ),
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: MicahColors.neonLime,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${GameStore.level}',
                      style: const TextStyle(
                        color: MicahColors.midnightNavy,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _editProfileDialog,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          GameStore.playerName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MicahColors.iceWhite,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(GameStore.flagEmoji, style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${S.t('level')} ${GameStore.level} • ${S.t('wins')}: ${GameStore.totalWins}',
                    style: const TextStyle(color: MicahColors.steelGray, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: GameStore.xpRatio,
                      minHeight: 4,
                      backgroundColor: MicahColors.midnightNavy,
                      valueColor: const AlwaysStoppedAnimation<Color>(MicahColors.neonLime),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _statPill(Icons.monetization_on_rounded, _formatCoins(GameStore.coins), MicahColors.royalGold),
              const SizedBox(height: 5),
              _statPill(Icons.diamond_rounded, '${GameStore.diamonds}', MicahColors.electricCyan),
            ],
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _showSettingsDialog,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: MicahColors.cardElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MicahColors.subtleBorder),
              ),
              child: const Icon(Icons.settings_rounded, color: MicahColors.iceWhite, size: 20),
            ),
          ),
        ],
      ),
    );
      }

  Widget _statPill(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: MicahColors.midnightNavy,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(color: MicahColors.iceWhite, fontSize: 11.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _modeButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          gradient: isPrimary
              ? LinearGradient(
                  colors: [MicahColors.electricBlue.withAlpha(85), MicahColors.cardBg],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: isPrimary ? null : MicahColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isPrimary ? MicahColors.electricCyan.withAlpha(140) : MicahColors.subtleBorder,
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accent.withAlpha(32),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MicahColors.iceWhite,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: MicahColors.steelGray, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: accent, size: 26),
          ],
        ),
      ),
    );
  }

  Widget _utilityBtn({
    required IconData icon,
    required String label,
    required Color accent,
    required VoidCallback onTap,
    bool showDot = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 46,
            decoration: MicahColors.surfaceCard(radius: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: accent, size: 17),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: MicahColors.iceWhite, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          if (showDot)
            Positioned(
              right: 8,
              top: 7,
              child: Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(color: MicahColors.neonLime, shape: BoxShape.circle),
              ),
            ),
        ],
      ),
    );
  }

  Widget _logoFallback() {
    return Container(
      height: 115,
      width: 220,
      decoration: MicahColors.surfaceCard(borderColor: MicahColors.cyanHairline, radius: 20, softGlow: true),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.workspace_premium_rounded, color: MicahColors.royalGold, size: 32),
          SizedBox(height: 4),
          Text('MICAH LUDO', style: TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900, fontSize: 22)),
        ],
      ),
    );
  }

  String _formatCoins(int n) {
    if (n >= 1000) {
      return '${(n / 1000).toStringAsFixed(n % 1000 == 0 ? 0 : 1)}K';
    }
    return '$n';
  }
}
  
