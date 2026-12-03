import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'providers/app_state.dart';
import 'screens/dashboard_screen.dart';
import 'screens/overlay_window.dart';
import 'utils/theme.dart';

// Entry point untuk Floating Window
@pragma("vm:entry-point")
void overlayMain() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: OverlayWindow(),
  ));
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FlutterOverlayWindow.isPermissionGranted();
  
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(),
      child: const VynoraApp(),
    ),
  );
}

class VynoraApp extends StatelessWidget {
  const VynoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vynora SMS',
      debugShowCheckedModeBanner: false,
      theme: VynoraTheme.darkTheme,
      home: const DashboardScreen(),
    );
  }
}
