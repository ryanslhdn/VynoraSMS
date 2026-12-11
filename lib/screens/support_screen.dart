import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/theme.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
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
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 20),
                const Text("Help & Support", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text("Hubungi kami jika mengalami kendala", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 14)),
                const SizedBox(height: 40),

                _buildSupportCard(
                  title: "Telegram",
                  subtitle: "Fast response, usually under 5 mins",
                  icon: Icons.telegram,
                  color: const Color(0xFF0088CC),
                  onTap: () => _launchURL("https://t.me/username_kamu"),
                ),
                const SizedBox(height: 16),
                
                _buildSupportCard(
                  title: "WhatsApp",
                  subtitle: "Available 09:00 - 17:00 WIB",
                  icon: Icons.wechat,
                  color: const Color(0xFF25D366),
                  onTap: () => _launchURL("https://wa.me/6281234567890"),
                ),
                const SizedBox(height: 16),

                _buildSupportCard(
                  title: "Email",
                  subtitle: "support@vynora.com",
                  icon: Icons.email,
                  color: const Color(0xFFEA4335),
                  onTap: () => _launchURL("mailto:support@vynora.com"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSupportCard({required String title, required String subtitle, required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: VynoraTheme.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3)),
          boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 5))],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: VynoraTheme.textMuted, size: 16),
          ],
        ),
      ),
    );
  }
}
