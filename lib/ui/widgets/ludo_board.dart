import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../engine/ludo_engine.dart';
import '../../theme/micah_theme.dart';

class LudoBoardWidget extends StatelessWidget {
  final LudoEngine engine;
  const LudoBoardWidget({super.key, required this.engine});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: MicahColors.midnightNavy,
          border: Border.all(color: MicahColors.electricCyan, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: MicahColors.electricCyan.withAlpha(115),
              blurRadius: 22,
              spreadRadius: 1,
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.maxWidth;
            final cell = size / 15;
            final movable = engine.movableTokens.toSet();

            // በአንድ ሳጥን ላይ ያሉ ተደራራቢ ጠጠሮችን መለየት
            final Map<String, List<Token>> grouped = {};
            for (final player in engine.activePlayers) {
              for (final token in engine.tokens[player]!) {
                final pos = engine.tokenGridPosition(token);
                final key = '${pos[0].toStringAsFixed(1)}_${pos[1].toStringAsFixed(1)}';
                grouped.putIfAbsent(key, () => []).add(token);
              }
            }

            // የሚንቀሳቀሱ ጠጠሮች ከላይ (Foreground) እንዲሆኑ መደርደር
            final allTokens = <Token>[
              for (final p in engine.activePlayers) ...engine.tokens[p]!,
            ]..sort((a, b) => (movable.contains(a) ? 1 : 0).compareTo(movable.contains(b) ? 1 : 0));

            return ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Stack(
                children: [
                  // 1. በGPU Cache የሚሆን 15x15 ቦርድ
                  RepaintBoundary(
                    child: CustomPaint(
                      size: Size(size, size),
                      painter: _MicahBoardPainter(),
                    ),
                  ),

                  // 2. 3D Glossy Pawn ጠጠሮች
                  for (final token in allTokens)
                    _buildToken(token, cell, movable.contains(token), grouped),

                  // 3. መሃል ላይ ያለው ዳይስ (ከስክሪንሾቱ ጋር የተመሳሰለ)
                  Positioned(
                    left: cell * 6.2,
                    top: cell * 6.2,
                    width: cell * 2.6,
                    height: cell * 2.6,
                    child: GestureDetector(
                      onTap: () {
                        if (!engine.isCurrentPlayerBot) {
                          if (engine.hapticsEnabled) HapticFeedback.mediumImpact();
                          engine.rollDice();
                        }
                      },
                      child: AnimatedRotation(
                        turns: engine.isRolling ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 140),
                        child: AnimatedScale(
                          scale: engine.isRolling ? 1.14 : 1.0,
                          duration: const Duration(milliseconds: 140),
                          child: _DiceFace(
                            value: engine.diceValue,
                            borderColor: engine.colorValue(engine.currentPlayer),
                            canTap: !engine.hasRolled &&
                                !engine.isRolling &&
                                !engine.isMoving &&
                                !engine.isCurrentPlayerBot &&
                                engine.winnerLabel == null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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
      dx = cos(angle) * cell * 0.22;
      dy = sin(angle) * cell * 0.22;
    }

    final tokenW = isStacked ? cell * 0.78 : cell * 1.02;
    final tokenH = isStacked ? cell * 0.92 : cell * 1.18;
    final color = engine.colorValue(token.owner);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutBack,
      left: pos[1] * cell + (cell - tokenW) / 2 + dx,
      top: pos[0] * cell + (cell - tokenH) / 2 - cell * 0.1 + dy,
      width: tokenW,
      height: tokenH,
      child: GestureDetector(
        onTap: canTap
            ? () {
                if (engine.hapticsEnabled) HapticFeedback.lightImpact();
                engine.moveToken(token);
              }
            : null,
        child: CustomPaint(
          painter: _GlossyPawnPainter(
            color: color,
            highlighted: canTap,
          ),
        ),
      ),
    );
  }
}

class _GlossyPawnPainter extends CustomPainter {
  final Color color;
  final bool highlighted;

  _GlossyPawnPainter({required this.color, required this.highlighted});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Highlight ቀለበት (ሊንቀሳቀስ የሚችል ጠጠር ሲሆን)
    if (highlighted) {
      final glowPaint = Paint()
        ..color = MicahColors.neonLime.withAlpha(210)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w / 2, h * 0.84), width: w * 0.92, height: h * 0.28),
        glowPaint,
      );
    }

    // 2. የታች ጥላ
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.87), width: w * 0.76, height: h * 0.20),
      Paint()..color = Colors.black.withAlpha(95),
    );

    // 3. የጠጠሩ አካል (3D Cone Body)
    final bodyPath = Path()
      ..moveTo(w * 0.22, h * 0.84)
      ..quadraticBezierTo(w * 0.36, h * 0.50, w * 0.44, h * 0.36)
      ..lineTo(w * 0.56, h * 0.36)
      ..quadraticBezierTo(w * 0.64, h * 0.50, w * 0.78, h * 0.84)
      ..quadraticBezierTo(w * 0.50, h * 0.94, w * 0.22, h * 0.84)
      ..close();

    final bodyGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(color, Colors.white, 0.35)!,
        color,
        Color.lerp(color, Colors.black, 0.38)!,
      ],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = Colors.black.withAlpha(110)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // 4. የጠጠሩ ራስ (Glossy 3D Sphere)
    final headCenter = Offset(w * 0.5, h * 0.28);
    final headR = w * 0.25;
    final headGradient = RadialGradient(
      center: const Alignment(-0.35, -0.35),
      colors: [
        Color.lerp(color, Colors.white, 0.72)!,
        color,
        Color.lerp(color, Colors.black, 0.35)!,
      ],
    ).createShader(Rect.fromCircle(center: headCenter, radius: headR));

    canvas.drawCircle(headCenter, headR, Paint()..shader = headGradient);
    canvas.drawCircle(
      headCenter,
      headR,
      Paint()
        ..color = Colors.black.withAlpha(100)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    // 5. ነጭ የብርሃን ነጸብራቅ (Gloss highlight)
    canvas.drawCircle(
      Offset(w * 0.42, h * 0.22),
      headR * 0.26,
      Paint()..color = Colors.white.withAlpha(200),
    );
  }

  @override
  bool shouldRepaint(covariant _GlossyPawnPainter old) =>
      old.color != color || old.highlighted != highlighted;
}

class _DiceFace extends StatelessWidget {
  final int value;
  final Color borderColor;
  final bool canTap;

  const _DiceFace({
    required this.value,
    required this.borderColor,
    required this.canTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFDCE8F8)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: canTap ? MicahColors.neonLime : borderColor,
          width: canTap ? 3.2 : 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (canTap ? MicahColors.neonLime : borderColor).withAlpha(170),
            blurRadius: canTap ? 16 : 8,
            spreadRadius: canTap ? 2 : 0,
          ),
        ],
      ),
      child: CustomPaint(painter: _DicePipsPainter(value: value)),
    );
  }
}

class _DicePipsPainter extends CustomPainter {
  final int value;
  _DicePipsPainter({required this.value});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = MicahColors.midnightNavy;
    final r = size.width * 0.115;

    final tl = Offset(size.width * 0.23, size.height * 0.23);
    final tc = Offset(size.width * 0.50, size.height * 0.23);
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
      canvas.drawCircle(d, r, paint);
    }
    // ለ6 ሲሆን tc አይጠቀምም፤ unused warning ለመከላከል tc አልተጠቀመም
    assert(tc.dx > 0);
  }

  @override
  bool shouldRepaint(covariant _DicePipsPainter old) => old.value != value;
}

class _MicahBoardPainter extends CustomPainter {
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
      ..strokeWidth = 1.6;

    void fillCell(int r, int col, Color color) {
      canvas.drawRect(Rect.fromLTWH(col * c, r * c, c, c), Paint()..color = color);
    }

    // 1. የHome Columns ቀለም
    for (int i = 1; i <= 5; i++) {
      fillCell(7, i, MicahColors.ludoRed);
      fillCell(i, 7, MicahColors.ludoGreen);
      fillCell(7, 14 - i, MicahColors.ludoYellow);
      fillCell(14 - i, 7, MicahColors.ludoBlue);
    }

    // 2. የመነሻ ሳጥኖች (Start Squares)
    fillCell(6, 1, MicahColors.ludoRed);
    fillCell(1, 8, MicahColors.ludoGreen);
    fillCell(8, 13, MicahColors.ludoYellow);
    fillCell(13, 6, MicahColors.ludoBlue);

    // 3. የመስመሩ ፍርግርግ (Grid)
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

    // 4. 4ቱ ባለቀለም ቤቶች (Yards)
    void drawYard(double x, double y, Color color) {
      final outer = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, c * 6, c * 6),
        const Radius.circular(10),
      );
      canvas.drawRRect(outer, Paint()..color = color);
      canvas.drawRRect(outer, thickBorder);

      final inner = RRect.fromRectAndRadius(
        Rect.fromLTWH(x + c * 0.85, y + c * 0.85, c * 4.3, c * 4.3),
        const Radius.circular(10),
      );
      canvas.drawRRect(inner, Paint()..color = Colors.white);
      canvas.drawRRect(inner, thinGrid);

      // 4ቱ የጠጠር ክቦች
      final spotPaint = Paint()..color = color.withAlpha(45);
      final spotBorder = Paint()
        ..color = color.withAlpha(170)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      for (final dr in [2.0, 4.0]) {
        for (final dc in [2.0, 4.0]) {
          final center = Offset(x + dc * c, y + dr * c);
          canvas.drawCircle(center, c * 0.55, spotPaint);
          canvas.drawCircle(center, c * 0.55, spotBorder);
        }
      }
    }

    drawYard(0, 0, MicahColors.ludoRed);
    drawYard(c * 9, 0, MicahColors.ludoGreen);
    drawYard(0, c * 9, MicahColors.ludoBlue);
    drawYard(c * 9, c * 9, MicahColors.ludoYellow);

    // 5. መሃል ላይ ያሉት 4 ትሪያንግሎች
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

    // 6. የSafe Zone ኮከቦች
    const stars = [
      [2, 6, MicahColors.ludoGreen],
      [6, 12, MicahColors.ludoYellow],
      [12, 8, MicahColors.ludoBlue],
      [8, 2, MicahColors.ludoRed],
    ];
    for (final s in stars) {
      final r = s[0] as int;
      final col = s[1] as int;
      final starColor = s[2] as Color;
      final tp = TextPainter(
        text: TextSpan(
          text: '★',
          style: TextStyle(color: starColor, fontSize: c * 0.72, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(col * c + (c - tp.width) / 2, r * c + (c - tp.height) / 2));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
