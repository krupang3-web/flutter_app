import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../../core/app_colors.dart';
import '../monitor/monitor_provider.dart';
import '../dashboard/providers/dashboard_provider.dart';
import 'widgets/waveform_painter.dart';

class LiveMonitorScreen extends StatefulWidget {
  const LiveMonitorScreen({super.key});

  @override
  State<LiveMonitorScreen> createState() => _LiveMonitorScreenState();
}

class _LiveMonitorScreenState extends State<LiveMonitorScreen> with SingleTickerProviderStateMixin {
  late AnimationController _scanLineController;

  @override
  void initState() {
    super.initState();
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      Map<String, dynamic>? patient;
      if (args is Map<String, dynamic>) {
        patient = args;
      }
      
      final pid = patient?['id']?.toString() ?? patient?['patient_id']?.toString();
      final pName = patient?['name']?.toString() ?? 'Unknown Patient';
      final dashboardProvider = context.read<DashboardProvider>();
      
      context.read<MonitorProvider>().startMonitoring(
        patientId: pid,
        patientName: pName,
        onAnalysisResult: (result) {
          // Push each live analysis result into DashboardProvider so it
          // appears in the History tab immediately.
          dashboardProvider.addAnalysisResult(result);
        },
      );
    });
  }

  @override
  void dispose() {
    _scanLineController.dispose();
    // context.read<MonitorProvider>().stopMonitoring(); // HANDLED IN POP IF NEEDED
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Consumer<MonitorProvider>(
        builder: (context, provider, child) {
          final controller = provider.service.cameraController;

          return Stack(
            children: [
              // Camera Preview
              if (controller != null && controller.value.isInitialized)
                Positioned.fill(
                  child: Center(
                    child: CameraPreview(controller),
                  ),
                )
              else
                Container(
                  color: Colors.black,
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: AppColors.cyan),
                        SizedBox(height: 20),
                        Text("CONNECTING TO HARDWARE...", style: TextStyle(color: AppColors.cyan, letterSpacing: 2)),
                      ],
                    ),
                  ),
                ),

              // HUD Overlay
              _buildHUD(provider),

              // Scanning Line
              AnimatedBuilder(
                animation: _scanLineController,
                builder: (context, child) {
                  return Positioned(
                    top: MediaQuery.of(context).size.height * _scanLineController.value,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 2,
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.cyan.withValues(alpha: 0.5),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            AppColors.cyan.withValues(alpha: 0.5),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Bottom Controls & Waveform
              _buildBottomPanel(provider),
              
              // Back Button
              Positioned(
                top: 40,
                left: 20,
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                  onPressed: () {
                    provider.stopMonitoring();
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHUD(MonitorProvider provider) {
    return Positioned.fill(
      child: Stack(
        children: [
          // Corners UI
          _buildCorner(Alignment.topLeft),
          _buildCorner(Alignment.topRight),
          _buildCorner(Alignment.bottomLeft),
          _buildCorner(Alignment.bottomRight),

          // Top Info Bar
          Positioned(
            top: 50,
            left: 70,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "PATIENT MONITOR",
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                    ),
                    Text(
                      provider.patientName != null ? "ACTIVE: ${provider.patientName}" : "LIVE :: 00:${DateTime.now().second.toString().padLeft(2, '0')}",
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                _buildSystemStatus(),
              ],
            ),
          ),

          // AI Status Label
          Positioned(
            top: 110,
            right: 20,
            child: FadeInRight(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.cyan.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.cyan,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          provider.currentCryStatus.toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.cyan,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "CONFIDENCE: ${(provider.confidence * 100).toInt()}%",
                      style: TextStyle(color: AppColors.cyan.withValues(alpha: 0.7), fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemStatus() {
    return Row(
      children: [
        _buildStatusIcon(Icons.wifi, AppColors.success),
        const SizedBox(width: 10),
        _buildStatusIcon(Icons.battery_charging_full, AppColors.cyan),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.danger),
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Text("REC", style: TextStyle(color: AppColors.danger, fontSize: 10, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildStatusIcon(IconData icon, Color color) {
    return Icon(icon, color: color, size: 16);
  }

  Widget _buildCorner(Alignment alignment) {
    return Align(
      alignment: alignment,
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          border: Border(
            top: alignment == Alignment.topLeft || alignment == Alignment.topRight
                ? const BorderSide(color: AppColors.cyan, width: 2)
                : BorderSide.none,
            bottom: alignment == Alignment.bottomLeft || alignment == Alignment.bottomRight
                ? const BorderSide(color: AppColors.cyan, width: 2)
                : BorderSide.none,
            left: alignment == Alignment.topLeft || alignment == Alignment.bottomLeft
                ? const BorderSide(color: AppColors.cyan, width: 2)
                : BorderSide.none,
            right: alignment == Alignment.topRight || alignment == Alignment.bottomRight
                ? const BorderSide(color: AppColors.cyan, width: 2)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomPanel(MonitorProvider provider) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        height: 200,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.black.withValues(alpha: 0.9),
              Colors.black.withValues(alpha: 0.5),
              Colors.transparent,
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Realistic Waveform from Provider
            SizedBox(
              height: 60,
              width: double.infinity,
              child: CustomPaint(
                painter: WaveformPainter(
                  samples: provider.audioSamples,
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildCircleAction(Icons.mic, "MUTE", onTap: () {}),
                _buildCircleAction(Icons.switch_video, "SWITCH", onTap: () {
                  provider.toggleCamera();
                }),
                _buildCircleAction(Icons.stop_circle, "STOP", color: AppColors.danger, isBig: true, onTap: () {
                  provider.stopMonitoring();
                  Navigator.pop(context);
                }),
                _buildCircleAction(Icons.videocam, "VIDEO", onTap: () {}),
                _buildCircleAction(Icons.settings_input_component, "ENGINE", onTap: () {}),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircleAction(IconData icon, String label, {Color color = AppColors.cyan, bool isBig = false, VoidCallback? onTap}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.all(isBig ? 16 : 12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: 0.5)),
              color: color.withValues(alpha: 0.1),
            ),
            child: Icon(icon, color: color, size: isBig ? 32 : 24),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 10, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
