import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/game_store.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _logoScale;
  late final Animation<double> _fadeIn;
  late final Animation<double> _progress;
  Timer? _navTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1950),
    );

    _logoScale = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
    );
    _fadeIn = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.12, 0.60, curve: Curves.easeOut),
    );
    _progress = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.15, 1.0, curve: Curves.easeInOut),
    );

    _ctrl.forward();
    _navTimer = Timer(const Duration(milliseconds: 2150), _goNext);
  }

  void _goNext() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _navTimer?.cancel();
    final target = GameStore.isProfileSetupDone
        ? const HomeScreen()
        : const OnboardingScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, __, ___) => target,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goNext,
        child: Container(
          decoration: const BoxDecoration(gradient: MicahColors.bgGradient),
          child: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: AnimatedBuilder(
                    animation: _fadeIn,
                    builder: (_, __) => Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            MicahColors.electricCyan.withAlpha((55 * _fadeIn.value).toInt()),
                            MicahColors.electricBlue.withAlpha((25 * _fadeIn.value).toInt()),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ScaleTransition(
                          scale: _logoScale,
                          child: FadeTransition(
                            opacity: _fadeIn,
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: MicahColors.cardBg,
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: MicahColors.electricCyan.withAlpha(140),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: MicahColors.electricCyan.withAlpha(65),
                                    blurRadius: 24,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Image.asset(
                                  'assets/images/logo.png',
                                  width: 132,
                                  height: 132,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const SizedBox(
                                    width: 132,
                                    height: 132,
                                    child: Icon(
                                      Icons.workspace_premium_rounded,
                                      color: MicahColors.royalGold,
                                      size: 72,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        FadeTransition(
                          opacity: _fadeIn,
                          child: Column(
                            children: [
                              const Text(
                                'MICAH LUDO',
                                style: TextStyle(
                                  color: MicahColors.iceWhite,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 3,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                S.t('slogan'),
                                style: const TextStyle(
                                  color: MicahColors.neonLime,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          width: 165,
                          child: AnimatedBuilder(
                            animation: _progress,
                            builder: (_, __) => ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: _progress.value,
                                minHeight: 4,
                                backgroundColor: MicahColors.cardElevated,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  MicahColors.electricCyan,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 22,
                  child: FadeTransition(
                    opacity: _fadeIn,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          S.t('tap_to_skip'),
                          style: const TextStyle(
                            color: MicahColors.steelGray,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          S.t('dev_credit'),
                          style: TextStyle(
                            color: MicahColors.steelGray.withAlpha(170),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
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
}
