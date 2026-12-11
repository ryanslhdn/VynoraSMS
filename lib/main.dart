import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_state.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'utils/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
      home: Consumer<AppState>(
        builder: (context, state, _) {
          return state.isLoggedIn ? const DashboardScreen() : const LoginScreen();
        },
      ),
    );
  }
}
