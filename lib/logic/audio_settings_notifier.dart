import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioSettingsState {
  final bool crossfadeEnabled;
  final int crossfadeSeconds;
  final bool gaplessPlayback;

  const AudioSettingsState({
    this.crossfadeEnabled = false,
    this.crossfadeSeconds = 5,
    this.gaplessPlayback = true,
  });

  AudioSettingsState copyWith({
    bool? crossfadeEnabled,
    int? crossfadeSeconds,
    bool? gaplessPlayback,
  }) {
    return AudioSettingsState(
      crossfadeEnabled: crossfadeEnabled ?? this.crossfadeEnabled,
      crossfadeSeconds: crossfadeSeconds ?? this.crossfadeSeconds,
      gaplessPlayback: gaplessPlayback ?? this.gaplessPlayback,
    );
  }
}

class AudioSettingsNotifier extends StateNotifier<AudioSettingsState> {
  static const _kCrossfadeEnabled = 'sora_crossfade_enabled';
  static const _kCrossfadeSeconds = 'sora_crossfade_seconds';
  static const _kGaplessPlayback = 'sora_gapless_playback';
  bool _dirty = false;

  AudioSettingsNotifier() : super(const AudioSettingsState()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_dirty || !mounted) return;
      state = AudioSettingsState(
        crossfadeEnabled: prefs.getBool(_kCrossfadeEnabled) ?? false,
        crossfadeSeconds: (prefs.getInt(_kCrossfadeSeconds) ?? 5).clamp(0, 12),
        gaplessPlayback: prefs.getBool(_kGaplessPlayback) ?? true,
      );
    } catch (_) {}
  }

  Future<void> setCrossfadeEnabled(bool value) async {
    _dirty = true;
    state = state.copyWith(crossfadeEnabled: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kCrossfadeEnabled, value);
    } catch (_) {}
  }

  Future<void> setCrossfadeSeconds(int seconds) async {
    _dirty = true;
    final clamped = seconds.clamp(0, 12);
    state = state.copyWith(
      crossfadeSeconds: clamped,
      crossfadeEnabled: clamped > 0 ? true : false,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kCrossfadeSeconds, clamped);
      await prefs.setBool(_kCrossfadeEnabled, clamped > 0);
    } catch (_) {}
  }

  Future<void> setGaplessPlayback(bool value) async {
    _dirty = true;
    state = state.copyWith(gaplessPlayback: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kGaplessPlayback, value);
    } catch (_) {}
  }
}

final audioSettingsProvider =
    StateNotifierProvider<AudioSettingsNotifier, AudioSettingsState>((ref) {
  return AudioSettingsNotifier();
});
