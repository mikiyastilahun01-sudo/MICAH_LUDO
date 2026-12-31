import 'dart:math';
import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';

/// 1. ረጋ ያለና ተፈጥሯዊ 3D Dice Widget (ያለ መንቀጥቀጥ)
class AnimatedRollingDice extends StatefulWidget {
  final int value;
  final bool isTurn;
  final bool isRolling;
  final bool canRoll;
  final VoidCallback? onTap;

  const AnimatedRollingDice({
    super.key,
    required this.value,
    required this.isTurn,
    required this.isRolling,
    required this.canRoll,
    this.onTap,
  });

  @override
  State<AnimatedRollingDice> createState() => _AnimatedRollingDiceState();
}

class _AnimatedRollingDiceState extends State<AnimatedRollingDice>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedRollingDice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRolling && !oldWidget.isRolling) {
      _ctrl.repeat();
    } else if (!widget.isRolling && oldWidget.isRolling) {
      _ctrl.animateTo(
        1.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: GestureDetector(
        onTap: widget.canRoll ? widget.onTap : null,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, child) {
            final t = _ctrl.value;
            final angleZ = sin(t * 2 * pi) * 0.24;
            final tiltX = sin(t * 2 * pi) * 0.20;
            final bounceY = -sin(t * pi).abs() * 3.5;
            final scale = 1.0 + sin(t * pi).abs() * 0.08;

            final m = Matrix4.identity()
              ..setEntry(3, 2, 0.0018)
              ..rotateX(tiltX)
              ..rotateZ(angleZ);

            return Transform.translate(
              offset: Offset(0, bounceY),
              child: Transform.scale(
                scale: scale,
                child: Transform(
                  alignment: Alignment.center,
                  transform: m,
                  child: child,
                ),
              ),
            );
          },
          child: Container(
            width: 52,
            height: 52,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: widget.isTurn ? MicahColors.cardElevated : MicahColors.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: widget.canRoll
                    ? MicahColors.neonLime
                    : (widget.isTurn ? MicahColors.electricCyan : MicahColors.subtleBorder),
                width: widget.canRoll ? 2.0 : 1.2,
              ),
              boxShadow: widget.canRoll
                  ? [BoxShadow(color: MicahColors.neonLime.withAlpha(80), blurRadius: 12)]
                  : [],
            ),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: widget.isTurn ? MicahColors.iceWhite : const Color(0xFF334155),
                borderRadius: BorderRadius.circular(8),
              ),
              child: CustomPaint(
                painter: _DicePipsPainter(
                  value: widget.isTurn ? widget.value : 6,
                  dotColor: widget.isTurn ? MicahColors.midnightNavy : MicahColors.deepNavy,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DicePipsPainter extends CustomPainter {
  final int value;
  final Color dotColor;
  _DicePipsPainter({required this.value, required this.dotColor});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = dotColor;
    final r = size.width * 0.13;
    final tl = Offset(size.width * 0.23, size.height * 0.23);
    final tr = Offset(size.width * 0.77, size.height * 0.23);
    final ml = Offset(size.width * 0.23, size.height * 0.50);
    final mc = Offset(size.width * 0.50, size.height * 0.50);
    final mr = Offset(size.width * 0.77, size.height * 0.50);
    final bl = Offset(size.width * 0.23, size.height * 0.77);
    final br = Offset(size.width * 0.77, size.height * 0.77);

    final dots = switch (value) {
      1 => [mc],
      2 => [tl, br],
      3 => [tl, mc, br],
      4 => [tl, tr, bl, br],
      5 => [tl, tr, mc, bl, br],
      _ => [tl, tr, ml, mr, bl, br],
    };
    for (final d in dots) {
      canvas.drawCircle(d, r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _DicePipsPainter old) =>
      old.value != value || old.dotColor != dotColor;
}

/// 2. 6 ሲወጣ የሚታይ Bonus Animation Badge (Positioned.fill — ቦርዱን አያነቃንቅም)
class SixBonusOverlay extends StatelessWidget {
  final int eventId;
  final Color accent;

  const SixBonusOverlay({
    super.key,
    required this.eventId,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    if (eventId == 0) {
      return const Positioned.fill(child: IgnorePointer(child: SizedBox.shrink()));
    }
    return Positioned.fill(
      child: IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder<double>(
            key: ValueKey('six_$eventId'),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 950),
            builder: (_, t, __) {
              if (t >= 0.99) return const SizedBox.shrink();
              final scale = t < 0.22
                  ? Curves.elasticOut.transform((t / 0.22).clamp(0.0, 1.0))
                  : 1.0 + (t - 0.22) * 0.08;
              final opacity = t < 0.7 ? 1.0 : (1.0 - (t - 0.7) / 0.3).clamp(0.0, 1.0);
              final dy = t > 0.65 ? -(t - 0.65) * 75 : 0.0;

              return Opacity(
                opacity: opacity,
                child: Transform.translate(
                  offset: Offset(0, dy),
                  child: Transform.scale(
                    scale: scale.clamp(0.0, 1.35),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [MicahColors.neonLime, MicahColors.electricCyan],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(color: accent.withAlpha(150), blurRadius: 22, spreadRadius: 2),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_awesome_rounded, color: MicahColors.midnightNavy, size: 22),
                          const SizedBox(width: 8),
                          Text(
                            S.t('bonus_six_badge'),
                            style: const TextStyle(
                              color: MicahColors.midnightNavy,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              letterSpacing: 0.8,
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
}

/// 3. ድል ሲገኝ የሚታይ Confetti + Trophy Winner Celebration
class WinnerCelebrationOverlay extends StatefulWidget {
  final String winnerText;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  const WinnerCelebrationOverlay({
    super.key,
    required this.winnerText,
    required this.onPlayAgain,
    required this.onHome,
  });

  @override
  State<WinnerCelebrationOverlay> createState() => _WinnerCelebrationOverlayState();
}

class _WinnerCelebrationOverlayState extends State<WinnerCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final List<_ConfettiBit> _bits;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    const palette = [
      MicahColors.neonLime,
      MicahColors.electricCyan,
      MicahColors.royalGold,
      MicahColors.ludoRed,
      MicahColors.iceWhite,
    ];
    _bits = List.generate(
      65,
      (i) => _ConfettiBit(
        x: rng.nextDouble(),
        yOffset: rng.nextDouble(),
        speed: 0.65 + rng.nextDouble() * 0.9,
        size: 5 + rng.nextDouble() * 6,
        sway: (rng.nextDouble() - 0.5) * 0.14,
        color: palette[i % palette.length],
      ),
    );
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withAlpha(165),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, __) => CustomPaint(
                  painter: _ConfettiPainter(bits: _bits, t: _ctrl.value),
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 26),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: MicahColors.surfaceCard(
                    borderColor: MicahColors.neonLime,
                    radius: 24,
                    softGlow: true,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: MicahColors.royalGold.withAlpha(35),
                          shape: BoxShape.circle,
                          border: Border.all(color: MicahColors.royalGold, width: 2),
                        ),
                        child: const Icon(Icons.emoji_events_rounded, color: MicahColors.royalGold, size: 42),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        S.t('victory_title'),
                        style: const TextStyle(
                          color: MicahColors.neonLime,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.winnerText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: MicahColors.iceWhite,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: MicahColors.midnightNavy,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          S.t('reward_earned'),
                          style: const TextStyle(
                            color: MicahColors.royalGold,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                side: BorderSide(color: MicahColors.cyanHairline),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: widget.onHome,
                              child: Text(
                                S.t('back_home'),
                                style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: MicahColors.neonLime,
                                foregroundColor: MicahColors.midnightNavy,
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: widget.onPlayAgain,
                              child: Text(
                                S.t('play_again'),
                                style: const TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),
                        ],
                      ),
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
}

class _ConfettiBit {
  final double x;
  final double yOffset;
  final double speed;
  final double size;
  final double sway;
  final Color color;
  _ConfettiBit({
    required this.x,
    required this.yOffset,
    required this.speed,
    required this.size,
    required this.sway,
    required this.color,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiBit> bits;
  final double t;
  _ConfettiPainter({required this.bits, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in bits) {
      final y = ((b.yOffset + t * b.speed) % 1.1 - 0.05) * size.height;
      final x = (b.x + sin(t * 2 * pi * b.speed + b.yOffset * 10) * b.sway) * size.width;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 2 * pi * b.speed * 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: b.size, height: b.size * 0.55),
          const Radius.circular(2),
        ),
        Paint()..color = b.color,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
