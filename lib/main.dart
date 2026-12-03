import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart'; // Import ini
import 'providers/app_state.dart';
import 'screens/dashboard_screen.dart';
import 'utils/theme.dart';

void main() async {
  // Wajib dipanggil jika ada operasi async (await) sebelum runApp
  WidgetsFlutterBinding.ensureInitialized(); 

  // 1. CEK IZIN OVERLAY SAAT APLIKASI DIBUKA
  bool hasOverlayPermission = await FlutterOverlayWindow.isPermissionGranted();
  
  // (Opsional) Kamu bisa menyimpan status ini ke dalam Provider atau variabel global
  
  runApp(
    ChangeNotifierProvider(
      // Masukkan status izin ke dalam Provider agar bisa diakses di halaman mana pun
      create: (_) => AppState(hasOverlayPermission: hasOverlayPermission), 
      child: const VynoraSmsApp(),
    ),
  );
}

class VynoraSmsApp extends StatelessWidget {
  const VynoraSmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vynora SMS',
      debugShowCheckedModeBanner: false,
      theme: VynoraTheme.darkTheme, // Panggil tema dari folder utils
      home: const DashboardScreen(),
    );
  }
}
