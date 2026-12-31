import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../theme/micah_theme.dart';

class LudoBoardWidget extends StatelessWidget {
  final LudoEngine engine;
  const LudoBoardWidget({super.key, required this.engine});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: MicahColors.midnightNavy,
            border: Border.all(color: MicahColors.cyanHairline, width: 1.8),
            boxShadow: [
              BoxShadow(
                color: MicahColors.electricCyan.withAlpha(55),
                blurRadius: 16,
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.maxWidth;
              final cell = size / 15;
              final movable = engine.movableTokens.toSet();

              final Map<String, List<Token>> grouped = {};
              for (final player in engine.activePlayers) {
                for (final token in engine.tokens[player]!) {
                  final pos = engine.tokenGridPosition(token);
                  final key = '${pos[0].toStringAsFixed(1)}_${pos[1].toStringAsFixed(1)}';
                  grouped.putIfAbsent(key, () => []).add(token);
                }
              }

              final allTokens = <Token>[
                for (final p in engine.activePlayers) ...engine.tokens[p]!,
              ]..sort((a, b) {
                  final aPri = (a == engine.hoppingToken ? 2 : (movable.contains(a) ? 1 : 0));
                  final bPri = (b == engine.hoppingToken ? 2 : (movable.contains(b) ? 1 : 0));
                  return aPri.compareTo(bPri);
                });

              return ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        size: Size(size, size),
                        painter: _MicahBoardPainter(
                          yardNames: {
                            for (final c in engine.activePlayers) c: engine.playerName(c),
                          },
                        ),
                      ),
                    ),

                    // Keyed Smooth Hopping 3D Tokens (ዜሮ መንቀጥቀጥ)
                    for (final token in allTokens)
                      _buildToken(token, cell, movable.contains(token), grouped),

                    // Capture Burst Effect
                    if (engine.captureEventId > 0 && engine.lastCapturePos != null)
                      _CaptureBurstOverlay(
                        key: ValueKey('cap_${engine.captureEventId}'),
                        center: Offset(
                          engine.lastCapturePos![1] * cell + cell * 0.5,
                          engine.lastCapturePos![0] * cell + cell * 0.5,
                        ),
                        color: engine.lastCaptureColor ?? MicahColors.neonLime,
                        cell: cell,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildToken(
    Token token,
    double cell,
    bool canTap,
    Map<String, List<Token>> grouped,
  ) {
    final pos = engine.tokenGridPosition(token);
    final key = '${pos[0].toStringAsFixed(1)}_${pos[1].toStringAsFixed(1)}';
    final siblings = grouped[key] ?? [token];
    final stackIdx = siblings.indexOf(token);
    final isStacked = siblings.length > 1 && !token.isInYard;

    double dx = 0;
    double dy = 0;
    if (isStacked) {
      final angle = (2 * pi * stackIdx) / siblings.length;
      dx = cos(angle) * cell * 0.22;
      dy = sin(angle) * cell * 0.22;
    }

    final tokenW = isStacked ? cell * 0.78 : cell * 1.02;
    final tokenH = isStacked ? cell * 0.92 : cell * 1.18;
    final color = engine.colorValue(token.owner);
    final isHopping = engine.hoppingToken == token;

    return AnimatedPositioned(
      key: ValueKey('tok_${token.owner.name}_${token.index}'),
      duration: const Duration(milliseconds: 135),
      curve: Curves.easeInOutCubic,
      left: pos[1] * cell + (cell - tokenW) / 2 + dx,
      top: pos[0] * cell + (cell - tokenH) / 2 - cell * 0.1 + dy,
      width: tokenW,
      height: tokenH,
      child: GestureDetector(
        onTap: canTap
            ? () {
                if (GameStore.hapticsEnabled) HapticFeedback.lightImpact();
                engine.moveToken(token);
              }
            : null,
        child: _SmoothTokenHop(
          isHopping: isHopping,
          hopTick: engine.hopTick,
          cell: cell,
          child: CustomPaint(
            painter: _GlossyPawnPainter(color: color, highlighted: canTap),
          ),
        ),
      ),
    );
  }
}

/// ጠጠሩ ሳይፈርስና ሳይንቀጠቀጥ በለስላሳ ቅስት እንዲዘል የሚያደርግ Widget
class _SmoothTokenHop extends StatefulWidget {
  final bool isHopping;
  final int hopTick;
  final double cell;
  final Widget child;

  const _SmoothTokenHop({
    required this.isHopping,
    required this.hopTick,
    required this.cell,
    required this.child,
  });

  @override
  State<_SmoothTokenHop> createState() => _SmoothTokenHopState();
}

class _SmoothTokenHopState extends State<_SmoothTokenHop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 135),
    );
    if (widget.isHopping) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant _SmoothTokenHop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHopping &&
        (widget.hopTick != oldWidget.hopTick || !oldWidget.isHopping)) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final arc = sin(pi * _ctrl.value);
        final lift = arc * widget.cell * 0.40;
        final scale = 1.0 + arc * 0.14;
        return Transform.translate(
          offset: Offset(0, -lift),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: widget.child,
    );
  }
}

class _CaptureBurstOverlay extends StatelessWidget {
  final Offset center;
  final Color color;
  final double cell;

  const _CaptureBurstOverlay({
    super.key,
    required this.center,
    required this.color,
    required this.cell,
  });

  @override
  Widget build(BuildContext context) {
    final box = cell * 3.4;
    return Positioned(
      left: center.dx - box / 2,
      top: center.dy - box / 2,
      width: box,
      height: box,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          builder: (_, progress, __) {
            if (progress >= 0.99) return const SizedBox.shrink();
            return CustomPaint(
              painter: _CaptureBurstPainter(progress: progress, color: color),
            );
          },
        ),
      ),
    );
  }
}

class _CaptureBurstPainter extends CustomPainter {
  final double progress;
  final Color color;

  _CaptureBurstPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final maxR = size.width * 0.48;
    final alpha = ((1.0 - progress) * 255).toInt().clamp(0, 255);

    canvas.drawCircle(
      c,
      maxR * progress,
      Paint()
        ..color = MicahColors.neonLime.withAlpha(alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2 * (1.0 - progress) + 0.8,
    );

    canvas.drawCircle(
      c,
      maxR * progress * 0.65,
      Paint()..color = color.withAlpha((alpha * 0.45).toInt()),
    );

    final sparkPaint = Paint()..color = Colors.white.withAlpha(alpha);
    final colorSpark = Paint()..color = color.withAlpha(alpha);
    for (int i = 0; i < 10; i++) {
      final angle = (2 * pi * i) / 10;
      final dist = maxR * (0.2 + progress * 0.8);
      final pos = Offset(c.dx + cos(angle) * dist, c.dy + sin(angle) * dist);
      final r = (1.0 - progress) * 4.2 + 1.0;
      canvas.drawCircle(pos, r, i.isEven ? sparkPaint : colorSpark);
    }
  }

  @override
  bool shouldRepaint(covariant _CaptureBurstPainter old) => old.progress != progress;
}

class _GlossyPawnPainter extends CustomPainter {
  final Color color;
  final bool highlighted;
  _GlossyPawnPainter({required this.color, required this.highlighted});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (highlighted) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w / 2, h * 0.84), width: w * 0.96, height: h * 0.28),
        Paint()
          ..color = MicahColors.neonLime
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }

    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.87), width: w * 0.76, height: h * 0.20),
      Paint()..color = Colors.black.withAlpha(95),
    );

    final bodyPath = Path()
      ..moveTo(w * 0.22, h * 0.84)
      ..quadraticBezierTo(w * 0.36, h * 0.50, w * 0.44, h * 0.36)
      ..lineTo(w * 0.56, h * 0.36)
      ..quadraticBezierTo(w * 0.64, h * 0.50, w * 0.78, h * 0.84)
      ..quadraticBezierTo(w * 0.50, h * 0.94, w * 0.22, h * 0.84)
      ..close();

    final bodyShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(color, Colors.white, 0.35)!,
        color,
        Color.lerp(color, Colors.black, 0.38)!,
      ],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(bodyPath, Paint()..shader = bodyShader);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = Colors.black.withAlpha(110)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    final headCenter = Offset(w * 0.5, h * 0.28);
    final headR = w * 0.25;
    final headShader = RadialGradient(
      center: const Alignment(-0.35, -0.35),
      colors: [
        Color.lerp(color, Colors.white, 0.72)!,
        color,
        Color.lerp(color, Colors.black, 0.35)!,
      ],
    ).createShader(Rect.fromCircle(center: headCenter, radius: headR));

    canvas.drawCircle(headCenter, headR, Paint()..shader = headShader);
    canvas.drawCircle(
      headCenter,
      headR,
      Paint()
        ..color = Colors.black.withAlpha(100)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    canvas.drawCircle(
      Offset(w * 0.42, h * 0.22),
      headR * 0.26,
      Paint()..color = Colors.white.withAlpha(205),
    );
  }

  @override
  bool shouldRepaint(covariant _GlossyPawnPainter old) =>
      old.color != color || old.highlighted != highlighted;
}

class _MicahBoardPainter extends CustomPainter {
  final Map<PlayerColor, String> yardNames;
  _MicahBoardPainter({required this.yardNames});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width / 15;
    canvas.drawRect(Offset.zero & size, Paint()..color = MicahColors.iceWhite);

    final thinGrid = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final thickBorder = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    void fillCell(int r, int col, Color color) {
      canvas.drawRect(Rect.fromLTWH(col * c, r * c, c, c), Paint()..color = color);
    }

    for (int i = 1; i <= 5; i++) {
      fillCell(7, i, MicahColors.ludoRed);
      fillCell(i, 7, MicahColors.ludoGreen);
      fillCell(7, 14 - i, MicahColors.ludoYellow);
      fillCell(14 - i, 7, MicahColors.ludoBlue);
    }

    fillCell(6, 1, MicahColors.ludoRed);
    fillCell(1, 8, MicahColors.ludoGreen);
    fillCell(8, 13, MicahColors.ludoYellow);
    fillCell(13, 6, MicahColors.ludoBlue);

    for (int r = 0; r < 15; r++) {
      for (int col = 0; col < 15; col++) {
        final inYard = (r < 6 && col < 6) ||
            (r < 6 && col > 8) ||
            (r > 8 && col < 6) ||
            (r > 8 && col > 8) ||
            (r >= 6 && r <= 8 && col >= 6 && col <= 8);
        if (!inYard) {
          canvas.drawRect(Rect.fromLTWH(col * c, r * c, c, c), thinGrid);
        }
      }
    }

    void drawYard(double x, double y, Color color, PlayerColor owner, bool labelAtTop) {
      final outer = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, c * 6, c * 6),
        const Radius.circular(8),
      );
      canvas.drawRRect(outer, Paint()..color = color);
      canvas.drawRRect(outer, thickBorder);

      final inner = RRect.fromRectAndRadius(
        Rect.fromLTWH(x + c * 0.85, y + c * 0.85, c * 4.3, c * 4.3),
        const Radius.circular(8),
      );
      canvas.drawRRect(inner, Paint()..color = Colors.white);
      canvas.drawRRect(inner, thinGrid);

      for (final dr in [2.0, 4.0]) {
        for (final dc in [2.0, 4.0]) {
          final spot = Offset(x + dc * c, y + dr * c);
          canvas.drawCircle(spot, c * 0.56, Paint()..color = color);
          canvas.drawCircle(
            spot,
            c * 0.56,
            Paint()
              ..color = Colors.black.withAlpha(60)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1,
          );
        }
      }

      final name = yardNames[owner];
      if (name != null) {
        final tp = TextPainter(
          text: TextSpan(
            text: name.toUpperCase(),
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: c * 0.52,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 3)],
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout(maxWidth: c * 5.4);
        final ly = labelAtTop ? y + c * 0.14 : y + c * 5.22;
        tp.paint(canvas, Offset(x + (c * 6 - tp.width) / 2, ly));
      }
    }

    drawYard(0, 0, MicahColors.ludoRed, PlayerColor.red, true);
    drawYard(c * 9, 0, MicahColors.ludoGreen, PlayerColor.green, true);
    drawYard(0, c * 9, MicahColors.ludoBlue, PlayerColor.blue, false);
    drawYard(c * 9, c * 9, MicahColors.ludoYellow, PlayerColor.yellow, false);

    final center = Offset(c * 7.5, c * 7.5);
    void drawTri(Offset a, Offset b, Color col) {
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = col);
      canvas.drawPath(path, thickBorder);
    }

    drawTri(Offset(c * 6, c * 6), Offset(c * 6, c * 9), MicahColors.ludoRed);
    drawTri(Offset(c * 6, c * 6), Offset(c * 9, c * 6), MicahColors.ludoGreen);
    drawTri(Offset(c * 9, c * 6), Offset(c * 9, c * 9), MicahColors.ludoYellow);
    drawTri(Offset(c * 6, c * 9), Offset(c * 9, c * 9), MicahColors.ludoBlue);

    void drawSymbol(int r, int col, String sym, Color colr, double scale) {
      final tp = TextPainter(
        text: TextSpan(
          text: sym,
          style: TextStyle(color: colr, fontSize: c * scale, fontWeight: FontWeight.w900),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(col * c + (c - tp.width) / 2, r * c + (c - tp.height) / 2));
    }

    drawSymbol(2, 6, '☆', const Color(0xFF64748B), 0.72);
    drawSymbol(6, 12, '☆', const Color(0xFF64748B), 0.72);
    drawSymbol(12, 8, '☆', const Color(0xFF64748B), 0.72);
    drawSymbol(8, 2, '☆', const Color(0xFF64748B), 0.72);

    drawSymbol(7, 0, '→', MicahColors.ludoRed, 0.68);
    drawSymbol(0, 7, '↓', MicahColors.ludoGreen, 0.68);
    drawSymbol(7, 14, '←', MicahColors.ludoYellow, 0.68);
    drawSymbol(14, 7, '↑', MicahColors.ludoBlue, 0.68);
  }

  @override
  bool shouldRepaint(covariant _MicahBoardPainter old) => false;
}
