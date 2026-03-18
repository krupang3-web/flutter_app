import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'core/constants.dart';
import 'screens/main_shell.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/dashboard/providers/dashboard_provider.dart';
import 'features/cry_upload/providers/upload_provider.dart';
import 'features/cry_upload/screens/cry_upload_screen.dart';
import 'features/cry_upload/screens/processing_screen.dart';
import 'features/dashboard/screens/live_feed_screen.dart';
import 'features/result/screens/result_screen.dart';
import 'features/profile/screens/profile_screen.dart';
import 'features/monitor/monitor_provider.dart';
import 'features/monitor/live_monitor_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/onboarding/screens/walkthrough_screen.dart';
import 'features/tasks/providers/task_provider.dart';
import 'features/tasks/screens/task_list_screen.dart';
import 'features/dashboard/screens/patient_registration_screen.dart';
import 'core/app_colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Constants.loadApiBaseUrl();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => UploadProvider()),
        ChangeNotifierProvider(create: (_) => MonitorProvider()),
        ChangeNotifierProvider(create: (_) => TaskProvider()),
      ],
      child: const NeuroCryApp(),
    ),
  );
}

class NeuroCryApp extends StatelessWidget {
  const NeuroCryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Constants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      initialRoute: '/',
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/':
            return _fadeRoute(const AuthGate(), settings);
          case Constants.loginRoute:
            return _fadeRoute(const LoginScreen(), settings);
          case Constants.registerRoute:
            return _fadeRoute(const RegisterScreen(), settings);
          case Constants.dashboardRoute:
            final idx = settings.arguments is int
                ? settings.arguments as int
                : 0;
            return _fadeRoute(MainShell(initialIndex: idx), settings);
          case Constants.uploadRoute:
            return _slideRoute(const CryUploadScreen(), settings);
          case Constants.liveFeedRoute:
            return _slideRoute(const LiveFeedScreen(), settings);
          case Constants.liveCaptureRoute:
            return _slideRoute(const LiveMonitorScreen(), settings);
          case Constants.registrationRoute:
            return _slideRoute(const PatientRegistrationScreen(), settings);
          case Constants.walkthroughRoute:
            return _fadeRoute(const WalkthroughScreen(), settings);
          case Constants.tasksRoute:
            return _slideRoute(const TaskListScreen(), settings);
          case Constants.processingRoute:
            return _fadeRoute(const ProcessingScreen(), settings);
          case Constants.resultRoute:
            final data = settings.arguments as Map<String, dynamic>? ?? {};
            return _slideRoute(ResultScreen(resultData: data), settings);
          case Constants.profileRoute:
            final data = settings.arguments as Map<String, dynamic>? ?? {};
            return _slideRoute(ProfileScreen(patient: data), settings);
          default:
            return _fadeRoute(const AuthGate(), settings);
        }
      },
    );
  }

  PageRoute _fadeRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      ),
    );
  }

  PageRoute _slideRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) {
        final curved =
            CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position:
                Tween<Offset>(begin: const Offset(0.04, 0), end: Offset.zero)
                    .animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

// ── Auth Gate ─────────────────────────────────────────────────────────────────

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (_, auth, __) {
        if (auth.isLoading) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.cyan),
            ),
          );
        }
        if (auth.status == AuthStatus.authenticated) {
          return const MainShell();
        }
        return const LoginScreen();
      },
    );
  }
}
