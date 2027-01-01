import 'package:flutter/material.dart';
import '../../data/game_store.dart';
import '../../l10n/app_strings.dart';
import '../../theme/micah_theme.dart';
import '../../theme/shop_catalog.dart';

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
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: MicahColors.surfaceCard(
            borderColor: MicahColors.cyanHairline,
            radius: 24,
            softGlow: true,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header + Coins Pill
              Row(
                children: [
                  const Icon(Icons.palette_rounded, color: MicahColors.neonLime, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      S.t('shop_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MicahColors.iceWhite,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: MicahColors.midnightNavy,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MicahColors.royalGold.withAlpha(150)),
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
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    icon: const Icon(Icons.close_rounded, color: MicahColors.steelGray, size: 21),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Tabs (Boards | 3D Dice)
              Row(
                children: [
                  Expanded(child: _tabBtn(S.t('tab_boards'), Icons.grid_view_rounded, 0)),
                  const SizedBox(width: 8),
                  Expanded(child: _tabBtn(S.t('tab_dice'), Icons.casino_rounded, 1)),
                ],
              ),

              const SizedBox(height: 14),

              if (_tabIdx == 0)
                for (final t in ShopCatalog.boardThemes) _boardCard(t)
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ShopCatalog.diceSkins.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.92,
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
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? MicahColors.electricBlue.withAlpha(75) : MicahColors.midnightNavy,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? MicahColors.electricCyan : MicahColors.subtleBorder,
            width: active ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: active ? MicahColors.neonLime : MicahColors.steelGray, size: 17),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: active ? MicahColors.iceWhite : MicahColors.steelGray,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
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

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: MicahColors.midnightNavy,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? MicahColors.neonLime : spec.borderColor.withAlpha(110),
          width: selected ? 1.8 : 1.1,
        ),
      ),
      child: Row(
        children: [
          // Mini Board Preview Swatch
          Container(
            width: 52,
            height: 52,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: spec.frameColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: spec.borderColor, width: 1.8),
              boxShadow: [BoxShadow(color: spec.glowColor.withAlpha(65), blurRadius: 8)],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Container(
                color: spec.trackBg,
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(child: Container(color: spec.redColor)),
                          const SizedBox(width: 5),
                          Expanded(child: Container(color: spec.greenColor)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(child: Container(color: spec.blueColor)),
                          const SizedBox(width: 5),
                          Expanded(child: Container(color: spec.yellowColor)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.t(spec.nameKey),
                  style: const TextStyle(
                    color: MicahColors.iceWhite,
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  S.t(spec.descKey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: MicahColors.steelGray, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 36,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: selected
                    ? MicahColors.cardElevated
                    : (owned
                        ? MicahColors.electricCyan
                        : (canAfford ? MicahColors.neonLime : MicahColors.cardElevated)),
                foregroundColor: selected
                    ? MicahColors.neonLime
                    : (owned || canAfford ? MicahColors.midnightNavy : MicahColors.steelGray),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: selected ? null : () => _onBoardTap(spec),
              child: Text(
                selected
                    ? S.t('equipped')
                    : (owned ? S.t('equip') : (spec.price == 0 ? S.t('free_tag') : '🪙 ${spec.price}')),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _diceCard(DiceSkinSpec spec) {
    final owned = GameStore.isDiceSkinOwned(spec.id);
    final selected = GameStore.selectedDiceSkin == spec.id;
    final canAfford = GameStore.coins >= spec.price;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MicahColors.midnightNavy,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? MicahColors.neonLime : spec.borderColor.withAlpha(115),
          width: selected ? 1.8 : 1.1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Mini 3D Dice Preview
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [spec.bodyLight, spec.bodyShadow],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: spec.borderColor, width: 1.6),
              boxShadow: [BoxShadow(color: spec.borderColor.withAlpha(65), blurRadius: 10)],
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [_pip(spec.sixPipColor), _pip(spec.sixPipColor)],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [_pip(spec.pipColor), _pip(spec.pipColor)],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [_pip(spec.sixPipColor), _pip(spec.sixPipColor)],
                  ),
                ],
              ),
            ),
          ),
          Text(
            S.t(spec.nameKey),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: MicahColors.iceWhite,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 32,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: selected
                    ? MicahColors.cardElevated
                    : (owned
                        ? MicahColors.electricCyan
                        : (canAfford ? MicahColors.neonLime : MicahColors.cardElevated)),
                foregroundColor: selected
                    ? MicahColors.neonLime
                    : (owned || canAfford ? MicahColors.midnightNavy : MicahColors.steelGray),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: selected ? null : () => _onDiceTap(spec),
              child: Text(
                selected
                    ? S.t('equipped')
                    : (owned ? S.t('equip') : (spec.price == 0 ? S.t('free_tag') : '🪙 ${spec.price}')),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pip(Color c) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );
}
