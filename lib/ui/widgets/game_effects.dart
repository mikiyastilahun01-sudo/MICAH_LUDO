import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/game_store.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../../theme/shop_catalog.dart';

class _Vec3 {
  final double x;
  final double y;
  final double z;
  const _Vec3(this.x, this.y, this.z);
}

class _CubeFace {
  final int number;
  final _Vec3 normal;
  final _Vec3 u;
  final _Vec3 v;
  const _CubeFace(this.number, this.normal, this.u, this.v);
}

/// 1. ባለ 6-ገጽ 3D Cube ዳይስ (ከShop 3D Dice Skins ጋር የተገናኘ)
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
    with TickerProviderStateMixin {
  late final AnimationController _rollCtrl;
  late final AnimationController _settleCtrl;

  double _fromRx = 0;
  double _fromRy = 0;
  double _fromRz = 0;
  double _fromLift = 0;

  double _toRx = 0;
  double _toRy = 0;

  double _rollBaseRx = 0;
  double _rollBaseRy = 0;

  double _lastRx = 0;
  double _lastRy = 0;
  double _lastRz = 0;
  double _lastLift = 0;

  (double, double) _targetAnglesFor(int face) => switch (face) {
        1 => (0.0, 0.0),
        2 => (0.0, -pi / 2),
        3 => (-pi / 2, 0.0),
        4 => (pi / 2, 0.0),
        5 => (0.0, pi / 2),
        _ => (0.0, pi),
      };

  double _nearestAngle(double from, double target) {
    final diff = (target - from) % (2 * pi);
    final wrapped = diff > pi ? diff - 2 * pi : diff;
    return from + wrapped;
  }

  int get _displayFace => widget.isTurn ? widget.value : 6;

  @override
  void initState() {
    super.initState();
    _rollCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _settleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );

    final (tx, ty) = _targetAnglesFor(_displayFace);
    _fromRx = _toRx = _lastRx = tx;
    _fromRy = _toRy = _lastRy = ty;
    _settleCtrl.value = 1.0;

    if (widget.isRolling) {
      _rollBaseRx = tx;
      _rollBaseRy = ty;
      _rollCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedRollingDice oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isRolling && !oldWidget.isRolling) {
      _settleCtrl.stop();
      _rollBaseRx = _lastRx;
      _rollBaseRy = _lastRy;
      _rollCtrl.repeat();
    } else if (!widget.isRolling && oldWidget.isRolling) {
      _rollCtrl.stop();
      final (tx, ty) = _targetAnglesFor(_displayFace);
      _fromRx = _lastRx;
      _fromRy = _lastRy;
      _fromRz = _lastRz;
      _fromLift = _lastLift;
      _toRx = _nearestAngle(_fromRx, tx);
      _toRy = _nearestAngle(_fromRy, ty);
      _settleCtrl.forward(from: 0.0);
    } else if (!widget.isRolling &&
        (_displayFace != (oldWidget.isTurn ? oldWidget.value : 6))) {
      final (tx, ty) = _targetAnglesFor(_displayFace);
      _fromRx = _lastRx;
      _fromRy = _lastRy;
      _fromRz = _lastRz;
      _fromLift = 0;
      _toRx = _nearestAngle(_fromRx, tx);
      _toRy = _nearestAngle(_fromRy, ty);
      _settleCtrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _rollCtrl.dispose();
    _settleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final skin = ShopCatalog.diceSkinById(GameStore.selectedDiceSkin);

    return RepaintBoundary(
      child: GestureDetector(
        onTap: widget.canRoll ? widget.onTap : null,
        child: Container(
          width: 54,
          height: 54,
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
          child: AnimatedBuilder(
            animation: Listenable.merge([_rollCtrl, _settleCtrl]),
            builder: (_, __) {
              double rx, ry, rz, lift;
              if (widget.isRolling) {
                final t = _rollCtrl.value;
                rx = _rollBaseRx + t * 2 * pi;
                ry = _rollBaseRy + t * 4 * pi;
                rz = sin(t * 2 * pi) * 0.30;
                lift = sin(t * pi).abs();
              } else {
                final k = Curves.easeOutCubic.transform(_settleCtrl.value);
                rx = _fromRx + (_toRx - _fromRx) * k;
                ry = _fromRy + (_toRy - _fromRy) * k;
                rz = _fromRz * (1.0 - k);
                lift = _fromLift * (1.0 - k);
              }

              _lastRx = rx;
              _lastRy = ry;
              _lastRz = rz;
              _lastLift = lift;

              return CustomPaint(
                painter: _Cube3DDicePainter(
                  rx: rx,
                  ry: ry,
                  rz: rz,
                  lift: lift,
                  isTurn: widget.isTurn,
                  skin: skin,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Cube3DDicePainter extends CustomPainter {
  final double rx;
  final double ry;
  final double rz;
  final double lift;
  final bool isTurn;
  final DiceSkinSpec skin;

  _Cube3DDicePainter({
    required this.rx,
    required this.ry,
    required this.rz,
    required this.lift,
    required this.isTurn,
    required this.skin,
  });

  static const List<_CubeFace> _faces = [
    _CubeFace(1, _Vec3(0, 0, 1), _Vec3(1, 0, 0), _Vec3(0, 1, 0)),
    _CubeFace(6, _Vec3(0, 0, -1), _Vec3(-1, 0, 0), _Vec3(0, 1, 0)),
    _CubeFace(2, _Vec3(1, 0, 0), _Vec3(0, 0, -1), _Vec3(0, 1, 0)),
    _CubeFace(5, _Vec3(-1, 0, 0), _Vec3(0, 0, 1), _Vec3(0, 1, 0)),
    _CubeFace(3, _Vec3(0, -1, 0), _Vec3(1, 0, 0), _Vec3(0, 0, 1)),
    _CubeFace(4, _Vec3(0, 1, 0), _Vec3(1, 0, 0), _Vec3(0, 0, -1)),
  ];

  static const double _camDist = 5.2;
  static const double _camTiltX = 0.23;
  static const double _camTiltY = -0.25;

  _Vec3 _rotate(_Vec3 v, double ax, double ay, double az) {
    final cy = cos(ay), sy = sin(ay);
    final x1 = v.x * cy + v.z * sy;
    final y1 = v.y;
    final z1 = -v.x * sy + v.z * cy;

    final cx = cos(ax), sx = sin(ax);
    final x2 = x1;
    final y2 = y1 * cx - z1 * sx;
    final z2 = y1 * sx + z1 * cx;

    final cz = cos(az), sz = sin(az);
    return _Vec3(x2 * cz - y2 * sz, x2 * sz + y2 * cz, z2);
  }

  _Vec3 _toView(_Vec3 local) {
    final world = _rotate(local, rx, ry, rz);
    return _rotate(world, _camTiltX, _camTiltY, 0.0);
  }

  Offset _project(_Vec3 v, Offset center, double unit) {
    final factor = _camDist / (_camDist - v.z);
    return Offset(
      center.dx + v.x * unit * factor,
      center.dy + v.y * unit * factor,
    );
  }

  List<Offset> _pipLayout(int number) => switch (number) {
        1 => const [Offset(0, 0)],
        2 => const [Offset(-0.48, -0.48), Offset(0.48, 0.48)],
        3 => const [Offset(-0.48, -0.48), Offset(0, 0), Offset(0.48, 0.48)],
        4 => const [
            Offset(-0.48, -0.48),
            Offset(0.48, -0.48),
            Offset(-0.48, 0.48),
            Offset(0.48, 0.48),
          ],
        5 => const [
            Offset(-0.48, -0.48),
            Offset(0.48, -0.48),
            Offset(0, 0),
            Offset(-0.48, 0.48),
            Offset(0.48, 0.48),
          ],
        _ => const [
            Offset(-0.48, -0.52),
            Offset(0.48, -0.52),
            Offset(-0.48, 0),
            Offset(0.48, 0),
            Offset(-0.48, 0.52),
            Offset(0.48, 0.52),
          ],
      };

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shadowW = w * (0.62 - lift * 0.14);
    final shadowH = h * (0.20 - lift * 0.05);
    final shadowAlpha = (120 - lift * 45).toInt().clamp(35, 130);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.52, h * 0.85),
        width: shadowW,
        height: shadowH,
      ),
      Paint()..color = Colors.black.withAlpha(shadowAlpha),
    );

    final center = Offset(w * 0.50, h * 0.48 - lift * 4.5);
    final unit = w * (0.265 + lift * 0.02);

    final visible = <({_CubeFace face, _Vec3 n, _Vec3 u, _Vec3 v})>[];
    for (final f in _faces) {
      final n = _toView(f.normal);
      if (n.z > (1.0 / _camDist)) {
        visible.add((
          face: f,
          n: n,
          u: _toView(f.u),
          v: _toView(f.v),
        ));
      }
    }
    visible.sort((a, b) => a.n.z.compareTo(b.n.z));

    final baseLight = isTurn
        ? skin.bodyLight
        : Color.lerp(skin.bodyLight, const Color(0xFF334155), 0.65)!;
    final baseShadow = isTurn
        ? skin.bodyShadow
        : Color.lerp(skin.bodyShadow, const Color(0xFF141E30), 0.72)!;
    final borderCol = isTurn ? skin.borderColor : const Color(0xFF0F172A);

    for (final item in visible) {
      final n = item.n;
      final u = item.u;
      final v = item.v;

      Offset corner(double su, double sv) => _project(
            _Vec3(
              n.x + u.x * su + v.x * sv,
              n.y + u.y * su + v.y * sv,
              n.z + u.z * su + v.z * sv,
            ),
            center,
            unit,
          );

      final p0 = corner(-1, -1);
      final p1 = corner(1, -1);
      final p2 = corner(1, 1);
      final p3 = corner(-1, 1);

      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(p3.dx, p3.dy)
        ..close();

      final lightDot = (n.x * -0.35 + n.y * -0.52 + n.z * 0.78).clamp(0.0, 1.0);
      final faceColor = Color.lerp(baseShadow, baseLight, 0.25 + 0.75 * lightDot)!;

      canvas.drawPath(path, Paint()..color = faceColor);
      canvas.drawPath(
        path,
        Paint()
          ..color = borderCol
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeJoin = StrokeJoin.round,
      );

      final pipColor = isTurn
          ? (item.face.number == 6 ? skin.sixPipColor : skin.pipColor)
          : Color.lerp(skin.pipColor, const Color(0xFF0B1324), 0.6)!;
      final pipPaint = Paint()..color = pipColor;

      const pipR = 0.165;
      for (final off in _pipLayout(item.face.number)) {
        final pipPath = Path();
        for (int i = 0; i < 8; i++) {
          final a = (2 * pi * i) / 8;
          final su = off.dx + cos(a) * pipR;
          final sv = off.dy + sin(a) * pipR;
          final pt = _project(
            _Vec3(
              n.x * 1.005 + u.x * su + v.x * sv,
              n.y * 1.005 + u.y * su + v.y * sv,
              n.z * 1.005 + u.z * su + v.z * sv,
            ),
            center,
            unit,
          );
          if (i == 0) {
            pipPath.moveTo(pt.dx, pt.dy);
          } else {
            pipPath.lineTo(pt.dx, pt.dy);
          }
        }
        pipPath.close();
        canvas.drawPath(pipPath, pipPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Cube3DDicePainter old) =>
      old.rx != rx ||
      old.ry != ry ||
      old.rz != rz ||
      old.lift != lift ||
      old.isTurn != isTurn ||
      old.skin.id != skin.id;
}

/// 2. Online-Only 15s Neon Turn Timer Ring (በተጫዋቹ Avatar ዙሪያ የሚዞር)
class OnlineTurnTimerRing extends StatelessWidget {
  final int remainingSeconds;
  final int maxSeconds;
  final Widget child;

  const OnlineTurnTimerRing({
    super.key,
    required this.remainingSeconds,
    this.maxSeconds = 15,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = (remainingSeconds / maxSeconds).clamp(0.0, 1.0);
    final urgent = remainingSeconds <= 5;
    final ringColor = urgent ? MicahColors.ludoRed : MicahColors.neonLime;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        CustomPaint(
          painter: _RoundedTimerRingPainter(
            progress: ratio,
            color: ringColor,
            trackColor: MicahColors.midnightNavy,
          ),
          child: Padding(
            padding: const EdgeInsets.all(3.5),
            child: child,
          ),
        ),
        Positioned(
          top: -7,
          right: -6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: urgent ? MicahColors.ludoRed : MicahColors.midnightNavy,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: ringColor, width: 1.2),
            ),
            child: Text(
              '${remainingSeconds}s',
              style: TextStyle(
                color: urgent ? Colors.white : ringColor,
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoundedTimerRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  _RoundedTimerRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(1.5), const Radius.circular(15));
    final path = Path()..addRRect(rrect);

    canvas.drawPath(
      path,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    if (progress <= 0) return;

    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      final extract = metric.extractPath(0, metric.length * progress);
      canvas.drawPath(extract, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RoundedTimerRingPainter old) =>
      old.progress != progress || old.color != color;
}

/// 3. 6 ሲወጣ የሚታይ Bonus Animation Badge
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

/// 4. ድል ሲገኝ የሚታይ Confetti + Trophy Winner Celebration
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
