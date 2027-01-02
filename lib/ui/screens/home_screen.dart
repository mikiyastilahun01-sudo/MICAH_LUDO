import 'package:flutter/material.dart';
import '../../audio/sound_manager.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../widgets/neon_ui.dart';
import '../widgets/online_dialogs.dart';
import '../widgets/pro_dialogs.dart';
import '../widgets/setup_dialogs.dart';
import '../widgets/shop_dialog.dart';
import 'onboarding_screen.dart';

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

  String _fmtNum(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  void _openSettings() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: MicahColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: MicahColors.electricCyan, width: 1.5),
          ),
          title: Row(
            children: [
              const Icon(Icons.tune_rounded, color: MicahColors.electricCyan),
              const SizedBox(width: 8),
              Text(
                S.t('settings'),
                style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: MicahColors.midnightNavy,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: MicahColors.subtleBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.translate_rounded, color: MicahColors.electricCyan, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        S.t('language'),
                        style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w700),
                      ),
                    ),
                    _langPill('EN', GameStore.lang == AppLang.en, () {
                      GameStore.setLanguage(AppLang.en);
                      setDlg(() {});
                      setState(() {});
                    }),
                    const SizedBox(width: 6),
                    _langPill('አማ', GameStore.lang == AppLang.am, () {
                      GameStore.setLanguage(AppLang.am);
                      setDlg(() {});
                      setState(() {});
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: MicahColors.neonLime,
                title: Text(
                  S.t('vibration'),
                  style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                subtitle: Text(
                  S.t('vibration_sub'),
                  style: const TextStyle(color: MicahColors.steelGray, fontSize: 11),
                ),
                value: GameStore.hapticsEnabled,
                onChanged: (v) {
                  GameStore.setHaptics(v);
                  setDlg(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: MicahColors.neonLime,
                title: Text(
                  S.t('sound_effects'),
                  style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                subtitle: Text(
                  S.t('sound_effects_sub'),
                  style: const TextStyle(color: MicahColors.steelGray, fontSize: 11),
                ),
                value: GameStore.sfxEnabled,
                onChanged: (v) {
                  GameStore.sfxEnabled = v;
                  GameStore.notify();
                  setDlg(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: MicahColors.neonLime,
                title: Text(
                  S.t('bg_music'),
                  style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                subtitle: Text(
                  S.t('bg_music_sub'),
                  style: const TextStyle(color: MicahColors.steelGray, fontSize: 11),
                ),
                value: GameStore.musicEnabled,
                onChanged: (v) {
                  GameStore.musicEnabled = v;
                  GameStore.notify();
                  SoundManager.instance.syncMusic();
                  setDlg(() {});
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                S.t('close'),
                style: const TextStyle(color: MicahColors.electricCyan, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _langPill(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? MicahColors.electricBlue : MicahColors.cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? MicahColors.electricCyan : MicahColors.subtleBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : MicahColors.steelGray,
            fontWeight: FontWeight.w800,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = MicahLayout.isCompact(context);
    final rankKey = GameStore.rankTierKey;
    final rankCol = rankColorFor(rankKey);
    final hasRewards = GameStore.hasClaimableRewards;

    return Scaffold(
      body: NeonArenaBackground(
        rayCenterY: 0.23,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(14, compact ? 8 : 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Unified Pro Esports HUD Header
                _buildTopHudBar(rankKey, rankCol),

                SizedBox(height: compact ? 12 : 16),

                // 2. Glowing Hero Logo & Branding
                _buildHeroBrand(compact),

                SizedBox(height: compact ? 12 : 18),

                // 3. 2x2 Vibrant Neon Game Mode Grid (Our Exact 4 Modes)
                Row(
                  children: [
                    Expanded(
                      child: _neonModeTile(
                        title: S.t('play_friends'),
                        subtitle: S.t('play_friends_sub'),
                        icon: Icons.public_rounded,
                        borderColor: MicahColors.royalGold,
                        gradientColors: const [
                          Color(0xFF9C5E00),
                          Color(0xFF4F2900),
                          Color(0xFF1F0E00),
                        ],
                        iconColor: MicahColors.electricCyan,
                        arrowBg: MicahColors.neonLime,
                        badgeText: 'LIVE',
                        onTap: () => showOnlineMultiplayerDialog(
                          context,
                          onStateChanged: () => setState(() {}),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _neonModeTile(
                        title: S.t('vs_computer'),
                        subtitle: S.t('vs_computer_sub'),
                        icon: Icons.smart_toy_rounded,
                        borderColor: MicahColors.electricCyan,
                        gradientColors: const [
                          Color(0xFF0E68D9),
                          Color(0xFF08317A),
                          Color(0xFF051842),
                        ],
                        iconColor: MicahColors.iceWhite,
                        arrowBg: MicahColors.electricCyan,
                        onTap: () => showChooseGameModeDialog(
                          context,
                          baseMode: GameMode.computer,
                          onStateChanged: () => setState(() {}),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _neonModeTile(
                        title: S.t('team_mode'),
                        subtitle: S.t('team_mode_sub'),
                        icon: Icons.groups_rounded,
                        borderColor: MicahColors.neonAmber,
                        gradientColors: const [
                          Color(0xFFB36B00),
                          Color(0xFF5A3100),
                          Color(0xFF241200),
                        ],
                        iconColor: MicahColors.royalGold,
                        arrowBg: MicahColors.royalGold,
                        onTap: () => showChooseGameModeDialog(
                          context,
                          baseMode: GameMode.team,
                          onStateChanged: () => setState(() {}),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _neonModeTile(
                        title: S.t('local_multi'),
                        subtitle: S.t('local_multi_sub'),
                        icon: Icons.people_alt_rounded,
                        borderColor: MicahColors.neonPurple,
                        gradientColors: const [
                          Color(0xFF7B1FA2),
                          Color(0xFF420D69),
                          Color(0xFF1D0636),
                        ],
                        iconColor: const Color(0xFFE9A8FF),
                        arrowBg: const Color(0xFFD580FF),
                        onTap: () => showChooseGameModeDialog(
                          context,
                          baseMode: GameMode.classic,
                          onStateChanged: () => setState(() {}),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 4. 3 Glossy Quick Action Pills (Profile | Themes | Rules)
                Row(
                  children: [
                    Expanded(
                      child: _quickPill(
                        icon: Icons.person_rounded,
                        label: S.t('edit_profile'),
                        iconColor: MicahColors.electricCyan,
                        onTap: () => showProProfileDialog(
                          context,
                          onUpdated: () => setState(() {}),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _quickPill(
                        icon: Icons.palette_rounded,
                        label: S.t('shop_btn'),
                        iconColor: MicahColors.neonLime,
                        onTap: () => showThemeShopDialog(
                          context,
                          onUpdated: () => setState(() {}),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _quickPill(
                        icon: Icons.menu_book_rounded,
                        label: S.t('rules'),
                        iconColor: const Color(0xFF38BDF8),
                        onTap: () => showLudoRulesDialog(context),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 5. Glowing Daily Missions & 7-Day Streak Banner
                NeonGlossCard(
                  borderColor: hasRewards ? MicahColors.neonLime : MicahColors.electricCyan,
                  glowAlpha: hasRewards ? 105 : 70,
                  radius: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  onTap: () => showDailyMissionsDialog(
                    context,
                    onUpdated: () => setState(() {}),
                  ),
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF1EA1FF), Color(0xFF0A4EC4)],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: MicahColors.royalGold, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: MicahColors.royalGold.withAlpha(80),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.card_giftcard_rounded,
                              color: MicahColors.royalGold,
                              size: 26,
                            ),
                          ),
                          if (hasRewards)
                            Positioned(
                              top: -3,
                              right: -3,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: MicahColors.neonLime,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: MicahColors.midnightNavy, width: 2),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              S.t('missions_title'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: MicahColors.iceWhite,
                                fontWeight: FontWeight.w900,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              S.t('daily_streak_title'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: MicahColors.neonLime,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      NeonPillButton(
                        label: hasRewards ? S.t('claim') : S.t('missions_btn'),
                        height: 36,
                        fontSize: 12.5,
                        horizontalPadding: const EdgeInsets.symmetric(horizontal: 14),
                        showChevrons: true,
                        onTap: () => showDailyMissionsDialog(
                          context,
                          onUpdated: () => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),
                Text(
                  S.t('dev_credit'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: MicahColors.steelGray.withAlpha(165),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHudBar(String rankKey, Color rankCol) {
    return NeonGlossCard(
      borderColor: MicahColors.electricCyan.withAlpha(200),
      glowAlpha: 75,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          // Tappable Avatar + Identity + XP Bar
          Expanded(
            child: InkWell(
              onTap: () => showProProfileDialog(
                context,
                onUpdated: () => setState(() {}),
              ),
              borderRadius: BorderRadius.circular(14),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [rankCol.withAlpha(90), MicahColors.midnightNavy],
                          ),
                          border: Border.all(color: MicahColors.electricCyan, width: 2.0),
                          boxShadow: [
                            BoxShadow(color: MicahColors.electricCyan.withAlpha(95), blurRadius: 10),
                          ],
                        ),
                        child: Icon(
                          proAvatarFor(GameStore.avatarIndex),
                          color: MicahColors.iceWhite,
                          size: 24,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: MicahColors.neonLime,
                            shape: BoxShape.circle,
                            border: Border.all(color: MicahColors.midnightNavy, width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '${GameStore.playerName} ${GameStore.flagEmoji}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: MicahColors.iceWhite,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.workspace_premium_rounded, color: rankCol, size: 12),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                '${S.t(rankKey)} • ${S.t('level')} ${GameStore.level}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: rankCol,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            if (GameStore.currentWinStreak >= 2) ...[
                              const SizedBox(width: 4),
                              Text(
                                '🔥${GameStore.currentWinStreak}',
                                style: const TextStyle(
                                  color: MicahColors.royalGold,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(5),
                                child: LinearProgressIndicator(
                                  value: GameStore.xpRatio,
                                  minHeight: 5,
                                  backgroundColor: MicahColors.midnightNavy,
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    MicahColors.electricCyan,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${GameStore.xp}/100',
                              style: const TextStyle(
                                color: MicahColors.steelGray,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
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
          ),

          Container(
            width: 1,
            height: 36,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: MicahColors.electricCyan.withAlpha(75),
          ),

          // Coins & Diamonds Stack
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.monetization_on_rounded, color: MicahColors.royalGold, size: 15),
                  const SizedBox(width: 4),
                  Text(
                    _fmtNum(GameStore.coins),
                    style: const TextStyle(
                      color: MicahColors.iceWhite,
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.diamond_rounded, color: MicahColors.electricCyan, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    _fmtNum(GameStore.diamonds),
                    style: const TextStyle(
                      color: MicahColors.iceWhite,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(width: 8),

          // Settings Gloss Button
          InkWell(
            onTap: _openSettings,
            borderRadius: BorderRadius.circular(13),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF17458F), Color(0xFF0A224F)],
                ),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: MicahColors.electricCyan.withAlpha(180), width: 1.3),
              ),
              child: const Icon(Icons.settings_rounded, color: MicahColors.iceWhite, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBrand(bool compact) {
    final logoSize = compact ? 78.0 : 94.0;
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: logoSize + 38,
              height: logoSize + 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    MicahColors.electricCyan.withAlpha(90),
                    MicahColors.electricBlue.withAlpha(35),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [MicahColors.electricCyan, MicahColors.electricBlue, MicahColors.royalGold],
                ),
                boxShadow: [
                  BoxShadow(color: MicahColors.electricCyan.withAlpha(110), blurRadius: 20),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: Image.asset(
                  'assets/images/logo.png',
                  width: logoSize,
                  height: logoSize,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: logoSize,
                    height: logoSize,
                    color: MicahColors.cardBg,
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      color: MicahColors.royalGold,
                      size: 52,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bolt_rounded, color: MicahColors.neonLime, size: compact ? 18 : 21),
            const SizedBox(width: 4),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [MicahColors.iceWhite, MicahColors.electricCyan],
              ).createShader(bounds),
              child: Text(
                'MICAH LUDO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 23 : 27,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.6,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.bolt_rounded, color: MicahColors.neonLime, size: compact ? 18 : 21),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              S.t('slogan').toUpperCase(),
              style: const TextStyle(
                color: MicahColors.neonLime,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.8,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: MicahColors.cardBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: MicahColors.neonLime.withAlpha(140)),
              ),
              child: Text(
                '🏆 ${GameStore.totalWins} ${S.t('wins')}',
                style: const TextStyle(
                  color: MicahColors.iceWhite,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
  Widget _neonModeTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color borderColor,
    required List<Color> gradientColors,
    required Color iconColor,
    required Color arrowBg,
    String? badgeText,
    required VoidCallback onTap,
  }) {
    return NeonGlossCard(
      borderColor: borderColor,
      gradientColors: gradientColors,
      radius: 20,
      glowAlpha: 95,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withAlpha(65),
                      border: Border.all(color: borderColor.withAlpha(170), width: 1.4),
                      boxShadow: [
                        BoxShadow(color: borderColor.withAlpha(90), blurRadius: 12),
                      ],
                    ),
                    child: Icon(icon, color: iconColor, size: 25),
                  ),
                  if (badgeText != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [MicahColors.royalGold, MicahColors.neonAmber],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          color: MicahColors.midnightNavy,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: MicahColors.iceWhite,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: MicahColors.iceWhite.withAlpha(185),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: arrowBg,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: arrowBg.withAlpha(130), blurRadius: 8),
                      ],
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      color: MicahColors.midnightNavy,
                      size: 18,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickPill({
    required IconData icon,
    required String label,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return NeonGlossCard(
      borderColor: MicahColors.electricCyan.withAlpha(185),
      glowAlpha: 55,
      radius: 16,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: MicahColors.iceWhite,
              fontWeight: FontWeight.w800,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
