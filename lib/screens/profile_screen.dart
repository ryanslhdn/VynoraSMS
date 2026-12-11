import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../utils/theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Cache hasil decode base64 agar tidak decode ulang setiap rebuild
  Uint8List? _cachedImage;
  String _lastBase64 = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = context.watch<AppState>();
    // Hanya decode ulang jika base64 berubah
    if (appState.avatarBase64 != _lastBase64) {
      _lastBase64 = appState.avatarBase64;
      _cachedImage = _lastBase64.isEmpty ? null : base64Decode(_lastBase64);
    }
  }

  Future<void> _pickImage(AppState appState) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 30);
    
    if (image != null) {
      final bytes = await image.readAsBytes();
      final base64String = base64Encode(bytes);
      // Update cache lokal dulu agar tidak kedip
      setState(() {
        _lastBase64 = base64String;
        _cachedImage = bytes;
      });
      await appState.updateAvatar(base64String);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final hp = MediaQuery.of(context).size.width < 360 ? 12.0 : 20.0;

    return Scaffold(
      backgroundColor: VynoraTheme.bgDark,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF130A26), Color(0xFF0A0518), Color(0xFF05020D)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(hp),
            child: Column(
              children: [
                const SizedBox(height: 20),
                const Text("My Profile", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 30),
                
                // AVATAR
                GestureDetector(
                  onTap: () => _pickImage(appState),
                  child: Stack(
                    children: [
                      Container(
                        width: 120, height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: VynoraTheme.primaryLight, width: 3),
                          boxShadow: [BoxShadow(color: VynoraTheme.primary.withOpacity(0.4), blurRadius: 20)],
                          gradient: _cachedImage == null ? VynoraTheme.primaryGradient : null,
                        ),
                        child: ClipOval(
                          child: _cachedImage != null
                            ? Image.memory(
                                _cachedImage!, 
                                fit: BoxFit.cover, 
                                width: 120, height: 120,
                                gaplessPlayback: true, // KUNCI: Anti kedap-kedip
                              )
                            : const Center(child: Text("V", style: TextStyle(color: Colors.white, fontSize: 50, fontWeight: FontWeight.bold))),
                        ),
                      ),
                      Positioned(
                        bottom: 0, right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: VynoraTheme.primary, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(appState.username, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    const Icon(Icons.verified, color: Colors.blueAccent, size: 24),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: appState.isAdmin ? Colors.red.withOpacity(0.2) : VynoraTheme.success.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                  child: Text(
                    appState.isAdmin ? "Administrator" : "Premium User", 
                    style: TextStyle(color: appState.isAdmin ? Colors.redAccent : VynoraTheme.success, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                
                const SizedBox(height: 40),
                
                // LOGOUT BUTTON
                SizedBox(
                  width: double.infinity, height: 54,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.withOpacity(0.15), 
                      foregroundColor: Colors.redAccent, 
                      elevation: 0, 
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), 
                      side: BorderSide(color: Colors.red.withOpacity(0.3)),
                    ),
                    onPressed: () {
                      appState.logout();
                    },
                    icon: const Icon(Icons.logout_rounded, size: 20),
                    label: const Text("Log Out", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
