import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:my_quran/app/models/adhan.dart';
import 'package:my_quran/app/services/adhan_service.dart';
import 'package:my_quran/app/services/system_service.dart';

/// Plays the adhan in-app, preferring the offline copy when available.
///
/// The underlying [AudioPlayer] is created lazily so that merely referencing
/// this service (for example from a widget) never touches the audio plugin.
class AdhanPlayerService {
  factory AdhanPlayerService() => _instance;
  AdhanPlayerService._internal();
  static final AdhanPlayerService _instance = AdhanPlayerService._internal();

  AudioPlayer? _player;

  /// Whether silence was switched on for the current playback.
  bool _silenced = false;

  /// The reciter currently being played, or `null`.
  final ValueNotifier<AdhanReciter?> nowPlaying = ValueNotifier(null);

  AudioPlayer get _audio {
    final existing = _player;
    if (existing != null) return existing;
    final created = AudioPlayer();
    created.onPlayerComplete.listen((_) {
      nowPlaying.value = null;
      unawaited(_releaseSilence());
    });
    _player = created;
    return created;
  }

  bool get isPlaying => _player?.state == PlayerState.playing;

  /// Plays the adhan for [reciter].
  ///
  /// When no offline copy exists yet it is downloaded once and stored in the
  /// app data directory, so every later play reuses the saved file instead of
  /// downloading it again.
  ///
  /// When [silence] is `true` and the user enabled it, notifications and calls
  /// are muted for the duration of the adhan and restored afterwards.
  Future<void> play(AdhanReciter reciter, {bool silence = false}) async {
    nowPlaying.value = reciter;
    if (silence) {
      await _engageSilence();
    }
    try {
      var file = await AdhanService().localFile(reciter);
      file ??= await AdhanService().download(reciter);
      await _audio.stop();
      if (file != null) {
        await _audio.play(DeviceFileSource(file.path));
      } else {
        await _audio.play(UrlSource(reciter.audioUrl));
      }
    } catch (_) {
      // The offline cache is unavailable (for example on the web); stream.
      try {
        await _audio.stop();
        await _audio.play(UrlSource(reciter.audioUrl));
      } catch (_) {
        nowPlaying.value = null;
        await _releaseSilence();
      }
    }
  }

  Future<void> _engageSilence() async {
    if (_silenced) return;
    try {
      if (await AdhanService().silenceDuringAdhan()) {
        _silenced = await const SystemService().enableAdhanDnd();
      }
    } catch (_) {
      _silenced = false;
    }
  }

  Future<void> _releaseSilence() async {
    if (!_silenced) return;
    _silenced = false;
    try {
      await const SystemService().disableAdhanDnd();
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
    nowPlaying.value = null;
    await _releaseSilence();
  }

  Future<void> dispose() async {
    await _releaseSilence();
    try {
      await _player?.dispose();
    } catch (_) {}
    _player = null;
  }
}
