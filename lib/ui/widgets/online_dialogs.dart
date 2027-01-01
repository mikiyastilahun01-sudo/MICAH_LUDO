import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/game_store.dart';
import '../../engine/ludo_engine.dart';
import '../../l10n/app_strings.dart';
import '../../online/online_service.dart';
import '../../theme/micah_theme.dart';
import '../screens/game_screen.dart';
import 'setup_dialogs.dart';

void showOnlineMultiplayerDialog(
  BuildContext context, {
  required VoidCallback onStateChanged,
}) {
  showDialog(
    context: context,
    builder: (ctx) => _OnlineMenuDialog(onStateChanged: onStateChanged),
  );
}

class _OnlineMenuDialog extends StatefulWidget {
  final VoidCallback onStateChanged;
  const _OnlineMenuDialog({required this.onStateChanged});

  @override
  State<_OnlineMenuDialog> createState() => _OnlineMenuDialogState();
}

class _OnlineMenuDialogState extends State<_OnlineMenuDialog> {
  final TextEditingController _codeCtrl = TextEditingController();
  RuleVariant _variant = RuleVariant.classic;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  void _openServerConfig() {
    final urlCtrl = TextEditingController(text: GameStore.onlineDbUrl);
    final apiKeyCtrl = TextEditingController(text: GameStore.firebaseWebApiKey);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MicahColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: MicahColors.cyanHairline),
        ),
        title: Text(
          S.t('server_config'),
          style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: urlCtrl,
                style: const TextStyle(color: MicahColors.iceWhite, fontSize: 12.5),
                decoration: InputDecoration(
                  labelText: 'Database URL',
                  labelStyle: const TextStyle(color: MicahColors.steelGray, fontSize: 12),
                  hintText: S.t('server_url_hint'),
                  hintStyle: TextStyle(color: MicahColors.steelGray.withAlpha(140), fontSize: 11.5),
                  filled: true,
                  fillColor: MicahColors.midnightNavy,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: apiKeyCtrl,
                style: const TextStyle(color: MicahColors.iceWhite, fontSize: 12.5),
                decoration: InputDecoration(
                  labelText: 'Firebase Web API Key (Auth)',
                  labelStyle: const TextStyle(color: MicahColors.steelGray, fontSize: 12),
                  hintText: 'AIzaSy...',
                  hintStyle: TextStyle(color: MicahColors.steelGray.withAlpha(140), fontSize: 11.5),
                  filled: true,
                  fillColor: MicahColors.midnightNavy,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(S.t('cancel'), style: const TextStyle(color: MicahColors.steelGray)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: MicahColors.neonLime,
              foregroundColor: MicahColors.midnightNavy,
            ),
            onPressed: () {
              GameStore.setOnlineDbUrl(urlCtrl.text);
              GameStore.setFirebaseWebApiKey(apiKeyCtrl.text);
              Navigator.pop(ctx);
              setState(() => _error = null);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.t('server_saved'))));
            },
            child: Text(S.t('save'), style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCreate() async {
    if (!GameStore.isOnlineConfigured) {
      _openServerConfig();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final room = await OnlineService.createRoom(variant: _variant);
      if (!mounted) return;
      Navigator.pop(context);
      _openLobby(room, PlayerColor.blue);
    } catch (_) {
      if (mounted) setState(() => _error = S.t('network_error'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleJoin() async {
    if (!GameStore.isOnlineConfigured) {
      _openServerConfig();
      return;
    }
    final code = _codeCtrl.text.trim();
    if (code.length < 4) {
      setState(() => _error = S.t('enter_code'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final joined = await OnlineService.joinRoom(code);
      if (!mounted) return;
      Navigator.pop(context);
      _openLobby(joined.room, joined.assignedColor);
    } on StateError catch (e) {
      if (mounted) {
        setState(() => _error = e.message == 'ROOM_FULL' ? S.t('room_full') : S.t('room_not_found'));
      }
    } catch (_) {
      if (mounted) setState(() => _error = S.t('network_error'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openLobby(OnlineRoom room, PlayerColor myColor) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _OnlineLobbyDialog(
        initialRoom: room,
        myColor: myColor,
        onStateChanged: widget.onStateChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final configured = GameStore.isOnlineConfigured;
    final authReady = GameStore.hasFirebaseAuthConfig;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: MicahColors.surfaceCard(borderColor: MicahColors.cyanHairline, radius: 22, softGlow: true),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.wifi_tethering_rounded, color: MicahColors.electricCyan, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      S.t('online_title'),
                      style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800, fontSize: 17),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: MicahColors.steelGray, size: 21),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              // Server + Auth Status Pill
              InkWell(
                onTap: _openServerConfig,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: MicahColors.midnightNavy,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (configured && authReady)
                          ? MicahColors.neonLime.withAlpha(140)
                          : MicahColors.royalGold.withAlpha(140),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        (configured && authReady) ? Icons.verified_user_rounded : Icons.cloud_off_rounded,
                        color: (configured && authReady) ? MicahColors.neonLime : MicahColors.royalGold,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          configured
                              ? (authReady ? '${S.t('server_connected')} • Auth Ready' : S.t('server_connected'))
                              : S.t('server_missing'),
                          style: TextStyle(
                            color: (configured && authReady) ? MicahColors.neonLime : MicahColors.royalGold,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.edit_rounded, color: MicahColors.steelGray, size: 16),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Classic / Quick Toggle
              Row(
                children: [
                  Expanded(
                    child: _chip(S.t('classic_mode'), _variant == RuleVariant.classic, () {
                      setState(() => _variant = RuleVariant.classic);
                    }),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _chip('${S.t('quick_mode')} ⚡', _variant == RuleVariant.quick, () {
                      setState(() => _variant = RuleVariant.quick);
                    }),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Create Room Button
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: MicahColors.neonLime,
                  foregroundColor: MicahColors.midnightNavy,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _busy ? null : _handleCreate,
                icon: _busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.add_circle_outline_rounded),
                label: Text(S.t('create_room'), style: const TextStyle(fontWeight: FontWeight.w900)),
              ),

              const SizedBox(height: 14),

              // Join Room Input + Button
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: TextField(
                        controller: _codeCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        style: const TextStyle(
                          color: MicahColors.iceWhite,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: S.t('enter_code'),
                          hintStyle: const TextStyle(color: MicahColors.steelGray, fontSize: 12, letterSpacing: 0),
                          filled: true,
                          fillColor: MicahColors.midnightNavy,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 46,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: MicahColors.electricBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _busy ? null : _handleJoin,
                      child: Text(S.t('join_room'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),

              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: MicahColors.ludoRed, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],

              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  showChooseGameModeDialog(
                    context,
                    baseMode: GameMode.classic,
                    onStateChanged: widget.onStateChanged,
                  );
                },
                child: Text(
                  S.t('pass_play_fallback'),
                  style: const TextStyle(color: MicahColors.electricCyan, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? MicahColors.electricBlue.withAlpha(70) : MicahColors.midnightNavy,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? MicahColors.electricCyan : MicahColors.subtleBorder),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: active ? MicahColors.iceWhite : MicahColors.steelGray,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _OnlineLobbyDialog extends StatefulWidget {
  final OnlineRoom initialRoom;
  final PlayerColor myColor;
  final VoidCallback onStateChanged;

  const _OnlineLobbyDialog({
    required this.initialRoom,
    required this.myColor,
    required this.onStateChanged,
  });

  @override
  State<_OnlineLobbyDialog> createState() => _OnlineLobbyDialogState();
}

class _OnlineLobbyDialogState extends State<_OnlineLobbyDialog> {
  late OnlineRoom _room;
  Timer? _timer;
  bool _launched = false;

  bool get _isHost => _room.hostId == GameStore.effectiveUserId;

  @override
  void initState() {
    super.initState();
    _room = widget.initialRoom;
    _timer = Timer.periodic(const Duration(milliseconds: 1100), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    try {
      final latest = await OnlineService.fetchRoom(_room.code);
      if (!mounted || latest == null) return;
      setState(() => _room = latest);
      if (latest.status == 'playing' && !_launched) {
        _launchMatch(latest);
      }
    } catch (_) {}
  }

  void _launchMatch(OnlineRoom room) {
    _launched = true;
    _timer?.cancel();
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          mode: GameMode.classic,
          variant: room.variant,
          players: room.orderedColors,
          bots: const {},
          customNames: room.nameMap,
          onlineRoomCode: room.code,
          localOnlineColor: widget.myColor,
          onlinePlayerUids: room.uidMap,
          initialStateVersion: room.stateVersion,
          onFinished: widget.onStateChanged,
        ),
      ),
    );
  }

  Color _colorVal(PlayerColor c) => switch (c) {
        PlayerColor.red => MicahColors.ludoRed,
        PlayerColor.green => MicahColors.ludoGreen,
        PlayerColor.yellow => MicahColors.ludoYellow,
        PlayerColor.blue => MicahColors.ludoBlue,
      };

   @override
  Widget build(BuildContext context) {
    final configured = GameStore.isOnlineConfigured;
    final authReady = GameStore.hasFirebaseAuthConfig;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: MicahColors.surfaceCard(borderColor: MicahColors.cyanHairline, radius: 22, softGlow: true),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.wifi_tethering_rounded, color: MicahColors.electricCyan, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      S.t('online_title'),
                      style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w800, fontSize: 17),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: MicahColors.steelGray, size: 21),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              // Server + Auth Status Pill
              InkWell(
                onTap: _openServerConfig,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: MicahColors.midnightNavy,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (configured && authReady)
                          ? MicahColors.neonLime.withAlpha(140)
                          : MicahColors.royalGold.withAlpha(140),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        (configured && authReady) ? Icons.verified_user_rounded : Icons.cloud_off_rounded,
                        color: (configured && authReady) ? MicahColors.neonLime : MicahColors.royalGold,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          configured
                              ? (authReady ? '${S.t('server_connected')} • Auth Ready' : S.t('server_connected'))
                              : S.t('server_missing'),
                          style: TextStyle(
                            color: (configured && authReady) ? MicahColors.neonLime : MicahColors.royalGold,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.edit_rounded, color: MicahColors.steelGray, size: 16),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Classic / Quick Toggle
              Row(
                children: [
                  Expanded(
                    child: _chip(S.t('classic_mode'), _variant == RuleVariant.classic, () {
                      setState(() => _variant = RuleVariant.classic);
                    }),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _chip('${S.t('quick_mode')} ⚡', _variant == RuleVariant.quick, () {
                      setState(() => _variant = RuleVariant.quick);
                    }),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Create Room Button
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: MicahColors.neonLime,
                  foregroundColor: MicahColors.midnightNavy,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _busy ? null : _handleCreate,
                icon: _busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.add_circle_outline_rounded),
                label: Text(S.t('create_room'), style: const TextStyle(fontWeight: FontWeight.w900)),
              ),

              const SizedBox(height: 14),

              // Join Room Input + Button
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: TextField(
                        controller: _codeCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        style: const TextStyle(
                          color: MicahColors.iceWhite,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: S.t('enter_code'),
                          hintStyle: const TextStyle(color: MicahColors.steelGray, fontSize: 12, letterSpacing: 0),
                          filled: true,
                          fillColor: MicahColors.midnightNavy,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 46,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: MicahColors.electricBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _busy ? null : _handleJoin,
                      child: Text(S.t('join_room'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),

              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: MicahColors.ludoRed, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],

              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  showChooseGameModeDialog(
                    context,
                    baseMode: GameMode.classic,
                    onStateChanged: widget.onStateChanged,
                  );
                },
                child: Text(
                  S.t('pass_play_fallback'),
                  style: const TextStyle(color: MicahColors.electricCyan, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _chip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? MicahColors.electricBlue.withAlpha(70) : MicahColors.midnightNavy,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? MicahColors.electricCyan : MicahColors.subtleBorder),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: active ? MicahColors.iceWhite : MicahColors.steelGray,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _OnlineLobbyDialog extends StatefulWidget {
  final OnlineRoom initialRoom;
  final PlayerColor myColor;
  final VoidCallback onStateChanged;

  const _OnlineLobbyDialog({
    required this.initialRoom,
    required this.myColor,
    required this.onStateChanged,
  });

  @override
  State<_OnlineLobbyDialog> createState() => _OnlineLobbyDialogState();
}

class _OnlineLobbyDialogState extends State<_OnlineLobbyDialog> {
  late OnlineRoom _room;
  Timer? _timer;
  bool _launched = false;

  bool get _isHost => _room.hostId == GameStore.effectiveUserId;

  @override
  void initState() {
    super.initState();
    _room = widget.initialRoom;
    _timer = Timer.periodic(const Duration(milliseconds: 1100), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    try {
      final latest = await OnlineService.fetchRoom(_room.code);
      if (!mounted || latest == null) return;
      setState(() => _room = latest);
      if (latest.status == 'playing' && !_launched) {
        _launchMatch(latest);
      }
    } catch (_) {}
  }

  void _launchMatch(OnlineRoom room) {
    _launched = true;
    _timer?.cancel();
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(
          mode: GameMode.classic,
          variant: room.variant,
          players: room.orderedColors,
          bots: const {},
          customNames: room.nameMap,
          onlineRoomCode: room.code,
          localOnlineColor: widget.myColor,
          onlinePlayerUids: room.uidMap,
          initialStateVersion: room.stateVersion,
          onFinished: widget.onStateChanged,
        ),
      ),
    );
  }

  Color _colorVal(PlayerColor c) => switch (c) {
        PlayerColor.red => MicahColors.ludoRed,
        PlayerColor.green => MicahColors.ludoGreen,
        PlayerColor.yellow => MicahColors.ludoYellow,
        PlayerColor.blue => MicahColors.ludoBlue,
      };

  @override
  Widget build(BuildContext context) {
    final ordered = _room.orderedColors;
    final canStart = _isHost && ordered.length >= 2;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: MicahColors.surfaceCard(borderColor: MicahColors.cyanHairline, radius: 22, softGlow: true),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              S.t('lobby_title'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: MicahColors.iceWhite, fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: MicahColors.midnightNavy,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MicahColors.cyanHairline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.t('room_code_label'),
                            style: const TextStyle(color: MicahColors.steelGray, fontSize: 11)),
                        Text(
                          _room.code,
                          style: const TextStyle(
                            color: MicahColors.neonLime,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _room.code));
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.t('code_copied'))));
                    },
                    icon: const Icon(Icons.copy_rounded, size: 17, color: MicahColors.electricCyan),
                    label: Text(S.t('copy_code'), style: const TextStyle(color: MicahColors.electricCyan)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '${S.t('players_joined')} (${ordered.length}/4)',
              style: const TextStyle(color: MicahColors.steelGray, fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            for (final c in ordered)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: MicahColors.midnightNavy,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(color: _colorVal(c), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _room.players[c]!.name,
                        style: const TextStyle(color: MicahColors.iceWhite, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (_room.players[c]!.id == _room.hostId)
                      const Text('HOST', style: TextStyle(color: MicahColors.royalGold, fontSize: 10.5, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(
              _isHost
                  ? (ordered.length < 2 ? S.t('need_two_players') : '')
                  : S.t('waiting_host'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: MicahColors.steelGray, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(color: MicahColors.subtleBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(S.t('leave_room'), style: const TextStyle(color: MicahColors.iceWhite)),
                  ),
                ),
                if (_isHost) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: MicahColors.neonLime,
                        foregroundColor: MicahColors.midnightNavy,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: canStart
                          ? () async {
                              final firstColor = _room.orderedColors.first;
                              final firstUid = _room.players[firstColor]?.id;
                              await OnlineService.startRoom(_room.code, firstTurnUid: firstUid);
                              if (mounted && !_launched) _launchMatch(_room);
                            }
                          : null,
                      child: Text(S.t('start_match'), style: const TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
