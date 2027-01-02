import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../theme/micah_theme.dart';
import '../../theme/shop_catalog.dart';

class LudoBoardWidget extends StatelessWidget {
  final LudoEngine engine;
  const LudoBoardWidget({super.key, required this.engine});

  @override
  Widget build(BuildContext context) {
    final theme = ShopCatalog.boardThemeById(GameStore.selectedBoardTheme);

    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: theme.frameColor,
          gradient: theme.isWoodFrame
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF5A331C), Color(0xFF3E2212), Color(0xFF2B160B)],
                )
              : null,
          border: Border.all(color: theme.borderColor.withAlpha(195), width: 2.0),
          boxShadow: [
            BoxShadow(
              color: theme.glowColor.withAlpha(62),
              blurRadius: 16,
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.maxWidth;
            final cell = size / 15;
            final movable = engine.movableTokens.toSet();
            final blockades = engine.activeBlockades;
            final previews = engine.moveDestinationPreviews;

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
                if (aPri != bPri) return aPri.compareTo(bPri);
                return engine.tokenGridPosition(a)[0].compareTo(engine.tokenGridPosition(b)[0]);
              });

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // 1. ጠፍጣፋው የቦርድ ገጽታ ብቻ በClipRRect ይከለላል
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    children: [
                      RepaintBoundary(
                        child: CustomPaint(
                          size: Size(size, size),
                          painter: _MicahBoardPainter(
                            yardNames: {
                              for (final c in engine.activePlayers) c: engine.playerName(c),
                            },
                            theme: theme,
                          ),
                        ),
                      ),

                      // ዓለም አቀፍ Blockade Shield Overlay
                      for (final b in blockades)
                        Positioned(
                          left: b.pos[1] * cell,
                          top: b.pos[0] * cell,
                          width: cell,
                          height: cell,
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                color: b.color.withAlpha(38),
                                border: Border.all(color: b.color, width: 2.0),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              alignment: Alignment.topRight,
                              padding: const EdgeInsets.all(1),
                              child: Icon(
                                Icons.shield_rounded,
                                size: (cell * 0.42).clamp(8.0, 14.0),
                                color: b.color,
                              ),
                            ),
                          ),
                        ),

                      // Move Destination Preview Overlay
                      for (final p in previews)
                        Positioned(
                          left: p.pos[1] * cell,
                          top: p.pos[0] * cell,
                          width: cell,
                          height: cell,
                          child: IgnorePointer(
                            child: Center(
                              child: Container(
                                width: cell * 0.74,
                                height: cell * 0.74,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: (p.isCapture
                                          ? MicahColors.ludoRed
                                          : (p.isSafeOrHome
                                              ? MicahColors.neonLime
                                              : MicahColors.electricCyan))
                                      .withAlpha(48),
                                  border: Border.all(
                                    color: p.isCapture
                                        ? MicahColors.ludoRed
                                        : (p.isSafeOrHome
                                            ? MicahColors.neonLime
                                            : MicahColors.electricCyan),
                                    width: 2.0,
                                  ),
                                ),
                                child: Icon(
                                  p.isCapture
                                      ? Icons.gps_fixed_rounded
                                      : (p.isSafeOrHome ? Icons.verified_rounded : Icons.circle),
                                  size: (p.isCapture || p.isSafeOrHome)
                                      ? (cell * 0.42).clamp(9.0, 14.0)
                                      : (cell * 0.24).clamp(5.0, 8.0),
                                  color: p.isCapture
                                      ? MicahColors.ludoRed
                                      : (p.isSafeOrHome
                                          ? MicahColors.neonLime
                                          : MicahColors.electricCyan),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // 2. 3D ጠጠሮች ከClipRRect ውጭ ናቸው (ከላይም ከታችም ሆነ ሲዘሉ አይቆረጡም)
                for (final token in allTokens)
                  _buildToken(token, cell, movable.contains(token), grouped),

                // 3. Capture Burst Effect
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
            );
          },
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
      dx = cos(angle) * cell * 0.21;
      dy = sin(angle) * cell * 0.21;
    }

    final tokenW = isStacked ? cell * 0.78 : cell * 0.98;
    final tokenH = isStacked ? cell * 0.92 : cell * 1.16;
    final color = engine.colorValue(token.owner);
    final isHopping = engine.hoppingToken == token;

    return AnimatedPositioned(
      key: ValueKey('tok_${token.owner.name}_${token.index}'),
      duration: const Duration(milliseconds: 135),
      curve: Curves.easeInOutCubic,
      left: pos[1] * cell + (cell - tokenW) / 2 + dx,
      top: pos[0] * cell + (cell - tokenH) / 2 - cell * 0.12 + dy,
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
          highlighted: canTap,
          child: CustomPaint(
            painter: _Sculpted3DPawnPainter(color: color),
          ),
        ),
      ),
    );
  }
}

class _SmoothTokenHop extends StatefulWidget {
  final bool isHopping;
  final int hopTick;
  final double cell;
  final bool highlighted;
  final Widget child;

  const _SmoothTokenHop({
    required this.isHopping,
    required this.hopTick,
    required this.cell,
    required this.highlighted,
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
        final lift = arc * widget.cell * 0.44;
        final scale = 1.0 + arc * 0.14;

        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            CustomPaint(
              painter: _PawnGroundPainter(
                hopArc: arc,
                highlighted: widget.highlighted,
              ),
            ),
            Transform.translate(
              offset: Offset(0, -lift),
              child: Transform.scale(scale: scale, child: child),
            ),
          ],
        );
      },
      child: widget.child,
    );
  }
}
class _PawnGroundPainter extends CustomPainter {
  final double hopArc;
  final bool highlighted;

  _PawnGroundPainter({required this.hopArc, required this.highlighted});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (highlighted) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.87), width: w * 0.98, height: h * 0.28),
        Paint()
          ..color = MicahColors.neonLime
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.87), width: w * 0.98, height: h * 0.28),
        Paint()..color = MicahColors.neonLime.withAlpha(42),
      );
    }

    final sScale = 1.0 - hopArc * 0.28;
    final sAlpha = (120 - hopArc * 50).toInt().clamp(40, 125);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.53, h * 0.90),
        width: w * 0.80 * sScale,
        height: h * 0.21 * sScale,
      ),
      Paint()..color = Colors.black.withAlpha(sAlpha),
    );
  }

  @override
  bool shouldRepaint(covariant _PawnGroundPainter old) =>
      old.hopArc != hopArc || old.highlighted != highlighted;
}

class _Sculpted3DPawnPainter extends CustomPainter {
  final Color color;
  _Sculpted3DPawnPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final dark = Color.lerp(color, Colors.black, 0.48)!;
    final deep = Color.lerp(color, Colors.black, 0.65)!;
    final bright = Color.lerp(color, Colors.white, 0.45)!;
    final gleam = Color.lerp(color, Colors.white, 0.78)!;

    final lowerBase = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.84),
      width: w * 0.74,
      height: h * 0.21,
    );
    canvas.drawOval(
      lowerBase,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [dark, deep],
        ).createShader(lowerBase),
    );

    final upperBase = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.80),
      width: w * 0.72,
      height: h * 0.19,
    );
    canvas.drawOval(
      upperBase,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bright, color, dark],
        ).createShader(upperBase),
    );
    canvas.drawOval(
      upperBase,
      Paint()
        ..color = Colors.white.withAlpha(90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    final bodyPath = Path()
      ..moveTo(w * 0.22, h * 0.80)
      ..quadraticBezierTo(w * 0.34, h * 0.54, w * 0.41, h * 0.39)
      ..lineTo(w * 0.59, h * 0.39)
      ..quadraticBezierTo(w * 0.66, h * 0.54, w * 0.78, h * 0.80)
      ..quadraticBezierTo(w * 0.50, h * 0.89, w * 0.22, h * 0.80)
      ..close();

    final bodyRect = Rect.fromLTWH(w * 0.20, h * 0.38, w * 0.60, h * 0.52);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0.0, 0.28, 0.62, 0.88, 1.0],
          colors: [dark, bright, color, dark, Color.lerp(color, Colors.white, 0.18)!],
        ).createShader(bodyRect),
    );
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = Colors.black.withAlpha(115)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );

    final shinePath = Path()
      ..moveTo(w * 0.36, h * 0.77)
      ..quadraticBezierTo(w * 0.41, h * 0.57, w * 0.45, h * 0.43)
      ..lineTo(w * 0.49, h * 0.43)
      ..quadraticBezierTo(w * 0.46, h * 0.58, w * 0.43, h * 0.78)
      ..close();
    canvas.drawPath(shinePath, Paint()..color = Colors.white.withAlpha(70));

    final collar = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.40),
      width: w * 0.36,
      height: h * 0.085,
    );
    canvas.drawOval(
      collar,
      Paint()
        ..shader = LinearGradient(
          colors: [bright, color, dark],
        ).createShader(collar),
    );
    canvas.drawOval(
      collar,
      Paint()
        ..color = Colors.black.withAlpha(90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );

    final headCenter = Offset(w * 0.50, h * 0.25);
    final headR = w * 0.265;
    canvas.drawCircle(
      headCenter,
      headR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.38, -0.42),
          radius: 0.95,
          stops: const [0.0, 0.28, 0.72, 1.0],
          colors: [gleam, bright, color, dark],
        ).createShader(Rect.fromCircle(center: headCenter, radius: headR)),
    );
    canvas.drawCircle(
      headCenter,
      headR,
      Paint()
        ..color = Colors.black.withAlpha(110)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.41, h * 0.19),
        width: headR * 0.54,
        height: headR * 0.36,
      ),
      Paint()..color = Colors.white.withAlpha(215),
    );
  }

  @override
  bool shouldRepaint(covariant _Sculpted3DPawnPainter old) => old.color != color;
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

class _MicahBoardPainter extends CustomPainter {
  final Map<PlayerColor, String> yardNames;
  final BoardThemeSpec theme;

  _MicahBoardPainter({required this.yardNames, required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width / 15;
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.trackBg);

    final thinGrid = Paint()
      ..color = theme.gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final thickBorder = Paint()
      ..color = theme.isWoodFrame ? const Color(0xFF3E2212) : const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    void fillCell(int r, int col, Color color) {
      canvas.drawRect(Rect.fromLTWH(col * c, r * c, c, c), Paint()..color = color);
    }

    for (int i = 1; i <= 5; i++) {
      fillCell(7, i, theme.redColor);
      fillCell(i, 7, theme.greenColor);
      fillCell(7, 14 - i, theme.yellowColor);
      fillCell(14 - i, 7, theme.blueColor);
    }

    fillCell(6, 1, theme.redColor);
    fillCell(1, 8, theme.greenColor);
    fillCell(8, 13, theme.yellowColor);
    fillCell(13, 6, theme.blueColor);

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

    void drawTibebDiamonds(double xStart, double yCenter, double width) {
      const colors = [Color(0xFF0F9D58), Color(0xFFF4B400), Color(0xFFD62828)];
      final step = c * 0.42;
      final count = (width / step).floor();
      final startX = xStart + (width - count * step) / 2 + step / 2;
      final r = c * 0.13;
      for (int i = 0; i < count; i++) {
        final cx = startX + i * step;
        final diamond = Path()
          ..moveTo(cx, yCenter - r)
          ..lineTo(cx + r, yCenter)
          ..lineTo(cx, yCenter + r)
          ..lineTo(cx - r, yCenter)
          ..close();
        canvas.drawPath(diamond, Paint()..color = colors[i % colors.length]);
      }
    }

    void drawYard(double x, double y, Color color, PlayerColor owner, bool labelAtTop) {
      final outer = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, c * 6, c * 6),
        const Radius.circular(8),
      );
      canvas.drawRRect(outer, Paint()..color = color);
      canvas.drawRRect(outer, thickBorder);

      if (theme.isWoodFrame) {
        canvas.drawRRect(
          outer.deflate(2.0),
          Paint()
            ..color = MicahColors.royalGold.withAlpha(140)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }

      final inner = RRect.fromRectAndRadius(
        Rect.fromLTWH(x + c * 0.85, y + c * 0.85, c * 4.3, c * 4.3),
        const Radius.circular(8),
      );
      canvas.drawRRect(inner, Paint()..color = theme.trackBg);
      canvas.drawRRect(inner, thinGrid);

      if (theme.hasTibebAccent) {
        drawTibebDiamonds(x + c * 1.1, y + c * 1.12, c * 3.8);
        drawTibebDiamonds(x + c * 1.1, y + c * 4.88, c * 3.8);
      }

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

    drawYard(0, 0, theme.redColor, PlayerColor.red, true);
    drawYard(c * 9, 0, theme.greenColor, PlayerColor.green, true);
    drawYard(0, c * 9, theme.blueColor, PlayerColor.blue, false);
    drawYard(c * 9, c * 9, theme.yellowColor, PlayerColor.yellow, false);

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

    drawTri(Offset(c * 6, c * 6), Offset(c * 6, c * 9), theme.redColor);
    drawTri(Offset(c * 6, c * 6), Offset(c * 9, c * 6), theme.greenColor);
    drawTri(Offset(c * 9, c * 6), Offset(c * 9, c * 9), theme.yellowColor);
    drawTri(Offset(c * 6, c * 9), Offset(c * 9, c * 9), theme.blueColor);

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

    final starCol = theme.isWoodFrame ? const Color(0xFF8C5A2B) : const Color(0xFF64748B);
    drawSymbol(2, 6, '☆', starCol, 0.72);
    drawSymbol(6, 12, '☆', starCol, 0.72);
    drawSymbol(12, 8, '☆', starCol, 0.72);
    drawSymbol(8, 2, '☆', starCol, 0.72);

    drawSymbol(7, 0, '→', theme.redColor, 0.68);
    drawSymbol(0, 7, '↓', theme.greenColor, 0.68);
    drawSymbol(7, 14, '←', theme.yellowColor, 0.68);
    drawSymbol(14, 7, '↑', theme.blueColor, 0.68);
  }

  @override
  bool shouldRepaint(covariant _MicahBoardPainter old) => old.theme.id != theme.id;
}
