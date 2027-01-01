import 'package:flutter_test/flutter_test.dart';
import 'package:micah_ludo/data/game_store.dart';
import 'package:micah_ludo/engine/ludo_engine.dart';
import 'package:micah_ludo/online/online_service.dart';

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
    // Yellow startOffset = 26 -> (26 + 36) % 52 = 10 (non-safe square)
    final yellowToken = engine.tokens[PlayerColor.yellow]!.first..progress = 36;

    engine.hasRolled = true;
    engine.diceValue = 5; // Red moves 5 -> 10
    await engine.moveToken(redToken);

    expect(redToken.progress, 10);
    expect(yellowToken.progress, -1);
    expect(engine.captures[PlayerColor.red], 1);
    expect(engine.currentPlayer, PlayerColor.red);
    engine.dispose();
  });

  test('Safe zone prevents capture and passes turn', () async {
    final engine = LudoEngine(
      mode: GameMode.classic,
      variant: RuleVariant.classic,
      activePlayers: [PlayerColor.red, PlayerColor.yellow],
      bots: const {},
      customNames: const {},
      hapticsEnabled: false,
    );

    final redToken = engine.tokens[PlayerColor.red]!.first..progress = 5;
    // Yellow (26 + 34) % 52 = 8 (safe square)
    final yellowToken = engine.tokens[PlayerColor.yellow]!.first..progress = 34;

    engine.hasRolled = true;
    engine.diceValue = 3; // Red moves 5 -> 8
    await engine.moveToken(redToken);

    expect(redToken.progress, 8);
    expect(yellowToken.progress, 34);
    expect(engine.captures[PlayerColor.red], 0);
    expect(engine.currentPlayer, PlayerColor.yellow);
    engine.dispose();
  });

  test('Team Mode prevents teammate capture and shares control after finishing', () async {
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

    final redToken = engine.tokens[PlayerColor.red]!.first..progress = 5;
    final yellowToken = engine.tokens[PlayerColor.yellow]!.first..progress = 36;

    engine.hasRolled = true;
    engine.diceValue = 5;
    await engine.moveToken(redToken);

    expect(yellowToken.progress, 36); // ጓደኛ አይበላም

    for (final t in engine.tokens[PlayerColor.red]!) {
      t.progress = 56;
    }
    engine.currentTurnIdx = 0;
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
}
