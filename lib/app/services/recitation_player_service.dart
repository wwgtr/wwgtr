import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:my_quran/app/models/reciter.dart';
import 'package:my_quran/app/services/recitation_service.dart';
import 'package:my_quran/quran/quran.dart';

/// Plays Quran recitation ayah-by-ayah and exposes the currently playing
/// verse so the reader can highlight and auto-scroll to it.
///
/// Audio is fetched from the EveryAyah CDN and transparently cached on disk so
/// repeated listening works offline.
class RecitationPlayerService extends ChangeNotifier {
  RecitationPlayerService._();

  static final RecitationPlayerService instance = RecitationPlayerService._();

  static const int infiniteRepeat = -1;

  final RecitationService _service = RecitationService();
  final AudioPlayer _player = AudioPlayer();

  /// Currently playing verse, or null when no session is active.
  final ValueNotifier<({int surah, int verse})?> currentVerse = ValueNotifier(
    null,
  );

  Reciter _reciter = Reciter.defaultReciter;
  double _speed = 1;
  int _repeatCount = 0;
  int _repeatRemaining = 0;
  bool _autoScroll = true;
  bool _active = false;
  bool _playing = false;
  bool _loading = false;
  String? _error;
  int _surah = 1;
  int _ayah = 1;
  bool _initialized = false;
  bool _handlingCompletion = false;

  Reciter get reciter => _reciter;
  double get speed => _speed;
  int get repeatCount => _repeatCount;
  bool get autoScroll => _autoScroll;
  bool get isActive => _active;
  bool get isPlaying => _playing;
  bool get isLoading => _loading;
  String? get error => _error;
  int get surah => _surah;
  int get ayah => _ayah;

  Stream<Duration> get onPositionChanged => _player.onPositionChanged;
  Stream<Duration> get onDurationChanged => _player.onDurationChanged;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    _reciter = await _service.loadReciter();
    _speed = await _service.loadSpeed();
    _repeatCount = await _service.loadRepeat();
    _autoScroll = await _service.loadAutoScroll();

    _player.onPlayerComplete.listen((_) => unawaited(_handleCompletion()));
    _player.onPlayerStateChanged.listen((state) {
      _playing = state == PlayerState.playing;
      notifyListeners();
    });
    _player.onLog.listen((message) => debugPrint('Recitation: $message'));

    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(stayAwake: true),
          iOS: AudioContextIOS(
            options: const {AVAudioSessionOptions.duckOthers},
          ),
        ),
      );
    } catch (error) {
      debugPrint('Recitation audio context error: $error');
    }
    notifyListeners();
  }

  /// Starts (or restarts) recitation from a specific verse.
  Future<void> playFrom(int surah, int ayah) async {
    await init();
    _surah = surah.clamp(1, Quran.totalSurahCount);
    _ayah = ayah.clamp(1, Quran.instance.getVerseCount(_surah));
    _active = true;
    _error = null;
    _repeatRemaining = _repeatCount;
    await _loadCurrent();
  }

  /// Starts continuous recitation of a whole surah from its first verse.
  Future<void> playSurah(int surah) => playFrom(surah, 1);

  Future<void> togglePlay() async {
    if (!_active) return;
    if (_playing) {
      await _player.pause();
    } else {
      await _player.resume();
    }
  }

  /// Pauses the current session without clearing it, so it can be resumed.
  Future<void> pause() async {
    if (_active && _playing) await _player.pause();
  }

  Future<void> next() async {
    if (!_active) return;
    _repeatRemaining = _repeatCount;
    _advance();
    await _loadCurrent();
  }

  Future<void> previous() async {
    if (!_active) return;
    _repeatRemaining = _repeatCount;
    if (_ayah > 1) {
      _ayah--;
    } else if (_surah > 1) {
      _surah--;
      _ayah = Quran.instance.getVerseCount(_surah);
    }
    await _loadCurrent();
  }

  Future<void> stop() async {
    _active = false;
    _playing = false;
    _loading = false;
    currentVerse.value = null;
    try {
      await _player.stop();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> setSpeed(double value) async {
    _speed = value.clamp(0.5, 2);
    await _service.saveSpeed(_speed);
    try {
      await _player.setPlaybackRate(_speed);
    } catch (_) {}
    notifyListeners();
  }

  /// Sets how many *extra* times each verse is repeated.
  ///
  /// `0` disables repetition, `-1` repeats forever.
  Future<void> setRepeatCount(int value) async {
    _repeatCount = value.clamp(infiniteRepeat, 20);
    _repeatRemaining = _repeatCount;
    await _service.saveRepeat(_repeatCount);
    notifyListeners();
  }

  Future<void> setAutoScroll({required bool value}) async {
    _autoScroll = value;
    await _service.saveAutoScroll(value: value);
    notifyListeners();
  }

  Future<void> setReciter(Reciter value) async {
    _reciter = value;
    await _service.saveReciter(value);
    notifyListeners();
    if (_active) {
      _repeatRemaining = _repeatCount;
      await _loadCurrent();
    }
  }

  // ── Internals ──

  void _advance() {
    final total = Quran.instance.getVerseCount(_surah);
    if (_ayah < total) {
      _ayah++;
    } else if (_surah < Quran.totalSurahCount) {
      _surah++;
      _ayah = 1;
    } else {
      unawaited(stop());
    }
  }

  Future<void> _handleCompletion() async {
    if (_handlingCompletion || !_active) return;
    _handlingCompletion = true;
    try {
      if (_repeatRemaining == infiniteRepeat) {
        await _restartCurrent();
      } else if (_repeatRemaining > 0) {
        _repeatRemaining--;
        await _restartCurrent();
      } else {
        _repeatRemaining = _repeatCount;
        _advance();
        if (_active) await _loadCurrent();
      }
    } finally {
      _handlingCompletion = false;
    }
  }

  Future<void> _restartCurrent() async {
    try {
      await _player.seek(Duration.zero);
      await _player.resume();
    } catch (_) {
      await _loadCurrent();
    }
  }

  Future<void> _loadCurrent() async {
    if (!_active) return;
    _loading = true;
    _error = null;
    currentVerse.value = (surah: _surah, verse: _ayah);
    notifyListeners();
    unawaited(_service.saveLastListen(surah: _surah, ayah: _ayah));

    try {
      final local = await _service.localFile(_reciter, _surah, _ayah);
      if (local != null) {
        await _player.play(DeviceFileSource(local.path));
      } else {
        await _player.play(
          UrlSource(RecitationService.urlFor(_reciter, _surah, _ayah)),
        );
        if (!kIsWeb) unawaited(_cacheCurrentInBackground());
      }
      await _player.setPlaybackRate(_speed);
    } catch (error) {
      _error = 'تعذّر تشغيل التلاوة. تحقّق من الاتصال بالإنترنت.';
      _playing = false;
      debugPrint('Recitation playback error: $error');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Caches the current ayah so it plays offline next time.
  Future<void> _cacheCurrentInBackground() async {
    try {
      await _service.downloadAyah(_reciter, _surah, _ayah);
    } catch (error) {
      debugPrint('Recitation cache error: $error');
    }
  }
}
