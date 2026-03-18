import 'package:audio_waveforms/audio_waveforms.dart';
import 'package:flutter/foundation.dart';

class AudioPlayerService extends ChangeNotifier {
  static final AudioPlayerService _instance = AudioPlayerService._internal();
  factory AudioPlayerService() => _instance;
  AudioPlayerService._internal() {
    _playerController.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.stopped || state == PlayerState.paused) {
        if (_currentPlayingPath != null) {
          _currentPlayingPath = null;
          notifyListeners();
        }
      }
    });
    _playerController.onCompletion.listen((_) {
      _currentPlayingPath = null;
      notifyListeners();
    });
  }

  final PlayerController _playerController = PlayerController();
  
  PlayerController get controller => _playerController;
  
  String? _currentPlayingPath;
  String? get currentPlayingPath => _currentPlayingPath;
  bool get isPlaying => _currentPlayingPath != null;

  Future<void> play(String source) async {
    try {
      if (_currentPlayingPath == source && _playerController.playerState == PlayerState.playing) {
        return; // already playing this source
      }
      
      if (_playerController.playerState == PlayerState.playing) {
        await stop();
      }

      await _playerController.preparePlayer(
        path: source,
        shouldExtractWaveform: true,
      );
      await _playerController.startPlayer();
      _currentPlayingPath = source;
      notifyListeners();
    } catch (e) {
      debugPrint("Error playing audio: $e");
      _currentPlayingPath = null;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    await _playerController.stopPlayer();
    _currentPlayingPath = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _playerController.dispose();
    super.dispose();
  }
}
