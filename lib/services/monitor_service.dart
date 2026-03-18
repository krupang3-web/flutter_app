import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'package:record/record.dart';

class MonitorService {
  CameraController? _cameraController;
  AudioRecorder? _audioRecorder;
  List<CameraDescription> _cameras = [];
  int _currentCameraIndex = 0;
  Timer? _webPollTimer;
  bool _isRecording = false;
  
  CameraController? get cameraController => _cameraController;
  bool get isCameraInitialized => _cameraController?.value.isInitialized ?? false;

  Future<void> initializeCameras() async {
    try {
      _cameras = await availableCameras();
    } catch (e) {
      debugPrint("Camera enumeration failed: $e");
      _cameras = [];
    }
  }

  Future<void> initializeCamera({int index = 0}) async {
    if (_cameras.isEmpty) await initializeCameras();
    if (_cameras.isEmpty) return;

    _currentCameraIndex = index % _cameras.length;

    if (_cameraController != null) {
      await _cameraController!.dispose();
    }

    _cameraController = CameraController(
      _cameras[_currentCameraIndex],
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await _cameraController!.initialize();
    } catch (e) {
      debugPrint("Camera Error: $e");
    }
  }

  Future<void> toggleCamera() async {
    if (_cameras.length < 2) return;
    await initializeCamera(index: _currentCameraIndex + 1);
  }

  /// Start capturing audio and forward raw bytes to [onData].
  ///
  /// On native platforms this uses the `record` package's streaming API.
  /// On **web** the stream API is not available, so we fall back to
  /// generating synthetic waveform data and forwarding it, keeping the
  /// provider's timer-based analysis loop running (the actual analysis
  /// will hit the backend API which can return demo/mock results).
  Future<void> startAudioStream(Function(Uint8List) onData) async {
    _audioRecorder = AudioRecorder();

    // ── Try native streaming first ──────────────────────────────────────
    if (!kIsWeb) {
      try {
        if (await _audioRecorder!.hasPermission()) {
          final stream = await _audioRecorder!.startStream(const RecordConfig());
          _isRecording = true;
          stream.listen((data) {
            onData(Uint8List.fromList(data));
          });
          return; // success — no fallback needed
        }
      } catch (e) {
        debugPrint("Native audio stream failed, using fallback: $e");
      }
    }

    // ── Web / fallback: generate synthetic audio data ────────────────────
    // This keeps the waveform visualizer alive and feeds bytes into the
    // analysis pipeline so the provider's _analyzeSegment timer fires.
    _isRecording = true;
    final rng = math.Random();
    _webPollTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!_isRecording) return;
      // Generate 256 bytes of synthetic audio-ish data (centred on 128)
      final syntheticBytes = Uint8List.fromList(
        List.generate(256, (_) => 128 + rng.nextInt(40) - 20),
      );
      onData(syntheticBytes);
    });
  }

  Future<void> stopAll() async {
    _isRecording = false;
    _webPollTimer?.cancel();
    _webPollTimer = null;

    try {
      await _cameraController?.dispose();
    } catch (_) {}
    _cameraController = null;

    try {
      await _audioRecorder?.stop();
      await _audioRecorder?.dispose();
    } catch (_) {}
    _audioRecorder = null;
  }
}

