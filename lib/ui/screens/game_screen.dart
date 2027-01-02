import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../audio/sound_manager.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../l10n/app_strings.dart';
import '../../online/auth_service.dart';
import '../../online/online_service.dart';
import '../../theme/micah_theme.dart';
import '../widgets/game_effects.dart';
import '../widgets/ludo_board.dart';
import '../widgets/neon_ui.dart';
import '../widgets/setup_dialogs.dart';

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final RuleVariant variant;
  final AiDifficulty aiDifficulty;
  final List<PlayerColor> players;
  final Set<PlayerColor> bots;
  final Map<PlayerColor, String> customNames;
  final SavedMatchSnapshot? restoreFrom;
  final VoidCallback? onFinished;

  final String? onlineRoomCode;
  final PlayerColor? localOnlineColor;
  final Map<PlayerColor, String>? onlinePlayerUids;
  final int initialStateVersion;

  const GameScreen({
    super.key,
    required this.mode,
    required this.variant,
    this.aiDifficulty = AiDifficulty.medium,
    required this.players,
    required this.bots,
    required this.customNames,
    this.restoreFrom,
    this.onFinished,
    this.onlineRoomCode,
    this.localOnlineColor,
    this.onlinePlayerUids,
    this.initialStateVersion = 0,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const int _onlineTurnSeconds = 15;

  late final LudoEngine engine;
  bool _rewardHandled = false;
  int _lastTrackedSixId = 0;
  int _lastTrackedCaptureId = 0;

  Timer? _onlineTimer;
  Timer? _turnTimer;
  int _turnRemainingSec = _onlineTurnSeconds;
  int _consecutiveTimeouts = 0;
  String _lastTurnSig = '';
  bool _autoPlayingTimeout = false;

  int _syncedVersion = 0;
  bool _pushing = false;
  bool _syncError = false;
  Map<String, dynamic>? _queuedState;

  bool get _isOnline => widget.onlineRoomCode != null && widget.localOnlineColor != null;

  @override
  void initState() {
    super.initState();
    _syncedVersion = widget.initialStateVersion;

    engine = LudoEngine(
      mode: widget.mode,
      variant: widget.variant,
      aiDifficulty: widget.aiDifficulty,
      activePlayers: widget.players,
      bots: widget.bots,
      customNames: widget.customNames,
      hapticsEnabled: GameStore.hapticsEnabled,
      localOnlineColor: widget.localOnlineColor,
      onOnlineSync: _isOnline ? _enqueueOnlinePush : null,
      restoreFrom: widget.restoreFrom,
    );
    engine.addListener(_onUpdate);

    if (_isOnline) {
      _lastTurnSig = _computeTurnSignature();
      _onlineTimer = Timer.periodic(const Duration(milliseconds: 700), (_) => _pollOnlineRoom());
      _turnTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tickOnlineTurnTimer());
    }
  }

  String _computeTurnSignature() =>
      '${engine.currentTurnIdx}_${engine.hasRolled}_${engine.sixBonusEventId}_${engine.captureEventId}';

  void _tickOnlineTurnTimer() {
    if (!_isOnline || !mounted || engine.winnerLabel != null) return;
    if (engine.isRolling || engine.isMoving) return;

    if (_turnRemainingSec > 1) {
      setState(() => _turnRemainingSec -= 1);
      if (engine.isLocalPlayersTurn && _turnRemainingSec <= 5) {
        SoundManager.instance.playTick();
        if (GameStore.hapticsEnabled) HapticFeedback.selectionClick();
      }
      return;
    }

    if (engine.isLocalPlayersTurn) {
      setState(() => _turnRemainingSec = 0);
      _handleLocalTurnTimeout();
    } else {
      setState(() => _turnRemainingSec = 0);
    }
  }

  Future<void> _handleLocalTurnTimeout() async {
    if (_autoPlayingTimeout || !mounted) return;
    _autoPlayingTimeout = true;
    _consecutiveTimeouts += 1;

    final msg = _consecutiveTimeouts >= 3
        ? S.t('afk_warning')
        : S.t('timer_timeout_auto');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );

    try {
      await engine.forceAutoPlayOnTimeout();
    } finally {
      _autoPlayingTimeout = false;
      if (mounted) {
        setState(() {
          _turnRemainingSec = _onlineTurnSeconds;
          _lastTurnSig = _computeTurnSignature();
        });
      }
    }
  }

  void _enqueueOnlinePush(Map<String, dynamic> state) {
    if (!_isOnline) return;
    _queuedState = state;
    if (!_pushing) {
      _drainPushQueue();
    }
  }

  Future<void> _drainPushQueue() async {
    if (!_isOnline || _pushing) return;
    _pushing = true;

    try {
      while (_queuedState != null && mounted) {
        final payload = _queuedState!;
        _queuedState = null;

        final expectedVer = _syncedVersion;
        final nextVer = expectedVer + 1;
        final nextTurnUid = widget.onlinePlayerUids?[engine.currentPlayer];

        bool committed = false;
        for (int attempt = 0; attempt < 2 && !committed; attempt++) {
          try {
            final confirmedVer = await OnlineService.pushGameState(
              code: widget.onlineRoomCode!,
              version: nextVer,
              expectedVersion: expectedVer,
              activeTurnUid: nextTurnUid,
              gameState: payload,
              finished: engine.winnerLabel != null,
            );
            _syncedVersion = confirmedVer;
            committed = true;
            if (_syncError && mounted) {
              setState(() => _syncError = false);
            }
          } on OnlineSyncException catch (e) {
            if (e.statusCode == 401 && attempt == 0 && GameStore.hasFirebaseAuthConfig) {
              try {
                await AuthService.refreshIdToken();
                continue;
              } catch (_) {}
            }
            if (e.isAuthOrRuleRejection) break;
            if (attempt == 0) {
              await Future.delayed(const Duration(milliseconds: 400));
            }
          } catch (_) {
            if (attempt == 0) {
              await Future.delayed(const Duration(milliseconds: 400));
            }
          }
        }

        if (!committed && mounted) {
          setState(() => _syncError = true);
          _queuedState = null;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(S.t('network_error'))),
          );
          await _pollOnlineRoom(forceResync: true);
          break;
        }
      }
    } finally {
      _pushing = false;
    }
  }

  Future<void> _pollOnlineRoom({bool forceResync = false}) async {
    if (!_isOnline || (!forceResync && _pushing) || !mounted) return;
    try {
      final room = await OnlineService.fetchRoom(widget.onlineRoomCode!);
      if (!mounted || room == null || room.gameState == null) return;
      if (forceResync || room.stateVersion > _syncedVersion) {
        _syncedVersion = room.stateVersion;
        engine.applyRemoteState(room.gameState!);
      }
      if (_syncError && mounted) {
        setState(() => _syncError = false);
      }
    } catch (_) {}
  }

  bool _didLocalPlayerWin() {
    if (_isOnline) {
      return engine.homeCount(widget.localOnlineColor!) >= engine.tokensNeededToWin;
    }
    if (widget.bots.isEmpty) return true;
    if (widget.mode == GameMode.team) {
      final humans = widget.players.where((p) => !widget.bots.contains(p)).toList();
      if (humans.isEmpty) return false;
      final h = humans.first;
      return engine.homeCount(h) >= engine.tokensNeededToWin &&
          engine.homeCount(engine.teammateOf(h)) >= engine.tokensNeededToWin;
    }
    return !widget.bots.contains(engine.currentPlayer);
  }

  void _onUpdate() {
    if (_isOnline) {
      final sig = _computeTurnSignature();
      if (sig != _lastTurnSig) {
        _lastTurnSig = sig;
        _turnRemainingSec = _onlineTurnSeconds;
        if (!_autoPlayingTimeout && engine.isLocalPlayersTurn) {
          _consecutiveTimeouts = 0;
        }
      }
    }

    if (engine.sixBonusEventId < _lastTrackedSixId) {
      _lastTrackedSixId = engine.sixBonusEventId;
    } else if (engine.sixBonusEventId > _lastTrackedSixId) {
      final delta = engine.sixBonusEventId - _lastTrackedSixId;
      _lastTrackedSixId = engine.sixBonusEventId;
      if (!engine.isCurrentPlayerBot && engine.isLocalPlayersTurn) {
        for (int i = 0; i < delta; i++) {
          GameStore.recordSixRolled();
        }
      }
    }

    if (engine.captureEventId < _lastTrackedCaptureId) {
      _lastTrackedCaptureId = engine.captureEventId;
    } else if (engine.captureEventId > _lastTrackedCaptureId) {
      final delta = engine.captureEventId - _lastTrackedCaptureId;
      _lastTrackedCaptureId = engine.captureEventId;
      if (!engine.isCurrentPlayerBot && engine.isLocalPlayersTurn) {
        for (int i = 0; i < delta; i++) {
          GameStore.recordCapture();
        }
      }
    }

    if (engine.winnerLabel != null && !_rewardHandled) {
      _rewardHandled = true;
      final won = _didLocalPlayerWin();
      final earned = GameStore.recordMatchResult(
        won: won,
        isOnline: _isOnline,
        mode: widget.mode,
        aiDifficulty: widget.aiDifficulty,
        hasBots: widget.bots.isNotEmpty,
      );
      widget.onFinished?.call();
      if (GameStore.hapticsEnabled) HapticFeedback.heavyImpact();

      if (mounted) {
        if (earned > 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('+$earned ${S.t('coins_added')}')),
          );
        } else if (!_isOnline && widget.bots.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(S.t('no_coins_local'))),
          );
        }
      }
    }
  }

  void _resetLocalMatch() {
    _rewardHandled = false;
    _lastTrackedSixId = 0;
    _lastTrackedCaptureId = 0;
    engine.resetGame();
  }

  @override
  void dispose() {
    _onlineTimer?.cancel();
    _turnTimer?.cancel();
    if (!_isOnline && engine.winnerLabel == null) {
      GameStore.savedMatch = engine.exportSnapshot();
    }
    engine.removeListener(_onUpdate);
    engine.dispose();
    super.dispose();
  }

  String get _aiBadgeText {
    return switch (widget.aiDifficulty) {
      AiDifficulty.beginner => 'AI: ${S.t('ai_beginner').toUpperCase()}',
      AiDifficulty.medium => 'AI: ${S.t('ai_medium').toUpperCase()}',
      AiDifficulty.expert => 'AI: ${S.t('ai_expert').toUpperCase()}',
    };
  }

  void _showRankingDialog() {
    final ranked = engine.rankedPlayers;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MicahColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: MicahColors.electricCyan, width: 1.5),
        ),
        title: Row(
          children: [
            const Icon(Icons.emoji_events_rounded, color: MicahColors.royalGold),
            const SizedBox(width: 8),
            Text(
              S.t('current_ranking'),
              style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w900),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < ranked.length; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 7),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: MicahColors.midnightNavy,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: engine.colorValue(ranked[i]).withAlpha(130)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 13,
                      backgroundColor: engine.colorValue(ranked[i]),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        engine.playerName(ranked[i]),
                        style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text(
                      '🏠 ${engine.homeCount(ranked[i])}/${engine.tokensNeededToWin}  ⚔ ${engine.captures[ranked[i]] ?? 0}',
                      style: const TextStyle(color: MicahColors.neonLime, fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              S.t('close'),
              style: const TextStyle(color: MicahColors.electricCyan, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = MicahLayout.isCompact(context);

    return Scaffold(
      body: NeonArenaBackground(
        rayCenterY: 0.48,
        showSideLimeAccents: true,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: engine,
            builder: (context, _) {
              final turnColor = engine.colorValue(engine.currentPlayer);
              return Stack(
                children: [
                  Column(
                    children: [
                      // 1. Glossy Neon Top Status & AI/LIVE Badge Bar
                      Padding(
                        padding: EdgeInsets.fromLTRB(12, compact ? 4 : 8, 12, 4),
                        child: SizedBox(
                          height: 42,
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 42,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Color(0xFF123675), Color(0xFF071636)],
                                    ),
                                    borderRadius: BorderRadius.circular(21),
                                    border: Border.all(
                                      color: _syncError
                                          ? MicahColors.ludoRed
                                          : MicahColors.electricCyan.withAlpha(190),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: (_syncError ? MicahColors.ludoRed : MicahColors.electricCyan)
                                            .withAlpha(75),
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 11,
                                        height: 11,
                                        decoration: BoxDecoration(
                                          color: _syncError ? MicahColors.ludoRed : turnColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: (_syncError ? MicahColors.ludoRed : turnColor)
                                                  .withAlpha(180),
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Text(
                                          engine.statusMessage,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: MicahColors.iceWhite,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                      if (engine.isAssistingTeammate) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: MicahColors.neonLime.withAlpha(35),
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(color: MicahColors.neonLime, width: 1.1),
                                          ),
                                          child: Text(
                                            S.t('assist_badge'),
                                            style: const TextStyle(
                                              color: MicahColors.neonLime,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              if (_isOnline) ...[
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () {
                                    Clipboard.setData(ClipboardData(text: widget.onlineRoomCode!));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(S.t('code_copied'))),
                                    );
                                  },
                                  child: Container(
                                    height: 42,
                                    padding: const EdgeInsets.symmetric(horizontal: 11),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [Color(0xFF143C7D), Color(0xFF071636)],
                                      ),
                                      borderRadius: BorderRadius.circular(21),
                                      border: Border.all(
                                        color: _syncError ? MicahColors.ludoRed : MicahColors.neonLime,
                                        width: 1.4,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: (_syncError ? MicahColors.ludoRed : MicahColors.neonLime)
                                              .withAlpha(70),
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.wifi_tethering_rounded,
                                          color: _syncError ? MicahColors.ludoRed : MicahColors.neonLime,
                                          size: 15,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          '#${widget.onlineRoomCode}',
                                          style: TextStyle(
                                            color: _syncError ? MicahColors.ludoRed : MicahColors.neonLime,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ] else if (widget.bots.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  height: 42,
                                  padding: const EdgeInsets.symmetric(horizontal: 11),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Color(0xFF143C7D), Color(0xFF071636)],
                                    ),
                                    borderRadius: BorderRadius.circular(21),
                                    border: Border.all(color: MicahColors.electricCyan, width: 1.4),
                                    boxShadow: [
                                      BoxShadow(
                                        color: MicahColors.electricCyan.withAlpha(65),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.smart_toy_rounded, color: MicahColors.electricCyan, size: 16),
                                      const SizedBox(width: 5),
                                      Text(
                                        _aiBadgeText,
                                        style: const TextStyle(
                                          color: MicahColors.neonLime,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      const Spacer(),

                      // 2. Fixed-Height Top Corner Docks
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: SizedBox(
                          height: 60,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _cornerPlayerDock(PlayerColor.red, isRightSide: false),
                              _cornerPlayerDock(PlayerColor.green, isRightSide: true),
                            ],
                          ),
                        ),
                      ),

                      // 3. Rock-Solid Board + Themes + Move Preview + 3D Pawns
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              LudoBoardWidget(engine: engine),
                              SixBonusOverlay(
                                eventId: engine.sixBonusEventId,
                                accent: engine.lastSixColor ?? MicahColors.neonLime,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 4. Fixed-Height Bottom Corner Docks
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: SizedBox(
                          height: 60,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _cornerPlayerDock(PlayerColor.blue, isRightSide: false),
                              _cornerPlayerDock(PlayerColor.yellow, isRightSide: true),
                            ],
                          ),
                        ),
                      ),

                      const Spacer(),

                      // 5. Glossy Neon Bottom Control Bar
                      Padding(
                        padding: EdgeInsets.fromLTRB(12, 4, 12, compact ? 8 : 12),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: _showRankingDialog,
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                height: 44,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [Color(0xFF15428A), Color(0xFF081C44)],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: MicahColors.electricCyan, width: 1.4),
                                  boxShadow: [
                                    BoxShadow(
                                      color: MicahColors.electricCyan.withAlpha(70),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.emoji_events_rounded, color: MicahColors.royalGold, size: 19),
                                    const SizedBox(width: 6),
                                    Text(
                                      S.t('ranking_short'),
                                      style: const TextStyle(
                                        color: MicahColors.iceWhite,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _iconBtn(Icons.help_outline_rounded, () => showLudoRulesDialog(context)),
                            const SizedBox(width: 8),
                            _iconBtn(
                              GameStore.sfxEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                              () {
                                setState(() {
                                  GameStore.sfxEnabled = !GameStore.sfxEnabled;
                                  GameStore.musicEnabled = GameStore.sfxEnabled;
                                });
                                GameStore.save();
                                SoundManager.instance.syncMusic();
                              },
                            ),
                            const Spacer(),
                            if (!_isOnline) ...[
                              _iconBtn(Icons.refresh_rounded, _resetLocalMatch),
                              const SizedBox(width: 8),
                            ],
                            _iconBtn(Icons.arrow_back_rounded, () {
                              widget.onFinished?.call();
                              Navigator.pop(context);
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // 6. Winner Celebration Overlay
                  if (engine.winnerLabel != null)
                    WinnerCelebrationOverlay(
                      winnerText: engine.winnerLabel!,
                      onPlayAgain: _resetLocalMatch,
                      onHome: () {
                        widget.onFinished?.call();
                        Navigator.pop(context);
                      },
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF15428A), Color(0xFF081C44)],
          ),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: MicahColors.electricCyan.withAlpha(185), width: 1.4),
          boxShadow: [
            BoxShadow(color: MicahColors.electricCyan.withAlpha(65), blurRadius: 9),
          ],
        ),
        child: Icon(icon, color: MicahColors.electricCyan, size: 22),
      ),
    );
  }

  Widget _cornerPlayerDock(PlayerColor color, {required bool isRightSide}) {
    if (!engine.activePlayers.contains(color)) {
      return const SizedBox(width: 132, height: 60);
    }

    final isTurn = engine.currentPlayer == color && engine.winnerLabel == null;
    final isAssisting = engine.isPlayerAssisting(color);
    final canRoll = isTurn &&
        engine.isLocalPlayersTurn &&
        !engine.hasRolled &&
        !engine.isRolling &&
        !engine.isMoving &&
        !engine.isCurrentPlayerBot;
    final cVal = engine.colorValue(color);
    final team = engine.teamTag(color);

    final rawAvatar = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isAssisting
              ? [MicahColors.electricCyan.withAlpha(90), const Color(0xFF071B3E)]
              : [cVal.withAlpha(105), const Color(0xFF071636)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (_isOnline && isTurn)
              ? Colors.transparent
              : (isTurn
                  ? MicahColors.neonLime
                  : (isAssisting ? MicahColors.electricCyan : cVal.withAlpha(200))),
          width: isTurn ? 1.9 : 1.3,
        ),
        boxShadow: isTurn && !_isOnline
            ? [BoxShadow(color: MicahColors.neonLime.withAlpha(85), blurRadius: 10)]
            : [BoxShadow(color: cVal.withAlpha(55), blurRadius: 8)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isAssisting
                ? Icons.people_alt_rounded
                : (engine.bots.contains(color) ? Icons.smart_toy_rounded : Icons.person_rounded),
            color: isAssisting ? MicahColors.neonLime : Colors.white,
            size: 18,
          ),
          Text(
            isAssisting
                ? S.t('assist_badge')
                : (team.isNotEmpty ? team.replaceAll('TEAM ', 'T') : '⚔${engine.captures[color] ?? 0}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isAssisting ? MicahColors.neonLime : MicahColors.royalGold,
              fontSize: isAssisting ? 8.5 : 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );

    final Widget avatarBox = (_isOnline && isTurn)
        ? OnlineTurnTimerRing(
            remainingSeconds: _turnRemainingSec,
            maxSeconds: _onlineTurnSeconds,
            child: rawAvatar,
          )
        : rawAvatar;

    final diceBox = AnimatedRollingDice(
      value: engine.diceValue,
      isTurn: isTurn,
      isRolling: isTurn && engine.isRolling,
      canRoll: canRoll,
      onTap: () {
        _consecutiveTimeouts = 0;
        if (GameStore.hapticsEnabled) HapticFeedback.mediumImpact();
        engine.rollDice();
      },
    );

    final turnArrow = SizedBox(
      width: 22,
      height: 22,
      child: canRoll
          ? Icon(
              isRightSide ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
              color: MicahColors.neonLime,
              size: 22,
            )
          : null,
    );

    return SizedBox(
      height: 60,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: isRightSide
            ? [turnArrow, const SizedBox(width: 4), diceBox, const SizedBox(width: 6), avatarBox]
            : [avatarBox, const SizedBox(width: 6), diceBox, const SizedBox(width: 4), turnArrow],
      ),
    );
  }
}
