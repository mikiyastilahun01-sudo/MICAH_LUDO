import 'package:flutter/material.dart';
import '../../data/game_store.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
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
      body: Container(
        decoration: const BoxDecoration(gradient: MicahColors.bgGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: MicahColors.surfaceCard(
                    borderColor: MicahColors.cyanHairline,
                    radius: 24,
                    softGlow: true,
                  ),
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

                      // Preview Avatar Badge
                      Center(
                        child: Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                MicahColors.electricBlue.withAlpha(110),
                                MicahColors.electricCyan.withAlpha(60),
                              ],
                            ),
                            border: Border.all(color: MicahColors.neonLime, width: 2.2),
                            boxShadow: [
                              BoxShadow(
                                color: MicahColors.electricCyan.withAlpha(70),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                          child: Icon(
                            proAvatarFor(_selectedAvatar),
                            color: MicahColors.iceWhite,
                            size: 36,
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),
                      Text(
                        S.t('welcome_title'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: MicahColors.iceWhite,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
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

                      const SizedBox(height: 18),

                      // Name Input
                      Text(
                        S.t('player_name'),
                        style: const TextStyle(
                          color: MicahColors.electricCyan,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameCtrl,
                        maxLength: 16,
                        textCapitalization: TextCapitalization.words,
                        style: const TextStyle(
                          color: MicahColors.iceWhite,
                          fontWeight: FontWeight.w700,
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
                          prefixIcon: const Icon(Icons.person_outline_rounded, color: MicahColors.electricCyan),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: MicahColors.subtleBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: MicahColors.neonLime, width: 1.6),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Avatar Grid
                      Text(
                        S.t('choose_avatar'),
                        style: const TextStyle(
                          color: MicahColors.electricCyan,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: proAvatarIcons.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.2,
                        ),
                        itemBuilder: (_, idx) {
                          final selected = _selectedAvatar == idx;
                          return InkWell(
                            onTap: () => setState(() => _selectedAvatar = idx),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              decoration: BoxDecoration(
                                color: selected
                                    ? MicahColors.electricBlue.withAlpha(80)
                                    : MicahColors.midnightNavy,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected ? MicahColors.neonLime : MicahColors.subtleBorder,
                                  width: selected ? 1.8 : 1.0,
                                ),
                              ),
                              child: Icon(
                                proAvatarIcons[idx],
                                color: selected ? MicahColors.neonLime : MicahColors.iceWhite,
                                size: 24,
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 16),

                      // Flag Selector
                      Text(
                        S.t('choose_flag'),
                        style: const TextStyle(
                          color: MicahColors.electricCyan,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final flag in proFlagOptions)
                            InkWell(
                              onTap: () => setState(() => _selectedFlag = flag),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: 42,
                                height: 36,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _selectedFlag == flag
                                      ? MicahColors.electricBlue.withAlpha(75)
                                      : MicahColors.midnightNavy,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _selectedFlag == flag
                                        ? MicahColors.neonLime
                                        : MicahColors.subtleBorder,
                                  ),
                                ),
                                child: Text(flag, style: const TextStyle(fontSize: 18)),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // Start Playing CTA
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: MicahColors.neonLime,
                          foregroundColor: MicahColors.midnightNavy,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _submit,
                        icon: const Icon(Icons.play_arrow_rounded, size: 24),
                        label: Text(
                          S.t('start_playing'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            letterSpacing: 1.0,
                          ),
                        ),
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
          color: active ? MicahColors.electricBlue.withAlpha(80) : MicahColors.midnightNavy,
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
