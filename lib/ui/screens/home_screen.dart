import 'package:flutter/material.dart';
import '../../audio/sound_manager.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../widgets/online_dialogs.dart';
import '../widgets/pro_dialogs.dart';
import '../widgets/setup_dialogs.dart';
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
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: MicahColors.cyanHairline),
          ),
          title: Row(
            children: [
              const Icon(Icons.tune_rounded, color: MicahColors.electricCyan),
              const SizedBox(width: 8),
              Text(
                S.t('settings'),
                style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Language Selector
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: MicahColors.midnightNavy,
                  borderRadius: BorderRadius.circular(14),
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
              child: Text(S.t('close'), style: const TextStyle(color: MicahColors.electricCyan)),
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

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: MicahColors.bgGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, compact ? 10 : 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Pro Profile Header + Economy Bar
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => showProProfileDialog(
                          context,
                          onUpdated: () => setState(() {}),
                        ),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: MicahColors.surfaceCard(
                            borderColor: rankCol.withAlpha(140),
                            radius: 16,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: rankCol.withAlpha(35),
                                  border: Border.all(color: rankCol, width: 1.6),
                                ),
                                child: Icon(
                                  proAvatarFor(GameStore.avatarIndex),
                                  color: MicahColors.iceWhite,
                                  size: 21,
                                ),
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
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Text(
                                          '${S.t(rankKey)} • ${S.t('level')} ${GameStore.level}',
                                          style: TextStyle(
                                            color: rankCol,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        if (GameStore.currentWinStreak >= 2) ...[
                                          const SizedBox(width: 6),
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
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _openSettings,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: MicahColors.surfaceCard(
                          borderColor: MicahColors.subtleBorder,
                          radius: 14,
                        ),
                        child: const Icon(Icons.settings_rounded, color: MicahColors.electricCyan, size: 22),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // Currency Pills Row
                Row(
                  children: [
                    Expanded(
                      child: _currencyPill(
                        icon: Icons.monetization_on_rounded,
                        color: MicahColors.royalGold,
                        value: _fmtNum(GameStore.coins),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _currencyPill(
                        icon: Icons.diamond_rounded,
                        color: MicahColors.electricCyan,
                        value: _fmtNum(GameStore.diamonds),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _currencyPill(
                        icon: Icons.emoji_events_rounded,
                        color: MicahColors.neonLime,
                        value: '${GameStore.totalWins} ${S.t('wins')}',
                      ),
                    ),
                  ],
                ),

                SizedBox(height: compact ? 14 : 20),

                // 2. Hero Logo & Title
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: MicahColors.cardBg,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: MicahColors.cyanHairline, width: 1.4),
                          boxShadow: [
                            BoxShadow(
                              color: MicahColors.electricCyan.withAlpha(45),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: compact ? 74 : 88,
                            height: compact ? 74 : 88,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.workspace_premium_rounded,
                              color: MicahColors.royalGold,
                              size: compact ? 52 : 64,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'MICAH LUDO',
                        style: TextStyle(
                          color: MicahColors.iceWhite,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.5,
                        ),
                      ),
                      Text(
                        S.t('slogan'),
                        style: const TextStyle(
                          color: MicahColors.neonLime,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: compact ? 14 : 20),

                // 3. Game Modes List
                Text(
                  S.t('play_modes'),
                  style: const TextStyle(
                    color: MicahColors.steelGray,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 8),

                _modeCard(
                  icon: Icons.smart_toy_rounded,
                  accent: MicahColors.neonLime,
                  title: S.t('vs_computer'),
                  subtitle: S.t('vs_computer_sub'),
                  onTap: () => showChooseGameModeDialog(
                    context,
                    baseMode: GameMode.computer,
                    onStateChanged: () => setState(() {}),
                  ),
                ),
                const SizedBox(height: 9),
                _modeCard(
                  icon: Icons.wifi_tethering_rounded,
                  accent: MicahColors.electricCyan,
                  title: S.t('play_friends'),
                  subtitle: S.t('play_friends_sub'),
                  onTap: () => showOnlineMultiplayerDialog(
                    context,
                    onStateChanged: () => setState(() {}),
                  ),
                ),
                const SizedBox(height: 9),
                _modeCard(
                  icon: Icons.groups_rounded,
                  accent: MicahColors.royalGold,
                  title: S.t('team_mode'),
                  subtitle: S.t('team_mode_sub'),
                  onTap: () => showChooseGameModeDialog(
                    context,
                    baseMode: GameMode.team,
                    onStateChanged: () => setState(() {}),
                  ),
                ),
                const SizedBox(height: 9),
                _modeCard(
                  icon: Icons.people_outline_rounded,
                  accent: MicahColors.electricBlue,
                  title: S.t('local_multi'),
                  subtitle: S.t('local_multi_sub'),
                  onTap: () => showChooseGameModeDialog(
                    context,
                    baseMode: GameMode.classic,
                    onStateChanged: () => setState(() {}),
                  ),
                ),

                const SizedBox(height: 16),

                // 4. Pro Bottom Actions (Missions & Streak | Themes Shop | Rules)
                Row(
                  children: [
                    Expanded(
                      child: _quickActionBtn(
                        icon: Icons.local_fire_department_rounded,
                        label: S.t('missions_btn'),
                        color: MicahColors.royalGold,
                        showDot: GameStore.hasClaimableRewards,
                        onTap: () => showDailyMissionsDialog(
                          context,
                          onUpdated: () => setState(() {}),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _quickActionBtn(
                        icon: Icons.palette_rounded,
                        label: S.t('shop_btn'),
                        color: MicahColors.neonLime,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(S.t('shop_coming_soon'))),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _quickActionBtn(
                        icon: Icons.menu_book_rounded,
                        label: S.t('rules'),
                        color: MicahColors.electricCyan,
                        onTap: () => showLudoRulesDialog(context),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                Text(
                  S.t('dev_credit'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: MicahColors.steelGray.withAlpha(155),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _currencyPill({
    required IconData icon,
    required Color color,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: MicahColors.surfaceCard(borderColor: MicahColors.subtleBorder, radius: 13),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: MicahColors.iceWhite,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeCard({
    required IconData icon,
    required Color accent,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: MicahColors.surfaceCard(
          borderColor: accent.withAlpha(115),
          radius: 18,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accent.withAlpha(32),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: accent.withAlpha(160)),
              ),
              child: Icon(icon, color: accent, size: 24),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: MicahColors.iceWhite,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: MicahColors.steelGray, fontSize: 11.5),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: accent, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _quickActionBtn({
    required IconData icon,
    required String label,
    required Color color,
    bool showDot = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        decoration: MicahColors.surfaceCard(
          borderColor: showDot ? MicahColors.neonLime : MicahColors.subtleBorder,
          radius: 14,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 21),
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
            if (showDot)
              Positioned(
                top: -2,
                right: 8,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: MicahColors.neonLime,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
