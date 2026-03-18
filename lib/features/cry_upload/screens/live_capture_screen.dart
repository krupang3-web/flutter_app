import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:camera/camera.dart';
import '../../../core/app_colors.dart';
import '../../../core/constants.dart';
import '../../../widgets/glass_card.dart';

class LiveCaptureScreen extends StatefulWidget {
  final Map<String, dynamic> patient;

  const LiveCaptureScreen({super.key, required this.patient});

  @override
  State<LiveCaptureScreen> createState() => _LiveCaptureScreenState();
}

class _LiveCaptureScreenState extends State<LiveCaptureScreen>
    with TickerProviderStateMixin {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  
  // States
  bool _isInit = false;
  bool _isRecording = false;
  String? _cameraError;
  int _seconds = 0;
  Timer? _timer;
  
  // Live Analysis Simulation
  double _confidence = 0.0;
  String _currentStatus = 'Analyzing ambient noise...';
  
  // Animations
  late AnimationController _pulseController;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        var camera = _cameras!.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => _cameras!.first,
        );
        
        _cameraController = CameraController(
          camera,
          ResolutionPreset.medium,
          enableAudio: true,
        );
        
        await _cameraController!.initialize();
        if (mounted) {
          setState(() {
            _isInit = true;
            _cameraError = null;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _cameraError = 'No cameras found on this device.';
          });
        }
      }
    } catch (e) {
      debugPrint('Camera error: $e');
      if (mounted) {
        setState(() {
          _cameraError = 'Failed to initialize camera: $e';
        });
      }
    }
  }

  void _toggleRecording() {
    if (_isRecording) {
      // STOP SCAN - Navigate to Result
      _timer?.cancel();
      setState(() {
        _isRecording = false;
      });
      Navigator.of(context).pushReplacementNamed(Constants.resultRoute);
    } else {
      // START SCAN
      setState(() {
        _isRecording = true;
        _seconds = 0;
        _currentStatus = 'Isolating audio frequencies...';
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() {
          _seconds++;
          
          // Simulate AI confidence changing over time
          if (_seconds > 2) {
            _confidence = math.min(0.98, _confidence + (math.Random().nextDouble() * 0.15));
            if (_confidence > 0.8) {
              _currentStatus = 'Cry pattern matched. Analyzing severity...';
            } else if (_confidence > 0.4) {
              _currentStatus = 'Detecting vocal distress patterns...';
            }
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _pulseController.dispose();
    _waveController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(int sec) {
    final m = (sec / 60).floor().toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.danger,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: AppColors.danger.withValues(alpha: 0.8), blurRadius: 6),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'LIVE AI SCAN',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 2.0,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera Preview
          if (_isInit && _cameraController != null)
            Positioned.fill(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: EdgeInsets.all(_isRecording ? 4 : 0),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _isRecording ? AppColors.danger.withValues(alpha: 0.5) : Colors.transparent,
                    width: _isRecording ? 4 : 0,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_isRecording ? 16 : 0),
                  child: CameraPreview(_cameraController!),
                ),
              ),
            )
          else 
            _buildLoadingOrError(),

          // Cyberglow Overlay Top Gradient
          Positioned(
            top: 0, left: 0, right: 0, height: 150,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background.withValues(alpha: 0.8),
                    Colors.transparent,
                  ]
                )
              ),
            ),
          ),

          // Waveform Overlay (only when recording)
          if (_isRecording)
            Positioned(
              left: 0, right: 0, bottom: 200, height: 100,
              child: AnimatedBuilder(
                animation: _waveController,
                builder: (context, child) => CustomPaint(
                  painter: _WaveformPainter(
                    animation: _waveController.value,
                    color: AppColors.cyan,
                    amplitude: _confidence > 0.5 ? 40 : 15,
                  ),
                ),
              ),
            ),

          // Bottom Stats & Controls Panel
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 40, 20, 40),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    AppColors.background,
                    AppColors.background.withValues(alpha: 0.9),
                    Colors.transparent,
                  ]
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Live Confidence Indicator
                  if (_isRecording)
                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      glowColor: AppColors.cyan,
                      glowIntensity: 0.2,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _currentStatus,
                                style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
                              ),
                              Text(
                                '${(_confidence * 100).toInt()}%',
                                style: GoogleFonts.inter(
                                  color: AppColors.cyan,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: _confidence,
                            backgroundColor: AppColors.surface,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.cyan),
                            minHeight: 4,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ],
                      ),
                    ),
                  
                  const SizedBox(height: 30),

                  // Timer & Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Timer
                      SizedBox(
                        width: 80,
                        child: Text(
                          _isRecording ? _formatTime(_seconds) : '00:00',
                          textAlign: TextAlign.end,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      
                      const SizedBox(width: 30),
                      
                      // Main Record Button
                      GestureDetector(
                        onTap: () {
                          if (!_isInit && _cameraError != null) {
                            _initCamera(); // Retry
                            return;
                          }
                          _toggleRecording();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 80, height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _isRecording ? AppColors.danger : Colors.white,
                              width: 3,
                            ),
                          ),
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: _isRecording ? 30 : 64,
                              height: _isRecording ? 30 : 64,
                              decoration: BoxDecoration(
                                color: _isRecording ? AppColors.danger : AppColors.danger,
                                borderRadius: BorderRadius.circular(_isRecording ? 8 : 40),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.danger.withValues(alpha: 0.5),
                                    blurRadius: _isRecording ? 20 : 10,
                                  )
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(width: 30),
                      
                      const SizedBox(width: 80), // Balance the row
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingOrError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_cameraError == null) ...[
              const CircularProgressIndicator(color: AppColors.cyan),
              const SizedBox(height: 20),
              Text(
                'Initializing Camera...',
                style: GoogleFonts.inter(color: AppColors.cyan, fontWeight: FontWeight.w600),
              ),
            ] else ...[
              const Icon(Icons.videocam_off_rounded, color: AppColors.danger, size: 48),
              const SizedBox(height: 16),
              Text(
                _cameraError!,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: AppColors.danger, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.surfaceGlass),
                onPressed: _initCamera,
                child: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final double animation;
  final Color color;
  final double amplitude;

  _WaveformPainter({required this.animation, required this.color, required this.amplitude});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final path = Path();
    final midY = size.height / 2;
    
    path.moveTo(0, midY);

    for (double i = 0; i < size.width; i++) {
      // Create a complex wave pattern combining sine waves
      final x = i / size.width;
      final wave1 = math.sin((x * math.pi * 4) + (animation * math.pi * 2));
      final wave2 = math.sin((x * math.pi * 8) - (animation * math.pi * 4));
      final envelope = math.sin(x * math.pi); // Fade in/out at edges
      
      final y = midY + ((wave1 * 0.6 + wave2 * 0.4) * amplitude * envelope);
      path.lineTo(i, y);
    }

    canvas.drawPath(path, paint);
    
    // Draw glow
    paint.strokeWidth = 6.0;
    paint.color = color.withValues(alpha: 0.2);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.animation != animation || oldDelegate.amplitude != amplitude;
  }
}
