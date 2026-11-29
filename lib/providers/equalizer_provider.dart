import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/musik_equalizer.dart';
import 'providers.dart';

class EqualizerState {
  const EqualizerState({
    this.ready = false,
    this.enabled = false,
    this.preamp = 0,
    this.bands = const [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    this.preset = 'Ровный',
  });

  final bool ready;
  final bool enabled;
  final double preamp;
  final List<double> bands;
  final String preset;

  EqualizerState copyWith({
    bool? ready,
    bool? enabled,
    double? preamp,
    List<double>? bands,
    String? preset,
  }) => EqualizerState(
    ready: ready ?? this.ready,
    enabled: enabled ?? this.enabled,
    preamp: preamp ?? this.preamp,
    bands: bands ?? this.bands,
    preset: preset ?? this.preset,
  );
}

const equalizerPresets = <String, List<double>>{
  'Ровный': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
  'Больше баса': [6, 5, 4, 2, 0, -1, -1, 0, 1, 2],
  'Вокал': [-2, -1, 0, 2, 4, 5, 4, 2, 0, -1],
  'Электроника': [5, 4, 1, 0, -2, 2, 1, 3, 5, 6],
  'Рок': [4, 3, 1, -1, -2, 1, 3, 4, 4, 3],
  'Ночь': [2, 2, 1, 0, -1, -1, 0, 1, 1, 1],
};

class EqualizerController extends Notifier<EqualizerState> {
  @override
  EqualizerState build() {
    Future.microtask(_load);
    return const EqualizerState();
  }

  Future<void> _load() async {
    final settings = await ref.read(settingsRepositoryProvider.future);
    state = EqualizerState(
      ready: true,
      enabled: settings.equalizerEnabled,
      preamp: settings.equalizerPreamp,
      bands: settings.equalizerBands,
      preset: _matchingPreset(settings.equalizerBands),
    );
    await _apply();
  }

  Future<void> setEnabled(bool value) async {
    state = state.copyWith(enabled: value, ready: true);
    await _saveAndApply();
  }

  Future<void> setPreamp(double value) async {
    state = state.copyWith(preamp: value, ready: true);
    await _saveAndApply();
  }

  Future<void> setBand(int index, double value) async {
    final bands = [...state.bands];
    bands[index] = value;
    state = state.copyWith(
      bands: bands,
      preset: 'Пользовательский',
      ready: true,
    );
    await _saveAndApply();
  }

  Future<void> applyPreset(String name) async {
    final values = equalizerPresets[name];
    if (values == null) return;
    state = state.copyWith(bands: [...values], preset: name, ready: true);
    await _saveAndApply();
  }

  Future<void> reset() => applyPreset('Ровный');

  Future<void> _saveAndApply() async {
    final settings = await ref.read(settingsRepositoryProvider.future);
    await settings.setEqualizer(
      enabled: state.enabled,
      preamp: state.preamp,
      bands: state.bands,
    );
    await _apply();
  }

  Future<void> _apply() => MusikEqualizerEngine.instance.configure(
    enabled: state.enabled,
    preamp: state.preamp,
    bands: state.bands,
  );

  String _matchingPreset(List<double> bands) {
    for (final entry in equalizerPresets.entries) {
      if (_same(entry.value, bands)) return entry.key;
    }
    return 'Пользовательский';
  }

  bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 0.05) return false;
    }
    return true;
  }
}

final equalizerControllerProvider =
    NotifierProvider<EqualizerController, EqualizerState>(
      EqualizerController.new,
    );
