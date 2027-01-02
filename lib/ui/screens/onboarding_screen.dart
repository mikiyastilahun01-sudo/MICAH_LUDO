import 'package:flutter/material.dart';
import '../../data/game_store.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../widgets/neon_ui.dart';
import 'home_screen.dart';

const List<IconData> proAvatarIcons = [
  Icons.sports_esports_rounded,
  Icons.shield_rounded,
  Icons.bolt_rounded,
  Icons.local_fire_department_rounded,
  Icons.workspace_premium_rounded,
  Icons.rocket_launch_rounded,
  Icons.auto_awesome_rounded,
  Icons.psychology_rounded,
];

const List<String> proFlagOptions = [
  '🇪🇹',
  '🇰🇪',
  '🇳🇬',
  '🇿🇦',
  '🇺🇸',
  '🇬🇧',
  '🇦🇪',
  '🌍',
];

IconData proAvatarFor(int index) =>
    proAvatarIcons[index.clamp(0, proAvatarIcons.length - 1)];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  int _selectedAvatar = 0;
  String _selectedFlag = '🇪🇹';
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() => _errorText = S.t('name_required'));
      return;
    }
    GameStore.completeOnboarding(
      name: name,
      avatar: _selectedAvatar,
      flag: _selectedFlag,
    );
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NeonArenaBackground(
        rayCenterY: 0.18,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: NeonGlossCard(
                  borderColor: MicahColors.electricCyan,
                  borderWidth: 1.8,
                  glowAlpha: 100,
                  radius: 26,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Language Toggle Top Right
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          _langChip('EN', GameStore.lang == AppLang.en, () {
                            GameStore.setLanguage(AppLang.en);
                            setState(() {});
                          }),
                          const SizedBox(width: 6),
                          _langChip('አማ', GameStore.lang == AppLang.am, () {
                            GameStore.setLanguage(AppLang.am);
                            setState(() {});
                          }),
                        ],
                      ),

                      // Preview Glowing Avatar Badge
                      Center(
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              colors: [
                                Color(0xFF1D5AC7),
                                Color(0xFF07193B),
                              ],
                            ),
                            border: Border.all(color: MicahColors.royalGold, width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: MicahColors.electricCyan.withAlpha(115),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: Icon(
                            proAvatarFor(_selectedAvatar),
                            color: MicahColors.iceWhite,
                            size: 38,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),
                      Text(
                        S.t('welcome_title'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: MicahColors.iceWhite,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        S.t('welcome_sub'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: MicahColors.steelGray,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Player Name Pill Input
                      Row(
                        children: [
                          const Icon(Icons.person_rounded, color: MicahColors.electricCyan, size: 16),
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
                        textCapitalization: TextCapitalization.words,
                        style: const TextStyle(
                          color: MicahColors.iceWhite,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                        onChanged: (_) {
                          if (_errorText != null) setState(() => _errorText = null);
                        },
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: S.t('enter_name_hint'),
                          hintStyle: const TextStyle(color: MicahColors.steelGray, fontSize: 13),
                          errorText: _errorText,
                          filled: true,
                          fillColor: MicahColors.midnightNavy,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                          suffixIcon: const Icon(Icons.edit_rounded, color: MicahColors.electricCyan, size: 19),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: MicahColors.electricCyan.withAlpha(160), width: 1.3),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: MicahColors.neonLime, width: 1.8),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: MicahColors.ludoRed, width: 1.5),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: MicahColors.ludoRed, width: 1.8),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Avatar & Flag Panel
                      NeonSectionTab(
                        icon: Icons.palette_rounded,
                        title: S.t('choose_avatar'),
                        iconColor: MicahColors.neonLime,
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: MicahColors.midnightNavy.withAlpha(185),
                          borderRadius: const BorderRadius.only(
                            topRight: Radius.circular(14),
                            bottomLeft: Radius.circular(14),
                            bottomRight: Radius.circular(14),
                          ),
                          border: Border.all(color: MicahColors.electricCyan.withAlpha(110)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: proAvatarIcons.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 1.28,
                              ),
                              itemBuilder: (_, idx) {
                                final selected = _selectedAvatar == idx;
                                return InkWell(
                                  onTap: () => setState(() => _selectedAvatar = idx),
                                  borderRadius: BorderRadius.circular(11),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: selected
                                          ? const LinearGradient(
                                              colors: [Color(0xFF1A5CC7), Color(0xFF0A2A66)],
                                            )
                                          : null,
                                      color: selected ? null : MicahColors.cardBg,
                                      borderRadius: BorderRadius.circular(11),
                                      border: Border.all(
                                        color: selected
                                            ? MicahColors.neonLime
                                            : MicahColors.subtleBorder,
                                        width: selected ? 1.9 : 1.0,
                                      ),
                                      boxShadow: selected
                                          ? [
                                              BoxShadow(
                                                color: MicahColors.neonLime.withAlpha(90),
                                                blurRadius: 8,
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Icon(
                                      proAvatarIcons[idx],
                                      color: selected ? MicahColors.neonLime : MicahColors.iceWhite,
                                      size: 23,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 10),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: proFlagOptions.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 1.45,
                              ),
                              itemBuilder: (_, idx) {
                                final flag = proFlagOptions[idx];
                                final selected = _selectedFlag == flag;
                                return InkWell(
                                  onTap: () => setState(() => _selectedFlag = flag),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? MicahColors.electricBlue.withAlpha(80)
                                          : MicahColors.cardBg,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: selected
                                            ? MicahColors.neonLime
                                            : MicahColors.subtleBorder,
                                        width: selected ? 1.8 : 1.0,
                                      ),
                                    ),
                                    child: Text(flag, style: const TextStyle(fontSize: 18)),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Glossy Neon Lime Enter Arena Button
                      NeonPillButton(
                        label: S.t('start_playing'),
                        icon: Icons.play_arrow_rounded,
                        showChevrons: true,
                        height: 50,
                        fontSize: 15.5,
                        onTap: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _langChip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? MicahColors.electricBlue : MicahColors.midnightNavy,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? MicahColors.electricCyan : MicahColors.subtleBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? MicahColors.iceWhite : MicahColors.steelGray,
            fontWeight: FontWeight.w800,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }
}
