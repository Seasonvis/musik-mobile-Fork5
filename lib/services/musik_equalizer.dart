import 'dart:async';
import 'dart:math' as math;

import 'package:just_audio/just_audio.dart';

class MusikEqualizerEngine {
  MusikEqualizerEngine._();

  static final instance = MusikEqualizerEngine._();

  static const frequencies = <double>[
    31,
    62,
    125,
    250,
    500,
    1000,
    2000,
    4000,
    8000,
    16000,
  ];

  final _players = <_EqualizerPlayer>[];
  bool _enabled = false;
  double _preamp = 0;
  List<double> _bands = List.filled(10, 0);

  void register({
    required AudioPlayer player,
    required AndroidEqualizer equalizer,
    required AndroidLoudnessEnhancer loudness,
  }) {
    final entry = _EqualizerPlayer(player, equalizer, loudness);
    _players.add(entry);
    unawaited(_apply(entry));
  }

  Future<void> configure({
    required bool enabled,
    required double preamp,
    required List<double> bands,
  }) async {
    _enabled = enabled;
    _preamp = preamp.clamp(-12.0, 12.0);
    _bands = List<double>.generate(
      10,
      (index) => (index < bands.length ? bands[index] : 0.0).clamp(-12.0, 12.0),
    );
    await Future.wait(_players.map(_apply));
  }

  Future<void> _apply(_EqualizerPlayer entry) async {
    try {
      await entry.equalizer.setEnabled(_enabled);
      await entry.loudness.setEnabled(_enabled && _preamp > 0);
      await entry.loudness.setTargetGain(math.max(0, _preamp));
      await entry.player.setVolume(
        _enabled && _preamp < 0 ? math.pow(10, _preamp / 20).toDouble() : 1,
      );
      if (!_enabled) return;
      unawaited(_applyBands(entry));
    } catch (_) {
      // Some Android vendors expose no equalizer for an offloaded decoder.
      // Playback must remain usable even when the optional effect is rejected.
    }
  }

  Future<void> _applyBands(_EqualizerPlayer entry) async {
    try {
      final parameters = await entry.equalizer.parameters;
      if (!_enabled) return;
      for (final band in parameters.bands) {
        final gain = _gainAt(
          band.centerFrequency,
        ).clamp(parameters.minDecibels, parameters.maxDecibels);
        await band.setGain(gain);
      }
    } catch (_) {}
  }

  double _gainAt(double frequency) {
    final f = frequency.clamp(frequencies.first, frequencies.last);
    final x = math.log(f);
    for (var i = 0; i < frequencies.length - 1; i++) {
      final a = math.log(frequencies[i]);
      final b = math.log(frequencies[i + 1]);
      if (x <= b) {
        final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
        return _bands[i] + (_bands[i + 1] - _bands[i]) * t;
      }
    }
    return _bands.last;
  }
}

class _EqualizerPlayer {
  const _EqualizerPlayer(this.player, this.equalizer, this.loudness);

  final AudioPlayer player;
  final AndroidEqualizer equalizer;
  final AndroidLoudnessEnhancer loudness;
}
