import 'package:flutter/material.dart';
import '../../data/game_store.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../screens/onboarding_screen.dart';
import 'neon_ui.dart';

Color rankColorFor(String tierKey) => switch (tierKey) {
      'rank_silver' => const Color(0xFFC8D4E3),
      'rank_gold' => MicahColors.royalGold,
      'rank_platinum' => MicahColors.electricCyan,
      'rank_diamond' => const Color(0xFFA855F7),
      'rank_grandmaster' => MicahColors.neonLime,
      _ => const Color(0xFFE09F3E),
    };

void showProProfileDialog(
  BuildContext context, {
  required VoidCallback onUpdated,
}) {
  showDialog(
    context: context,
    builder: (_) => _ProProfileDialog(onUpdated: onUpdated),
  );
}

void showDailyMissionsDialog(
  BuildContext context, {
  required VoidCallback onUpdated,
}) {
  showDialog(
    context: context,
    builder: (_) => _DailyMissionsDialog(onUpdated: onUpdated),
  );
}

class _ProProfileDialog extends StatefulWidget {
  final VoidCallback onUpdated;
  const _ProProfileDialog({required this.onUpdated});

  @override
  State<_ProProfileDialog> createState() => _ProProfileDialogState();
}

class _ProProfileDialogState extends State<_ProProfileDialog> {
  late final TextEditingController _nameCtrl;
  late int _avatar;
  late String _flag;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: GameStore.playerName);
    _avatar = GameStore.avatarIndex;
    _flag = GameStore.flagEmoji;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() => _error = S.t('name_required'));
      return;
    }
    GameStore.completeOnboarding(name: name, avatar: _avatar, flag: _flag);
    widget.onUpdated();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final rankKey = GameStore.rankTierKey;
    final rankCol = rankColorFor(rankKey);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      child: SingleChildScrollView(
        child: NeonGlossCard(
          borderColor: MicahColors.electricCyan,
          borderWidth: 2.0,
          glowAlpha: 115,
          radius: 26,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Header: Avatar Emblem + Rank Ribbon + Name & XP Bar + Close
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 68,
                    height: 68,
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [rankCol.withAlpha(90), MicahColors.midnightNavy],
                            ),
                            border: Border.all(color: rankCol, width: 2.4),
                            boxShadow: [
                              BoxShadow(color: rankCol.withAlpha(110), blurRadius: 12),
                            ],
                          ),
                          child: Icon(proAvatarFor(_avatar), color: MicahColors.iceWhite, size: 28),
                        ),
                        Positioned(
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [rankCol, Color.lerp(rankCol, Colors.black, 0.25)!],
                              ),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white.withAlpha(140), width: 0.9),
                            ),
                            child: Text(
                              S.t(rankKey),
                              style: const TextStyle(
                                color: MicahColors.midnightNavy,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${GameStore.playerName} $_flag',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MicahColors.iceWhite,
                            fontWeight: FontWeight.w900,
                            fontSize: 17.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900),
                            children: [
                              TextSpan(
                                text: '${S.t(rankKey)} • ${S.t('level')} ${GameStore.level} ',
                                style: TextStyle(color: rankCol),
                              ),
                              TextSpan(
                                text: '(${GameStore.xp}/100 XP)',
                                style: const TextStyle(color: MicahColors.electricCyan),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 7),
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: MicahColors.midnightNavy,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: MicahColors.subtleBorder),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: GameStore.xpRatio,
                              minHeight: 6,
                              backgroundColor: Colors.transparent,
                              valueColor: AlwaysStoppedAnimation<Color>(rankCol),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF17458F), Color(0xFF0A224F)],
                        ),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: MicahColors.electricCyan, width: 1.3),
                      ),
                      child: const Icon(Icons.close_rounded, color: MicahColors.iceWhite, size: 19),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // 2. Career Stats Section
              NeonSectionTab(
                icon: Icons.bar_chart_rounded,
                title: S.t('career_stats'),
                iconColor: MicahColors.electricCyan,
              ),
              const SizedBox(height: 6),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.05,
                children: [
                  _glossStatTile(
                    icon: Icons.handshake_rounded,
                    iconColor: MicahColors.electricCyan,
                    value: '${GameStore.totalMatches}',
                    valueColor: MicahColors.iceWhite,
                    label: S.t('stat_matches'),
                  ),
                  _glossStatTile(
                    icon: Icons.emoji_events_rounded,
                    iconColor: MicahColors.royalGold,
                    value: '${GameStore.totalWins}',
                    valueColor: MicahColors.neonLime,
                    label: S.t('stat_wins'),
                  ),
                  _glossStatTile(
                    icon: Icons.trending_up_rounded,
                    iconColor: MicahColors.electricCyan,
                    value: '${GameStore.winRatePercent}%',
                    valueColor: MicahColors.electricCyan,
                    label: S.t('stat_win_rate'),
                  ),
                  _glossStatTile(
                    icon: Icons.local_fire_department_rounded,
                    iconColor: MicahColors.neonAmber,
                    value: '${GameStore.currentWinStreak}',
                    valueColor: MicahColors.royalGold,
                    label: S.t('stat_streak'),
                  ),
                  _glossStatTile(
                    icon: Icons.star_rounded,
                    iconColor: MicahColors.neonPurple,
                    value: '${GameStore.bestWinStreak}',
                    valueColor: MicahColors.iceWhite,
                    label: S.t('stat_best_streak'),
                  ),
                  _glossStatTile(
                    icon: Icons.gps_fixed_rounded,
                    iconColor: MicahColors.ludoRed,
                    value: '${GameStore.totalCaptures}',
                    valueColor: MicahColors.ludoRed,
                    label: S.t('stat_captures'),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // 3. Player Name Pill Input
              Row(
                children: [
                  const Icon(Icons.person_rounded, color: MicahColors.iceWhite, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    S.t('player_name'),
                    style: const TextStyle(
                      color: MicahColors.iceWhite,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameCtrl,
                maxLength: 16,
                style: const TextStyle(
                  color: MicahColors.iceWhite,
                  fontWeight: FontWeight.w900,
                  fontSize: 14.5,
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  counterText: '',
                  errorText: _error,
                  filled: true,
                  fillColor: MicahColors.midnightNavy,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  suffixIcon: const Icon(Icons.edit_rounded, color: MicahColors.electricCyan, size: 18),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: MicahColors.electricCyan.withAlpha(170), width: 1.3),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: MicahColors.neonLime, width: 1.8),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // 4. Avatar & Flag Picker Panel
              NeonSectionTab(
                icon: Icons.palette_rounded,
                title: S.t('choose_avatar'),
                iconColor: MicahColors.neonLime,
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: MicahColors.midnightNavy.withAlpha(190),
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(14),
                    bottomLeft: Radius.circular(14),
                    bottomRight: Radius.circular(14),
                  ),
                  border: Border.all(color: MicahColors.electricCyan.withAlpha(115)),
                ),
                child: Column(
                  children: [
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: proAvatarIcons.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        childAspectRatio: 1.55,
                      ),
                      itemBuilder: (_, i) {
                        final selected = _avatar == i;
                        return InkWell(
                          onTap: () => setState(() => _avatar = i),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: selected
                                  ? const LinearGradient(
                                      colors: [Color(0xFF1A5CC7), Color(0xFF0A2A66)],
                                    )
                                  : null,
                              color: selected ? null : MicahColors.cardBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected ? MicahColors.neonLime : MicahColors.subtleBorder,
                                width: selected ? 1.8 : 1.0,
                              ),
                              boxShadow: selected
                                  ? [BoxShadow(color: MicahColors.neonLime.withAlpha(90), blurRadius: 8)]
                                  : [],
                            ),
                            child: Icon(
                              proAvatarIcons[i],
                              color: selected ? MicahColors.neonLime : MicahColors.iceWhite,
                              size: 19,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 7),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: proFlagOptions.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        childAspectRatio: 1.75,
                      ),
                      itemBuilder: (_, i) {
                        final f = proFlagOptions[i];
                        final selected = _flag == f;
                        return InkWell(
                          onTap: () => setState(() => _flag = f),
                          borderRadius: BorderRadius.circular(9),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? MicahColors.electricBlue.withAlpha(80)
                                  : MicahColors.cardBg,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: selected ? MicahColors.neonLime : MicahColors.subtleBorder,
                                width: selected ? 1.8 : 1.0,
                              ),
                            ),
                            child: Text(f, style: const TextStyle(fontSize: 16)),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 5. Glossy Neon Lime Save Button
              NeonPillButton(
                label: S.t('save'),
                icon: Icons.save_rounded,
                showChevrons: true,
                height: 48,
                fontSize: 15.5,
                onTap: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _glossStatTile({
    required IconData icon,
    required Color iconColor,
    required String value,
    required Color valueColor,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF123B80), Color(0xFF071A40)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MicahColors.electricCyan.withAlpha(145), width: 1.2),
        boxShadow: [
          BoxShadow(color: MicahColors.electricBlue.withAlpha(55), blurRadius: 8),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(color: valueColor, fontWeight: FontWeight.w900, fontSize: 15.5),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: MicahColors.iceWhite,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyMissionsDialog extends StatefulWidget {
  final VoidCallback onUpdated;
  const _DailyMissionsDialog({required this.onUpdated});

  @override
  State<_DailyMissionsDialog> createState() => _DailyMissionsDialogState();
}

class _DailyMissionsDialogState extends State<_DailyMissionsDialog> {
  void _claimStreak() {
    final reward = GameStore.claimDailyStreak();
    if (reward > 0) {
      widget.onUpdated();
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('+$reward ${S.t('coins_added')}')),
      );
    }
  }

  void _claimMission(String id) {
    final reward = GameStore.claimMission(id);
    if (reward > 0) {
      widget.onUpdated();
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('+$reward ${S.t('coins_added')}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final claimedToday = GameStore.dailyClaimed;
    final currentStreak = GameStore.effectiveDailyStreak;
    final targetDay = GameStore.nextStreakDay;
    final missions = GameStore.dailyMissions;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      child: SingleChildScrollView(
        child: NeonGlossCard(
          borderColor: MicahColors.electricCyan,
          borderWidth: 2.0,
          glowAlpha: 115,
          radius: 26,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title Row
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: MicahColors.royalGold.withAlpha(40),
                      border: Border.all(color: MicahColors.royalGold, width: 1.4),
                    ),
                    child: const Icon(
                      Icons.local_fire_department_rounded,
                      color: MicahColors.royalGold,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      S.t('daily_streak_title'),
                      style: const TextStyle(
                        color: MicahColors.iceWhite,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: MicahColors.midnightNavy,
                        border: Border.all(color: MicahColors.electricCyan, width: 1.3),
                      ),
                      child: const Icon(Icons.close_rounded, color: MicahColors.iceWhite, size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                S.t('daily_streak_sub'),
                style: const TextStyle(color: MicahColors.steelGray, fontSize: 11.5),
              ),

              const SizedBox(height: 12),

              // 7-Day Streak Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 7,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.98,
                ),
                itemBuilder: (_, idx) {
                  final dayNum = idx + 1;
                  final reward = GameStore.dailyStreakRewards[idx];
                  final isDone = dayNum <= currentStreak;
                  final isToday = !claimedToday && dayNum == targetDay;
                  final isDay7 = dayNum == 7;

                  return Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isToday
                            ? [const Color(0xFF286E00), const Color(0xFF103300)]
                            : (isDay7
                                ? [const Color(0xFF6B4700), const Color(0xFF2B1A00)]
                                : [const Color(0xFF123675), const Color(0xFF071738)]),
                      ),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: isToday
                            ? MicahColors.neonLime
                            : (isDay7
                                ? MicahColors.royalGold
                                : (isDone ? MicahColors.electricCyan : MicahColors.subtleBorder)),
                        width: isToday ? 2.0 : 1.1,
                      ),
                      boxShadow: isToday
                          ? [BoxShadow(color: MicahColors.neonLime.withAlpha(95), blurRadius: 10)]
                          : [],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${S.t('day_label')} $dayNum',
                          style: TextStyle(
                            color: isToday ? MicahColors.neonLime : MicahColors.steelGray,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Icon(
                          isDone
                              ? Icons.check_circle_rounded
                              : (isDay7 ? Icons.emoji_events_rounded : Icons.monetization_on_rounded),
                          color: isDone
                              ? MicahColors.neonLime
                              : (isDay7 ? MicahColors.royalGold : MicahColors.electricCyan),
                          size: 19,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '+$reward',
                          style: TextStyle(
                            color: isDay7 ? MicahColors.royalGold : MicahColors.iceWhite,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              NeonPillButton(
                label: claimedToday
                    ? S.t('claimed')
                    : '${S.t('claim_today')} (+${GameStore.dailyStreakRewards[targetDay - 1]})',
                icon: claimedToday ? Icons.check_rounded : Icons.card_giftcard_rounded,
                showChevrons: !claimedToday,
                height: 44,
                fontSize: 13.5,
                onTap: claimedToday ? null : _claimStreak,
              ),

              const SizedBox(height: 16),

              // Hard Daily Missions Section
              NeonSectionTab(
                icon: Icons.military_tech_rounded,
                title: S.t('missions_title'),
                iconColor: MicahColors.royalGold,
              ),
              const SizedBox(height: 8),

              for (final m in missions)
                Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF10326E), Color(0xFF071636)],
                    ),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: m.canClaim
                          ? MicahColors.neonLime
                          : (m.claimed ? MicahColors.subtleBorder : MicahColors.electricCyan.withAlpha(140)),
                      width: m.canClaim ? 1.8 : 1.1,
                    ),
                    boxShadow: m.canClaim
                        ? [BoxShadow(color: MicahColors.neonLime.withAlpha(80), blurRadius: 10)]
                        : [],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              S.t(m.titleKey),
                              style: const TextStyle(
                                color: MicahColors.iceWhite,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: LinearProgressIndicator(
                                      value: (m.progress / m.target).clamp(0.0, 1.0),
                                      minHeight: 6,
                                      backgroundColor: MicahColors.midnightNavy,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        m.isCompleted ? MicahColors.neonLime : MicahColors.electricCyan,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${m.progress}/${m.target}',
                                  style: const TextStyle(
                                    color: MicahColors.iceWhite,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      NeonPillButton(
                        label: m.claimed ? '✓' : '+${m.rewardCoins}',
                        height: 34,
                        fontSize: 12,
                        horizontalPadding: const EdgeInsets.symmetric(horizontal: 12),
                        onTap: m.canClaim ? () => _claimMission(m.id) : null,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
