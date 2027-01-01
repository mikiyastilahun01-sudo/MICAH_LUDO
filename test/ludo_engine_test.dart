import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:micah_ludo/data/game_store.dart';
import 'package:micah_ludo/engine/ludo_engine.dart';
import 'package:micah_ludo/online/online_service.dart';
import 'package:micah_ludo/theme/shop_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GameStore.sfxEnabled = false;
    GameStore.musicEnabled = false;
    GameStore.hapticsEnabled = false;
  });

  test('Token leaves yard only on 6 and grants bonus turn', () async {
    final engine = LudoEngine(
      mode: GameMode.classic,
      variant: RuleVariant.classic,
      activePlayers: [PlayerColor.red, PlayerColor.yellow],
      bots: const {},
      customNames: const {},
      hapticsEnabled: false,
    );

    final token = engine.tokens[PlayerColor.red]!.first;
    expect(engine.canMove(token, 5), isFalse);
    expect(engine.canMove(token, 6), isTrue);

    engine.hasRolled = true;
    engine.diceValue = 6;
    await engine.moveToken(token);

    expect(token.progress, 0);
    expect(engine.currentPlayer, PlayerColor.red);
    engine.dispose();
  });

  test('Capture sends opponent back to yard and grants bonus turn', () async {
    final engine = LudoEngine(
      mode: GameMode.classic,
      variant: RuleVariant.classic,
      activePlayers: [PlayerColor.red, PlayerColor.yellow],
      bots: const {},
      customNames: const {},
      hapticsEnabled: false,
    );

    final redToken = engine.tokens[PlayerColor.red]!.first..progress = 5;
    final yellowToken = engine.tokens[PlayerColor.yellow]!.first..progress = 36;

    engine.hasRolled = true;
    engine.diceValue = 5;
    await engine.moveToken(redToken);

    expect(redToken.progress, 10);
    expect(yellowToken.progress, -1);
    expect(engine.captures[PlayerColor.red], 1);
    expect(engine.currentPlayer, PlayerColor.red);
    engine.dispose();
  });

  test('Safe zone prevents capture and allows opponent coexistence/passage', () async {
    final engine = LudoEngine(
      mode: GameMode.classic,
      variant: RuleVariant.classic,
      activePlayers: [PlayerColor.red, PlayerColor.yellow],
      bots: const {},
      customNames: const {},
      hapticsEnabled: false,
    );

    final redToken = engine.tokens[PlayerColor.red]!.first..progress = 5;
    engine.tokens[PlayerColor.yellow]![0].progress = 34;
    engine.tokens[PlayerColor.yellow]![1].progress = 34;

    expect(engine.canMove(redToken, 3), isTrue);
    expect(engine.canMove(redToken, 5), isTrue);

    engine.hasRolled = true;
    engine.diceValue = 3;
    await engine.moveToken(redToken);

    expect(redToken.progress, 8);
    expect(engine.tokens[PlayerColor.yellow]![0].progress, 34);
    expect(engine.captures[PlayerColor.red], 0);
    expect(engine.currentPlayer, PlayerColor.yellow);
    engine.dispose();
  });

  test('International Blockade prevents opponent from landing on or passing 2 friendly tokens', () {
    final engine = LudoEngine(
      mode: GameMode.classic,
      variant: RuleVariant.classic,
      activePlayers: [PlayerColor.red, PlayerColor.yellow],
      bots: const {},
      customNames: const {},
      hapticsEnabled: false,
    );

    engine.tokens[PlayerColor.yellow]![0].progress = 36;
    engine.tokens[PlayerColor.yellow]![1].progress = 36;
    final yellowThird = engine.tokens[PlayerColor.yellow]![2]..progress = 34;
    final redToken = engine.tokens[PlayerColor.red]!.first..progress = 7;

    expect(engine.activeBlockades.length, 1);
    expect(engine.canMove(redToken, 2), isTrue);
    expect(engine.canMove(redToken, 3), isFalse);
    expect(engine.canMove(redToken, 5), isFalse);
    expect(engine.canMove(yellowThird, 4), isTrue);
    engine.dispose();
  });

  test('Team Mode forms shared blockade and activates teammate assist after finishing', () async {
    final engine = LudoEngine(
      mode: GameMode.team,
      variant: RuleVariant.classic,
      activePlayers: PlayerColor.values,
      bots: const {},
      customNames: const {},
      hapticsEnabled: false,
    );

    expect(engine.isTeammate(PlayerColor.red, PlayerColor.yellow), isTrue);
    expect(engine.isTeammate(PlayerColor.red, PlayerColor.green), isFalse);

    final redToken = engine.tokens[PlayerColor.red]!.first..progress = 10;
    final yellowToken = engine.tokens[PlayerColor.yellow]!.first..progress = 36;
    final greenToken = engine.tokens[PlayerColor.green]!.first..progress = 47;

    expect(redToken.progress, 10);
    expect(yellowToken.progress, 36);
    expect(engine.canMove(greenToken, 2), isFalse);
    expect(engine.canMove(greenToken, 4), isFalse);

    for (final t in engine.tokens[PlayerColor.red]!) {
      t.progress = 56;
    }
    engine.currentTurnIdx = 0;
    expect(engine.isAssistingTeammate, isTrue);
    expect(engine.controllableColor, PlayerColor.yellow);
    engine.dispose();
  });

  test('Quick Mode starts with 1 token out and wins with 2 tokens home', () async {
    final engine = LudoEngine(
      mode: GameMode.classic,
      variant: RuleVariant.quick,
      activePlayers: [PlayerColor.red, PlayerColor.yellow],
      bots: const {},
      customNames: const {},
      hapticsEnabled: false,
    );

    expect(engine.tokensNeededToWin, 2);
    expect(engine.tokens[PlayerColor.red]![0].progress, 0);
    expect(engine.tokens[PlayerColor.red]![1].progress, -1);

    engine.tokens[PlayerColor.red]![0].progress = 56;
    final second = engine.tokens[PlayerColor.red]![1]..progress = 54;

    engine.hasRolled = true;
    engine.diceValue = 2;
    await engine.moveToken(second);

    expect(second.isHome, isTrue);
    expect(engine.winnerLabel, isNotNull);
    engine.dispose();
  });

  test('Online remote state sync updates board accurately and enforces version check', () async {
    final host = LudoEngine(
      mode: GameMode.classic,
      variant: RuleVariant.classic,
      activePlayers: [PlayerColor.blue, PlayerColor.green],
      bots: const {},
      customNames: const {},
      localOnlineColor: PlayerColor.blue,
      hapticsEnabled: false,
    );

    final guest = LudoEngine(
      mode: GameMode.classic,
      variant: RuleVariant.classic,
      activePlayers: [PlayerColor.blue, PlayerColor.green],
      bots: const {},
      customNames: const {},
      localOnlineColor: PlayerColor.green,
      hapticsEnabled: false,
    );

    host.tokens[PlayerColor.blue]![0].progress = 12;
    host.currentTurnIdx = 1;
    host.diceValue = 4;

    guest.applyRemoteState(host.exportOnlineState());

    expect(guest.tokens[PlayerColor.blue]![0].progress, 12);
    expect(guest.currentTurnIdx, 1);
    expect(guest.diceValue, 4);
    expect(guest.isLocalPlayersTurn, isTrue);

    await expectLater(
      () => OnlineService.pushGameState(
        code: '123456',
        version: 5,
        expectedVersion: 2,
        gameState: host.exportOnlineState(),
      ),
      throwsA(isA<OnlineSyncException>()),
    );

    host.dispose();
    guest.dispose();
  });

  test('Hard Economy starts at 0 coins, enforces 7-day streak & daily missions', () async {
    SharedPreferences.setMockInitialValues({});
    await GameStore.init();
    GameStore.sfxEnabled = false;
    GameStore.musicEnabled = false;
    GameStore.hapticsEnabled = false;

    expect(GameStore.isProfileSetupDone, isFalse);
    expect(GameStore.coins, 0);
    expect(GameStore.level, 1);
    expect(GameStore.rankTierKey, 'rank_bronze');

    GameStore.completeOnboarding(name: 'Micah', avatar: 3, flag: '🇪🇹');
    expect(GameStore.isProfileSetupDone, isTrue);
    expect(GameStore.playerName, 'Micah');
    expect(GameStore.avatarIndex, 3);

    expect(GameStore.claimDailyStreak(), 30);
    expect(GameStore.coins, 30);
    expect(GameStore.dailyClaimed, isTrue);
    expect(GameStore.claimDailyStreak(), 0);

    final localCoins = GameStore.recordMatchResult(
      won: true,
      isOnline: false,
      mode: GameMode.classic,
      aiDifficulty: AiDifficulty.medium,
      hasBots: false,
    );
    expect(localCoins, 0);

    final expertCoins = GameStore.recordMatchResult(
      won: true,
      isOnline: false,
      mode: GameMode.computer,
      aiDifficulty: AiDifficulty.expert,
      hasBots: true,
    );
    expect(expertCoins, 120);
    expect(GameStore.claimMission('hard_win'), 150);
    expect(GameStore.claimMission('hard_win'), 0);

    for (int i = 0; i < 5; i++) {
      GameStore.recordSixRolled();
    }
    for (int i = 0; i < 4; i++) {
      GameStore.recordCapture();
    }
    expect(GameStore.claimMission('roll_six'), 40);
    expect(GameStore.claimMission('capture_tokens'), 80);
    expect(GameStore.coins, 420);
  });

  test('Theme & 3D Dice Skin Shop enforces coin prices and persists ownership', () async {
    SharedPreferences.setMockInitialValues({});
    await GameStore.init();
    GameStore.sfxEnabled = false;
    GameStore.musicEnabled = false;
    GameStore.hapticsEnabled = false;

    final wood = ShopCatalog.boardThemeById('royal_wood');
    final neonDice = ShopCatalog.diceSkinById('neon_cyber');

    expect(GameStore.buyOrSelectBoardTheme(wood.id, wood.price), isFalse);
    expect(GameStore.selectedBoardTheme, 'cyber_neon');

    GameStore.coins = 2500;
    expect(GameStore.buyOrSelectBoardTheme(wood.id, wood.price), isTrue);
    expect(GameStore.coins, 1300);
    expect(GameStore.selectedBoardTheme, 'royal_wood');
    expect(GameStore.isBoardThemeOwned('royal_wood'), isTrue);

    expect(GameStore.buyOrSelectDiceSkin(neonDice.id, neonDice.price), isTrue);
    expect(GameStore.coins, 500);
    expect(GameStore.selectedDiceSkin, 'neon_cyber');

    // Switching back to an already-owned theme costs 0 coins
    expect(GameStore.buyOrSelectBoardTheme('cyber_neon', 0), isTrue);
    expect(GameStore.coins, 500);
  });

  test('Move Destination Preview tags capture/safe squares & Online timeout auto-plays', () async {
    final engine = LudoEngine(
      mode: GameMode.classic,
      variant: RuleVariant.classic,
      activePlayers: [PlayerColor.red, PlayerColor.yellow],
      bots: const {},
      customNames: const {},
      localOnlineColor: PlayerColor.red,
      hapticsEnabled: false,
    );

    // Token 0 at progress 5 -> +3 lands on safe square 8
    engine.tokens[PlayerColor.red]![0].progress = 5;
    // Token 1 at progress 7 -> +3 lands on square 10 where single Yellow sits (capture!)
    engine.tokens[PlayerColor.red]![1].progress = 7;
    engine.tokens[PlayerColor.yellow]![0].progress = 36; // (26 + 36) % 52 = 10

    engine.hasRolled = true;
    engine.diceValue = 3;

    final previews = engine.moveDestinationPreviews;
    expect(previews.length, 2);
    expect(previews.any((p) => p.isSafeOrHome), isTrue);
    expect(previews.any((p) => p.isCapture), isTrue);

    // Online timeout auto-play picks the capture move automatically
    await engine.forceAutoPlayOnTimeout();
    expect(engine.tokens[PlayerColor.yellow]![0].progress, -1);
    expect(engine.captures[PlayerColor.red], 1);
    engine.dispose();
  });
}
