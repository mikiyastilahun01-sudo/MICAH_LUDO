import 'package:flutter/material.dart';
import '../../data/game_store.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../screens/onboarding_screen.dart';

Color rankColorFor(String tierKey) => switch (tierKey) {
      'rank_silver' => const Color(0xFFC8D4E3),
      'rank_gold' => MicahColors.royalGold,
      'rank_platinum' => MicahColors.electricCyan,
      'rank_diamond' => const Color(0xFFA855F7),
      'rank_grandmaster' => MicahColors.neonLime,
      _ => const Color(0xFFCD7F32),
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
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: MicahColors.surfaceCard(
            borderColor: rankCol.withAlpha(180),
            radius: 24,
            softGlow: true,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: rankCol.withAlpha(38),
                      border: Border.all(color: rankCol, width: 2),
                    ),
                    child: Icon(proAvatarFor(_avatar), color: MicahColors.iceWhite, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '${GameStore.playerName}$_flag',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: MicahColors.iceWhite,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: rankCol.withAlpha(36),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: rankCol, width: 1),
                              ),
                              child: Text(
                                S.t(rankKey),
                                style: TextStyle(
                                  color: rankCol,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${S.t('level')} ${GameStore.level} (${GameStore.xp}/100 XP)',
                              style: const TextStyle(
                                color: MicahColors.steelGray,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: MicahColors.steelGray),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: GameStore.xpRatio,
                  minHeight: 5,
                  backgroundColor: MicahColors.midnightNavy,
                  valueColor: AlwaysStoppedAnimation<Color>(rankCol),
                ),
              ),

              const SizedBox(height: 14),

              // Career Stats Grid
              Text(
                S.t('career_stats'),
                style: const TextStyle(
                  color: MicahColors.electricCyan,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.48,
                children: [
                  _statTile(S.t('stat_matches'), '${GameStore.totalMatches}', MicahColors.iceWhite),
                  _statTile(S.t('stat_wins'), '${GameStore.totalWins}', MicahColors.neonLime),
                  _statTile(S.t('stat_win_rate'), '${GameStore.winRatePercent}%', MicahColors.electricCyan),
                  _statTile(S.t('stat_streak'), '🔥 ${GameStore.currentWinStreak}', MicahColors.royalGold),
                  _statTile(S.t('stat_best_streak'), '${GameStore.bestWinStreak}', MicahColors.iceWhite),
                  _statTile(S.t('stat_captures'), '⚔ ${GameStore.totalCaptures}', MicahColors.ludoRed),
                ],
              ),

              const SizedBox(height: 16),

              // Edit Name
              Text(
                S.t('player_name'),
                style: const TextStyle(
                  color: MicahColors.steelGray,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameCtrl,
                maxLength: 16,
                style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w700),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  counterText: '',
                  errorText: _error,
                  filled: true,
                  fillColor: MicahColors.midnightNavy,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),

              const SizedBox(height: 12),

              // Avatar Row
              Text(
                S.t('choose_avatar'),
                style: const TextStyle(
                  color: MicahColors.steelGray,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (int i = 0; i < proAvatarIcons.length; i++)
                    InkWell(
                      onTap: () => setState(() => _avatar = i),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 38,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _avatar == i
                              ? MicahColors.electricBlue.withAlpha(80)
                              : MicahColors.midnightNavy,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _avatar == i ? MicahColors.neonLime : MicahColors.subtleBorder,
                          ),
                        ),
                        child: Icon(
                          proAvatarIcons[i],
                          color: _avatar == i ? MicahColors.neonLime : MicahColors.iceWhite,
                          size: 19,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // Flag Row
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final f in proFlagOptions)
                    InkWell(
                      onTap: () => setState(() => _flag = f),
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        width: 38,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _flag == f
                              ? MicahColors.electricBlue.withAlpha(80)
                              : MicahColors.midnightNavy,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: _flag == f ? MicahColors.neonLime : MicahColors.subtleBorder,
                          ),
                        ),
                        child: Text(f, style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 16),

              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: MicahColors.neonLime,
                  foregroundColor: MicahColors.midnightNavy,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _save,
                child: Text(
                  S.t('save'),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statTile(String label, String value, Color valColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: MicahColors.midnightNavy,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MicahColors.subtleBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(color: valColor, fontWeight: FontWeight.w900, fontSize: 13.5),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: MicahColors.steelGray, fontSize: 9.5, fontWeight: FontWeight.w700),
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
        SnackBar(content: Text('+$reward${S.t('coins_added')}')),
      );
    }
  }

  void _claimMission(String id) {
    final reward = GameStore.claimMission(id);
    if (reward > 0) {
      widget.onUpdated();
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('+$reward${S.t('coins_added')}')),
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
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: MicahColors.surfaceCard(
            borderColor: MicahColors.cyanHairline,
            radius: 24,
            softGlow: true,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title Row
              Row(
                children: [
                  const Icon(Icons.local_fire_department_rounded, color: MicahColors.royalGold, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      S.t('daily_streak_title'),
                      style: const TextStyle(
                        color: MicahColors.iceWhite,
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: MicahColors.steelGray),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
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
                  mainAxisSpacing: 7,
                  crossAxisSpacing: 7,
                  childAspectRatio: 1.02,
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
                      color: isToday
                          ? MicahColors.neonLime.withAlpha(32)
                          : (isDone ? MicahColors.electricBlue.withAlpha(35) : MicahColors.midnightNavy),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isToday
                            ? MicahColors.neonLime
                            : (isDay7
                                ? MicahColors.royalGold.withAlpha(170)
                                : (isDone ? MicahColors.electricCyan : MicahColors.subtleBorder)),
                        width: isToday ? 1.8 : 1.0,
                      ),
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
                          size: 18,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '+$reward',
                          style: TextStyle(
                            color: isDay7 ? MicahColors.royalGold : MicahColors.iceWhite,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: claimedToday ? MicahColors.cardElevated : MicahColors.neonLime,
                  foregroundColor: claimedToday ? MicahColors.steelGray : MicahColors.midnightNavy,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: claimedToday ? null : _claimStreak,
                icon: Icon(claimedToday ? Icons.check_rounded : Icons.card_giftcard_rounded, size: 19),
                label: Text(
                  claimedToday
                      ? S.t('claimed')
                      : '${S.t('claim_today')} (+${GameStore.dailyStreakRewards[targetDay - 1]})',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),

              const SizedBox(height: 18),

              // Hard Daily Missions Section
              Row(
                children: [
                  const Icon(Icons.military_tech_rounded, color: MicahColors.electricCyan, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    S.t('missions_title'),
                    style: const TextStyle(
                      color: MicahColors.iceWhite,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              for (final m in missions)
                Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: MicahColors.midnightNavy,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: m.canClaim
                          ? MicahColors.neonLime
                          : (m.claimed ? MicahColors.subtleBorder : MicahColors.cyanHairline),
                    ),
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
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: (m.progress / m.target).clamp(0.0, 1.0),
                                      minHeight: 5,
                                      backgroundColor: MicahColors.cardBg,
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
                                    color: MicahColors.steelGray,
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
                      SizedBox(
                        height: 34,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: m.canClaim
                                ? MicahColors.neonLime
                                : MicahColors.cardElevated,
                            foregroundColor: m.canClaim
                                ? MicahColors.midnightNavy
                                : MicahColors.steelGray,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: m.canClaim ? () => _claimMission(m.id) : null,
                          child: Text(
                            m.claimed ? '✓' : '+${m.rewardCoins}',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                          ),
                        ),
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
