import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/micah_theme.dart';

/// 1. 60-FPS Radial Sunburst + Neon Energy Rays Background
class NeonArenaBackground extends StatelessWidget {
  final Widget child;
  final double rayCenterY;
  final Color rayColor;
  final bool showSideLimeAccents;

  const NeonArenaBackground({
    super.key,
    required this.child,
    this.rayCenterY = 0.24,
    this.rayColor = MicahColors.electricCyan,
    this.showSideLimeAccents = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _NeonSunburstPainter(
                rayCenterY: rayCenterY,
                rayColor: rayColor,
                showSideLimeAccents: showSideLimeAccents,
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _NeonSunburstPainter extends CustomPainter {
  final double rayCenterY;
  final Color rayColor;
  final bool showSideLimeAccents;

  _NeonSunburstPainter({
    required this.rayCenterY,
    required this.rayColor,
    required this.showSideLimeAccents,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Deep radial navy base
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(0, rayCenterY * 2 - 1),
          radius: 1.05,
          colors: const [
            Color(0xFF0E377A),
            Color(0xFF061A40),
            Color(0xFF030B1E),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(rect),
    );

    // Subtle light rays radiating from center
    final origin = Offset(size.width * 0.5, size.height * rayCenterY);
    final maxR = sqrt(size.width * size.width + size.height * size.height);
    const rayCount = 16;
    const step = (2 * pi) / rayCount;
    const halfSpread = step * 0.23;

    final rayPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 1.0,
        colors: [
          rayColor.withAlpha(42),
          rayColor.withAlpha(12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: origin, radius: maxR));

    for (int i = 0; i < rayCount; i++) {
      final a = i * step;
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(origin.dx + cos(a - halfSpread) * maxR, origin.dy + sin(a - halfSpread) * maxR)
        ..lineTo(origin.dx + cos(a + halfSpread) * maxR, origin.dy + sin(a + halfSpread) * maxR)
        ..close();
      canvas.drawPath(path, rayPaint);
    }

    // Optional Neon Lime energy streaks on the sides (used on Game Arena)
    if (showSideLimeAccents) {
      final limePaint = Paint()
        ..color = MicahColors.neonLime.withAlpha(55)
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke;

      final midY = size.height * 0.48;
      canvas.drawLine(Offset(0, midY - 45), Offset(size.width * 0.14, midY - 12), limePaint);
      canvas.drawLine(Offset(0, midY + 45), Offset(size.width * 0.14, midY + 12), limePaint);
      canvas.drawLine(Offset(size.width, midY - 45), Offset(size.width * 0.86, midY - 12), limePaint);
      canvas.drawLine(Offset(size.width, midY + 45), Offset(size.width * 0.86, midY + 12), limePaint);
    }

    // Soft bottom blue stage glow
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            MicahColors.electricBlue.withAlpha(35),
            Colors.transparent,
          ],
          stops: const [0.0, 0.25],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _NeonSunburstPainter old) =>
      old.rayCenterY != rayCenterY ||
      old.rayColor != rayColor ||
      old.showSideLimeAccents != showSideLimeAccents;
}

/// 2. Glossy Neon Container with Inner Top Sheen & Outer Glow
class NeonGlossCard extends StatelessWidget {
  final Widget child;
  final Color borderColor;
  final List<Color>? gradientColors;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double borderWidth;
  final int glowAlpha;
  final VoidCallback? onTap;

  const NeonGlossCard({
    super.key,
    required this.child,
    this.borderColor = MicahColors.electricCyan,
    this.gradientColors,
    this.radius = 20,
    this.padding = const EdgeInsets.all(14),
    this.borderWidth = 1.6,
    this.glowAlpha = 85,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = gradientColors ??
        const [
          Color(0xFF143C7D),
          Color(0xFF0A214B),
          Color(0xFF061533),
        ];

    final card = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: borderColor.withAlpha(glowAlpha),
            blurRadius: 16,
            spreadRadius: 0.4,
          ),
          BoxShadow(
            color: Colors.black.withAlpha(115),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - borderWidth),
        child: Stack(
          children: [
            // Subtle top glass reflection sheen
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 24,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withAlpha(34),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: card,
      ),
    );
  }
}

/// 3. Glossy 3D Pill Action Button (Neon Lime / Electric Blue / Disabled)
class NeonPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool showChevrons;
  final Color topColor;
  final Color bottomColor;
  final Color textColor;
  final Color borderColor;
  final double height;
  final double fontSize;
  final EdgeInsetsGeometry horizontalPadding;

  const NeonPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.showChevrons = false,
    this.topColor = MicahColors.neonLime,
    this.bottomColor = MicahColors.neonLimeDark,
    this.textColor = MicahColors.midnightNavy,
    this.borderColor = const Color(0xFFD8FF8A),
    this.height = 46,
    this.fontSize = 14.5,
    this.horizontalPadding = const EdgeInsets.symmetric(horizontal: 18),
  });

  factory NeonPillButton.blue({
    Key? key,
    required String label,
    required VoidCallback? onTap,
    IconData? icon,
    double height = 40,
    double fontSize = 13,
    EdgeInsetsGeometry horizontalPadding = const EdgeInsets.symmetric(horizontal: 14),
  }) {
    return NeonPillButton(
      key: key,
      label: label,
      onTap: onTap,
      icon: icon,
      topColor: const Color(0xFF1EA1FF),
      bottomColor: const Color(0xFF0A4EC4),
      textColor: MicahColors.iceWhite,
      borderColor: MicahColors.electricCyan,
      height: height,
      fontSize: fontSize,
      horizontalPadding: horizontalPadding,
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final tCol = enabled ? topColor : const Color(0xFF1B3054);
    final bCol = enabled ? bottomColor : const Color(0xFF0E1D38);
    final bdr = enabled ? borderColor : MicahColors.subtleBorder;
    final fg = enabled ? textColor : MicahColors.steelGray;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(height / 2),
        child: Container(
          height: height,
          padding: horizontalPadding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tCol, bCol],
            ),
            borderRadius: BorderRadius.circular(height / 2),
            border: Border.all(color: bdr, width: 1.6),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: tCol.withAlpha(110),
                      blurRadius: 14,
                      spreadRadius: 0.3,
                    ),
                    BoxShadow(
                      color: Colors.black.withAlpha(100),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: fg, size: fontSize + 4),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w900,
                    fontSize: fontSize,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              if (showChevrons) ...[
                const SizedBox(width: 4),
                Icon(Icons.double_arrow_rounded, color: fg, size: fontSize + 3),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 4. Slanted/Pill Section Header Tab (CAREER STATS / CHOOSE AVATAR style)
class NeonSectionTab extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color iconColor;

  const NeonSectionTab({
    super.key,
    required this.icon,
    required this.title,
    this.iconColor = MicahColors.electricCyan,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF154E9E), Color(0xFF0A2454)],
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(4),
            bottomLeft: Radius.circular(4),
          ),
          border: Border.all(color: MicahColors.electricCyan.withAlpha(160), width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 15),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(
                color: MicahColors.iceWhite,
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
