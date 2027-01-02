import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/game_store.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../../theme/shop_catalog.dart';
import 'neon_ui.dart';

void showThemeShopDialog(
  BuildContext context, {
  required VoidCallback onUpdated,
}) {
  showDialog(
    context: context,
    builder: (_) => _ThemeShopDialog(onUpdated: onUpdated),
  );
}

class _ThemeShopDialog extends StatefulWidget {
  final VoidCallback onUpdated;
  const _ThemeShopDialog({required this.onUpdated});

  @override
  State<_ThemeShopDialog> createState() => _ThemeShopDialogState();
}

class _ThemeShopDialogState extends State<_ThemeShopDialog> {
  int _tabIdx = 0; // 0 = Boards, 1 = 3D Dice

  void _onBoardTap(BoardThemeSpec spec) {
    final wasOwned = GameStore.isBoardThemeOwned(spec.id);
    final ok = GameStore.buyOrSelectBoardTheme(spec.id, spec.price);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.t('not_enough_coins'))),
      );
      return;
    }
    widget.onUpdated();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(wasOwned ? S.t('theme_equipped') : S.t('theme_unlocked'))),
    );
  }

  void _onDiceTap(DiceSkinSpec spec) {
    final wasOwned = GameStore.isDiceSkinOwned(spec.id);
    final ok = GameStore.buyOrSelectDiceSkin(spec.id, spec.price);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.t('not_enough_coins'))),
      );
      return;
    }
    widget.onUpdated();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(wasOwned ? S.t('theme_equipped') : S.t('theme_unlocked'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      child: SingleChildScrollView(
        child: NeonGlossCard(
          borderColor: MicahColors.electricCyan,
          borderWidth: 2.0,
          glowAlpha: 115,
          radius: 26,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header + Coins Pill + Close
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: MicahColors.neonLime.withAlpha(35),
                      border: Border.all(color: MicahColors.neonLime, width: 1.4),
                    ),
                    child: const Icon(Icons.palette_rounded, color: MicahColors.neonLime, size: 19),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      S.t('shop_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MicahColors.iceWhite,
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0E2C61), Color(0xFF071738)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: MicahColors.electricCyan.withAlpha(170), width: 1.2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.monetization_on_rounded, color: MicahColors.royalGold, size: 15),
                        const SizedBox(width: 4),
                        Text(
                          '${GameStore.coins}',
                          style: const TextStyle(
                            color: MicahColors.iceWhite,
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: MicahColors.midnightNavy,
                        border: Border.all(color: MicahColors.electricCyan, width: 1.3),
                      ),
                      child: const Icon(Icons.close_rounded, color: MicahColors.iceWhite, size: 18),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Glowing Segmented Tabs (Boards | 3D Dice)
              Row(
                children: [
                  Expanded(child: _tabBtn(S.t('tab_boards'), Icons.grid_view_rounded, 0)),
                  const SizedBox(width: 10),
                  Expanded(child: _tabBtn(S.t('tab_dice'), Icons.casino_rounded, 1)),
                ],
              ),

              const SizedBox(height: 14),

              if (_tabIdx == 0)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ShopCatalog.boardThemes.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 11,
                    crossAxisSpacing: 11,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (_, idx) => _boardCard(ShopCatalog.boardThemes[idx]),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ShopCatalog.diceSkins.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 11,
                    crossAxisSpacing: 11,
                    childAspectRatio: 0.80,
                  ),
                  itemBuilder: (_, idx) => _diceCard(ShopCatalog.diceSkins[idx]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabBtn(String label, IconData icon, int index) {
    final active = _tabIdx == index;
    return InkWell(
      onTap: () => setState(() => _tabIdx = index),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1BB2FF), Color(0xFF0A5BD4)],
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0D2757), Color(0xFF071636)],
                ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? MicahColors.electricCyan : MicahColors.subtleBorder,
            width: active ? 1.6 : 1.1,
          ),
          boxShadow: active
              ? [BoxShadow(color: MicahColors.electricCyan.withAlpha(115), blurRadius: 12)]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: MicahColors.iceWhite, size: 17),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: active ? MicahColors.iceWhite : MicahColors.steelGray,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _boardCard(BoardThemeSpec spec) {
    final owned = GameStore.isBoardThemeOwned(spec.id);
    final selected = GameStore.selectedBoardTheme == spec.id;
    final canAfford = GameStore.coins >= spec.price;

    return _shopItemShell(
      selected: selected,
      glowColor: selected ? MicahColors.neonLime : spec.glowColor,
      preview: Container(
        width: 72,
        height: 72,
        padding: const EdgeInsets.all(4.5),
        decoration: BoxDecoration(
          color: spec.frameColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: spec.borderColor, width: 2.0),
          boxShadow: [BoxShadow(color: spec.glowColor.withAlpha(115), blurRadius: 14)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            color: spec.trackBg,
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: Container(color: spec.redColor)),
                      const SizedBox(width: 6),
                      Expanded(child: Container(color: spec.greenColor)),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(child: Container(color: spec.blueColor)),
                      const SizedBox(width: 6),
                      Expanded(child: Container(color: spec.yellowColor)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      title: S.t(spec.nameKey),
      subtitle: S.t(spec.descKey),
      actionButton: _actionPill(
        selected: selected,
        owned: owned,
        canAfford: canAfford,
        price: spec.price,
        onTap: () => _onBoardTap(spec),
      ),
    );
  }

  Widget _diceCard(DiceSkinSpec spec) {
    final owned = GameStore.isDiceSkinOwned(spec.id);
    final selected = GameStore.selectedDiceSkin == spec.id;
    final canAfford = GameStore.coins >= spec.price;

    return _shopItemShell(
      selected: selected,
      glowColor: selected ? MicahColors.neonLime : spec.borderColor,
      preview: SizedBox(
        width: 76,
        height: 76,
        child: CustomPaint(
          painter: _ShopDice3DPreviewPainter(skin: spec),
        ),
      ),
      title: S.t(spec.nameKey),
      actionButton: _actionPill(
        selected: selected,
        owned: owned,
        canAfford: canAfford,
        price: spec.price,
        onTap: () => _onDiceTap(spec),
      ),
    );
  }

  Widget _shopItemShell({
    required bool selected,
    required Color glowColor,
    required Widget preview,
    required String title,
    String? subtitle,
    required Widget actionButton,
  }) {
    final border = selected ? MicahColors.neonLime : MicahColors.electricCyan.withAlpha(155);
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF10316B), Color(0xFF061636)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: selected ? 2.1 : 1.3),
        boxShadow: [
          BoxShadow(
            color: (selected ? MicahColors.neonLime : MicahColors.electricCyan)
                .withAlpha(selected ? 110 : 50),
            blurRadius: selected ? 16 : 10,
          ),
        ],
      ),
      child: Stack(
        children: [
          // Soft radial spotlight behind the item preview
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.35),
                    radius: 0.72,
                    colors: [
                      glowColor.withAlpha(65),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          if (selected)
            Positioned(
              top: 7,
              right: 7,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: MicahColors.neonLimeDark,
                  shape: BoxShape.circle,
                  border: Border.all(color: MicahColors.neonLime, width: 1.6),
                  boxShadow: [
                    BoxShadow(color: MicahColors.neonLime.withAlpha(140), blurRadius: 8),
                  ],
                ),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 15),
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(9, 12, 9, 9),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                preview,
                Column(
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: MicahColors.iceWhite,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: MicahColors.steelGray, fontSize: 9.5),
                      ),
                    ],
                  ],
                ),
                SizedBox(width: double.infinity, child: actionButton),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionPill({
    required bool selected,
    required bool owned,
    required bool canAfford,
    required int price,
    required VoidCallback onTap,
  }) {
    if (selected) {
      return NeonPillButton(
        label: S.t('equipped'),
        icon: Icons.check_circle_rounded,
        topColor: const Color(0xFF47E600),
        bottomColor: const Color(0xFF159E00),
        textColor: Colors.white,
        borderColor: MicahColors.neonLime,
        height: 34,
        fontSize: 11.5,
        horizontalPadding: const EdgeInsets.symmetric(horizontal: 8),
        onTap: null,
      );
    }
    if (owned) {
      return NeonPillButton.blue(
        label: S.t('equip'),
        height: 34,
        fontSize: 11.5,
        horizontalPadding: const EdgeInsets.symmetric(horizontal: 8),
        onTap: onTap,
      );
    }
    return NeonPillButton(
      label: price == 0 ? S.t('free_tag') : '$price',
      icon: price == 0 ? null : Icons.monetization_on_rounded,
      topColor: canAfford ? const Color(0xFF1EA1FF) : const Color(0xFF1B335E),
      bottomColor: canAfford ? const Color(0xFF0A4EC4) : const Color(0xFF0E1D38),
      textColor: canAfford ? MicahColors.iceWhite : MicahColors.steelGray,
      borderColor: canAfford ? MicahColors.electricCyan : MicahColors.subtleBorder,
      height: 34,
      fontSize: 12,
      horizontalPadding: const EdgeInsets.symmetric(horizontal: 8),
      onTap: onTap,
    );
  }
}

/// Isometric 3-Face 3D Cube Preview Painter for the Shop
class _ShopDice3DPreviewPainter extends CustomPainter {
  final DiceSkinSpec skin;
  _ShopDice3DPreviewPainter({required this.skin});

  static const double _camDist = 5.2;
  static const double _ax = -0.48;
  static const double _ay = -0.58;

  List<double> _rot(List<double> v) {
    final cy = cos(_ay), sy = sin(_ay);
    final x1 = v[0] * cy + v[2] * sy;
    final y1 = v[1];
    final z1 = -v[0] * sy + v[2] * cy;

    final cx = cos(_ax), sx = sin(_ax);
    return [x1, y1 * cx - z1 * sx, y1 * sx + z1 * cx];
  }

  Offset _proj(List<double> v, Offset c, double u) {
    final f = _camDist / (_camDist - v[2]);
    return Offset(c.dx + v[0] * u * f, c.dy + v[1] * u * f);
  }

  List<Offset> _pips(int n) => switch (n) {
        2 => const [Offset(-0.46, -0.46), Offset(0.46, 0.46)],
        3 => const [Offset(-0.46, -0.46), Offset(0, 0), Offset(0.46, 0.46)],
        _ => const [
            Offset(-0.46, -0.52),
            Offset(0.46, -0.52),
            Offset(-0.46, 0),
            Offset(0.46, 0),
            Offset(-0.46, 0.52),
            Offset(0.46, 0.52),
          ],
      };

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.87), width: w * 0.62, height: h * 0.16),
      Paint()..color = Colors.black.withAlpha(110),
    );

    final center = Offset(w * 0.5, h * 0.48);
    final unit = w * 0.27;

    final faces = [
      (num: 3, n: _rot([0, -1, 0]), u: _rot([1, 0, 0]), v: _rot([0, 0, 1])),
      (num: 6, n: _rot([0, 0, 1]), u: _rot([1, 0, 0]), v: _rot([0, 1, 0])),
      (num: 2, n: _rot([1, 0, 0]), u: _rot([0, 0, -1]), v: _rot([0, 1, 0])),
    ]..sort((a, b) => a.n[2].compareTo(b.n[2]));

    for (final f in faces) {
      Offset corner(double su, double sv) => _proj(
            [
              f.n[0] + f.u[0] * su + f.v[0] * sv,
              f.n[1] + f.u[1] * su + f.v[1] * sv,
              f.n[2] + f.u[2] * su + f.v[2] * sv,
            ],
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

      final light = (f.n[0] * -0.3 + f.n[1] * -0.58 + f.n[2] * 0.75).clamp(0.0, 1.0);
      final fill = Color.lerp(skin.bodyShadow, skin.bodyLight, 0.22 + 0.78 * light)!;

      canvas.drawPath(path, Paint()..color = fill);
      canvas.drawPath(
        path,
        Paint()
          ..color = skin.borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeJoin = StrokeJoin.round,
      );

      final pipPaint = Paint()..color = f.num == 6 ? skin.sixPipColor : skin.pipColor;
      const r = 0.16;
      for (final off in _pips(f.num)) {
        final pipPath = Path();
        for (int i = 0; i < 8; i++) {
          final a = (2 * pi * i) / 8;
          final su = off.dx + cos(a) * r;
          final sv = off.dy + sin(a) * r;
          final pt = _proj(
            [
              f.n[0] * 1.005 + f.u[0] * su + f.v[0] * sv,
              f.n[1] * 1.005 + f.u[1] * su + f.v[1] * sv,
              f.n[2] * 1.005 + f.u[2] * su + f.v[2] * sv,
            ],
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
  bool shouldRepaint(covariant _ShopDice3DPreviewPainter old) => old.skin.id != skin.id;
}
