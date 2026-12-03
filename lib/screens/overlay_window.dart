import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

class OverlayWindow extends StatefulWidget {
  const OverlayWindow({super.key});
  @override
  State<OverlayWindow> createState() => _OverlayWindowState();
}

class _OverlayWindowState extends State<OverlayWindow> {
  String _number = '—';
  String _otp = 'Waiting fo...';
  String _fullSms = '';
  String _platform = 'Select Platform';

  @override
  void initState() {
    super.initState();
    // Listener menerima data dari aplikasi utama
    FlutterOverlayWindow.overlayListener.listen((event) {
      if (event != null && event is Map) {
        setState(() {
          _number = event["number"] ?? "—";
          _otp = event["otp"] ?? "Waiting fo...";
          _fullSms = event["fullSms"] ?? "";
          _platform = event["platform"] ?? "Select Platform";
        });
      }
    });
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    // Tampilkan toast mini (bisa disesuaikan)
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7B1FA2), Color(0xFF5E35B1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.6), blurRadius: 15)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("VYNORA OTP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => FlutterOverlayWindow.closeOverlay(),
                      child: const Icon(Icons.close, color: Colors.white, size: 20),
                    ),
                  ],
                )
              ],
            ),
            const SizedBox(height: 12),

            // Platform Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
              child: Text(_platform, style: const TextStyle(color: Colors.white, fontSize: 16)),
            ),
            const SizedBox(height: 16),

            // Number
            const Text("YOUR NUMBER", style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(_number, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
                GestureDetector(
                  onTap: () => _copyToClipboard(_number),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.3), borderRadius: BorderRadius.circular(8)),
                    child: const Text("Copy", style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                )
              ],
            ),
            const SizedBox(height: 16),

            // OTP
            const Text("VERIFICATION CODE", style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(_otp, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic))),
                GestureDetector(
                  onTap: () => _copyToClipboard(_otp),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.3), borderRadius: BorderRadius.circular(8)),
                    child: const Text("Copy", style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                )
              ],
            ),
            const SizedBox(height: 8),
            
            // Info waiting / full sms
            Text(
              _fullSms.isNotEmpty ? _fullSms : "Waiting for SMS...",
              style: const TextStyle(color: Colors.white70, fontSize: 11),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),

            // Button Get Next Number (Hanya UI, action akan dikirim balik ke app utama nanti)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8E24AA),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  // Fungsi untuk memicu ambil nomor baru dari overlay bisa ditambahkan di sini
                  FlutterOverlayWindow.closeOverlay();
                },
                child: const Text("GET NEXT NUMBER", style: TextStyle(fontSize: 12)),
              ),
            )
          ],
        ),
      ),
    );
  }
}
