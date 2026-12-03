import 'package:flutter/material.dart';

class OverlayWindow extends StatelessWidget {
  const OverlayWindow({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF6A1B9A), // Tema Vynora
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("ZEBRA OTP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text("+237621114250", style: TextStyle(color: Colors.white)),
            Text("Waiting for...", style: TextStyle(color: Colors.yellowAccent)),
          ],
        ),
      ),
    );
  }
}
