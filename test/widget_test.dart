import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/main.dart';

import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_app/features/auth/providers/auth_provider.dart';
import 'package:flutter_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:flutter_app/features/cry_upload/providers/upload_provider.dart';
import 'package:flutter_app/features/monitor/monitor_provider.dart';
import 'package:flutter_app/features/tasks/providers/task_provider.dart';

void main() {
  testWidgets('NeuroCry app smoke test — renders without crashing',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    
    // Build the app and trigger a frame.
    await tester.pumpWidget(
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

    // Use pump instead of pumpAndSettle because our UI has several infinite animations (orbs, rings)
    // that never "settle".
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    // The app should render some widget (either LoginScreen or DashboardScreen).
    // We simply verify the top-level scaffold is present.
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
