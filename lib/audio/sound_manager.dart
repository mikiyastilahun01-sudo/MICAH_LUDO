import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import '../data/game_store.dart';

class SoundManager {
  SoundManager._();
  static final SoundManager instance = SoundManager._();

  final List<AudioPlayer> _sfxPool = List.generate(3, (_) => AudioPlayer());
  final AudioPlayer _bgmPlayer = AudioPlayer();
  int _poolIdx = 0;
  bool _bgmPlaying = false;

  Uint8List? _diceWav;
  Uint8List? _stepWav;
  Uint8List? _captureWav;
  Uint8List? _sixWav;
  Uint8List? _homeWav;
  Uint8List? _winWav;
  Uint8List? _bgmWav;

  Future<void> _playSfx(Uint8List bytes, {double volume = 0.75}) async {
    if (!GameStore.sfxEnabled) return;
    try {
      final player = _sfxPool[_poolIdx % _sfxPool.length];
      _poolIdx++;
      await player.stop();
      await player.setVolume(volume);
      await player.play(BytesSource(bytes));
    } catch (_) {}
  }

  Future<void> playDiceRoll() async {
    _diceWav ??= _buildDiceRattleWav();
    await _playSfx(_diceWav!, volume: 0.7);
  }

  Future<void> playStep() async {
    _stepWav ??= _buildToneWav([520, 680], 0.055, wave: 'sine', decay: 7.0);
    await _playSfx(_stepWav!, volume: 0.55);
  }

  Future<void> playCapture() async {
    _captureWav ??= _buildCaptureWav();
    await _playSfx(_captureWav!, volume: 0.85);
  }

  Future<void> playSixBonus() async {
    _sixWav ??= _buildChordArpWav([523.25, 659.25, 783.99, 1046.5], 0.075);
    await _playSfx(_sixWav!, volume: 0.75);
  }

  Future<void> playHome() async {
    _homeWav ??= _buildChordArpWav([587.33, 880.0, 1174.66], 0.09);
    await _playSfx(_homeWav!, volume: 0.8);
  }

  Future<void> playWin() async {
    _winWav ??= _buildChordArpWav([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.12);
    await _playSfx(_winWav!, volume: 0.85);
  }

  Future<void> syncMusic() async {
    try {
      if (GameStore.musicEnabled) {
        if (_bgmPlaying) return;
        _bgmWav ??= _buildAmbientBgmWav();
        await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
        await _bgmPlayer.setVolume(0.18);
        await _bgmPlayer.play(BytesSource(_bgmWav!));
        _bgmPlaying = true;
      } else {
        if (!_bgmPlaying) return;
        await _bgmPlayer.stop();
        _bgmPlaying = false;
      }
    } catch (_) {}
  }

  // === PCM WAV Generators (Zero External Assets Needed) ===

  Uint8List _encodeWav(List<int> samples, {int sampleRate = 22050}) {
    final dataSize = samples.length * 2;
    final buffer = ByteData(44 + dataSize);

    void writeStr(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        buffer.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeStr(0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    writeStr(8, 'WAVE');
    writeStr(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little);
    buffer.setUint16(20, 1, Endian.little); // PCM
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);
    writeStr(36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (int i = 0; i < samples.length; i++) {
      buffer.setInt16(44 + i * 2, samples[i].clamp(-32767, 32767), Endian.little);
    }
    return buffer.buffer.asUint8List();
  }

  Uint8List _buildToneWav(
    List<double> freqs,
    double durSec, {
    String wave = 'sine',
    double decay = 4.0,
  }) {
    const sr = 22050;
    final total = (sr * durSec).toInt();
    final samples = List<int>.filled(total, 0);
    for (int i = 0; i < total; i++) {
      final t = i / sr;
      final env = exp(-decay * (t / durSec));
      final f = freqs.length == 1
          ? freqs.first
          : freqs.first + (freqs.last - freqs.first) * (t / durSec);
      double v = sin(2 * pi * f * t);
      if (wave == 'tri') v = (2 / pi) * asin(v);
      samples[i] = (v * env * 22000).toInt();
    }
    return _encodeWav(samples, sampleRate: sr);
  }

  Uint8List _buildDiceRattleWav() {
    const sr = 22050;
    const dur = 0.28;
    final total = (sr * dur).toInt();
    final rng = Random(42);
    final samples = List<int>.filled(total, 0);
    const hits = [0.01, 0.06, 0.12, 0.18, 0.23];
    for (int i = 0; i < total; i++) {
      final t = i / sr;
      double sum = 0;
      for (final h in hits) {
        final dt = t - h;
        if (dt >= 0 && dt < 0.035) {
          final env = exp(-dt * 95);
          final click = sin(2 * pi * (380 + h * 900) * dt) * 0.65 +
              (rng.nextDouble() * 2 - 1) * 0.35;
          sum += click * env;
        }
      }
      samples[i] = (sum * 21000).toInt();
    }
    return _encodeWav(samples, sampleRate: sr);
  }

  Uint8List _buildCaptureWav() {
    const sr = 22050;
    const dur = 0.32;
    final total = (sr * dur).toInt();
    final samples = List<int>.filled(total, 0);
    for (int i = 0; i < total; i++) {
      final t = i / sr;
      final p = t / dur;
      final freq = 760 * exp(-2.4 * p) + 110;
      final env = exp(-4.5 * p);
      final v = sin(2 * pi * freq * t) * 0.7 + sin(2 * pi * (freq * 1.5) * t) * 0.3;
      samples[i] = (v * env * 25000).toInt();
    }
    return _encodeWav(samples, sampleRate: sr);
  }

  Uint8List _buildChordArpWav(List<double> notes, double noteDur) {
    const sr = 22050;
    final totalDur = notes.length * noteDur + 0.18;
    final total = (sr * totalDur).toInt();
    final samples = List<int>.filled(total, 0);
    for (int i = 0; i < total; i++) {
      final t = i / sr;
      double sum = 0;
      for (int n = 0; n < notes.length; n++) {
        final dt = t - n * noteDur;
        if (dt >= 0 && dt < 0.28) {
          final env = exp(-dt * 9.5) * min(1.0, dt * 80);
          sum += sin(2 * pi * notes[n] * dt) * env * 0.55;
        }
      }
      samples[i] = (sum * 22000).toInt();
    }
    return _encodeWav(samples, sampleRate: sr);
  }

  Uint8List _buildAmbientBgmWav() {
    // ለስላሳ 6.4 ሰከንድ Dark Gaming Ambient Loop
    const sr = 22050;
    const dur = 6.4;
    final total = (sr * dur).toInt();
    final samples = List<int>.filled(total, 0);
    const progression = [
      [130.81, 196.00, 261.63, 329.63], // Cmaj
      [110.00, 164.81, 220.00, 261.63], // Am
      [174.61, 220.00, 261.63, 349.23], // Fmaj
      [146.83, 196.00, 246.94, 293.66], // G
    ];
    for (int i = 0; i < total; i++) {
      final t = i / sr;
      final bar = ((t / 1.6).floor()) % progression.length;
      final barT = t % 1.6;
      final chord = progression[bar];
      final padEnv = sin(pi * (barT / 1.6)).clamp(0.0, 1.0);
      double v = 0;
      for (final f in chord) {
        v += sin(2 * pi * f * t) * 0.16 * (0.45 + 0.55 * padEnv);
      }
      // ረጋ ያለ pulse arp
      final stepIdx = ((barT / 0.4).floor()) % chord.length;
      final stepT = barT % 0.4;
      final pluck = sin(2 * pi * (chord[stepIdx] * 2) * t) * exp(-stepT * 7.5) * 0.22;
      samples[i] = ((v + pluck) * 14000).toInt();
    }
    return _encodeWav(samples, sampleRate: sr);
  }
}
