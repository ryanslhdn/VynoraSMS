import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../utils/theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPad = screenWidth < 360 ? 12.0 : 20.0;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0F2E), Color(0xFF0F0920), VynoraTheme.bgDark],
            stops: [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(horizontalPad, 8, horizontalPad, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: VynoraTheme.bgCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: VynoraTheme.border, width: 1),
                        ),
                        child: const Icon(Icons.arrow_back, color: VynoraTheme.textPrimary, size: 20),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text("Settings", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(horizontalPad),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Account Info
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: VynoraTheme.bgCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: VynoraTheme.border, width: 1),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: VynoraTheme.primaryGradient,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.person, color: Colors.white, size: 40),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              appState.username,
                              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              "Logged in via Session Token",
                              style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Info Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: VynoraTheme.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: VynoraTheme.primary.withOpacity(0.2), width: 1),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.info_outline, color: VynoraTheme.primaryLight, size: 18),
                                SizedBox(width: 8),
                                Text("About Vynora SMS", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            SizedBox(height: 10),
                            Text(
                              "Aplikasi ini menggunakan sistem Server-Side Pooling. Nomor Lamix dan Nexor diurus langsung oleh Admin melalui database Redis. Anda tidak perlu lagi memasukkan API Key pribadi.",
                              style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 12, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Logout Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.withOpacity(0.1),
                            foregroundColor: Colors.redAccent,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            side: BorderSide(color: Colors.red.withOpacity(0.3), width: 1),
                          ),
                          onPressed: () {
                            appState.logout();
                            Navigator.pushReplacementNamed(context, '/');
                          },
                          icon: const Icon(Icons.logout, size: 18),
                          label: const Text("Log Out", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
