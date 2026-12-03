import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';

class OverlayWindow extends StatelessWidget {
  const OverlayWindow({super.key});

  @override
  Widget build(BuildContext context) {
    // Karena ini berjalan di atas aplikasi lain, kita bungkus dengan Provider baru
    // atau passing data via intent (untuk simplisitas, kita pakai UI statis dulu,
    // atau baca dari shared preferences di real-case).
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF6A1B9A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("VYNORA OTP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                Icon(Icons.drag_indicator, color: Colors.white54, size: 16),
              ],
            ),
            const SizedBox(height: 8),
            const Text("Nomor Aktif", style: TextStyle(color: Colors.grey, fontSize: 10)),
            const Text("+237621114250", style: TextStyle(color: Colors.white, fontSize: 14)),
            const Divider(color: Colors.white24),
            const Text("OTP Diterima:", style: TextStyle(color: Colors.grey, fontSize: 10)),
            const Text("123456", style: TextStyle(color: Colors.greenAccent, fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
