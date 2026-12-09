import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../utils/theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _keyController;
  late bool _isCustom;

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    _keyController = TextEditingController(text: appState.customApiKey);
    _isCustom = appState.useCustomApi;
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: VynoraTheme.bgCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VynoraTheme.border, width: 1),
            ),
            child: const Icon(Icons.arrow_back, color: VynoraTheme.textPrimary, size: 20),
          ),
        ),
        title: const Text(
          "Settings",
          style: TextStyle(
            color: VynoraTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // API Configuration Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: VynoraTheme.bgCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: VynoraTheme.border, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: VynoraTheme.primaryGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.key, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "API Configuration",
                            style: TextStyle(
                              color: VynoraTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            "Atur kunci API Anda",
                            style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Gunakan API Key Sendiri",
                              style: TextStyle(
                                color: VynoraTheme.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              "Nonaktifkan untuk pakai API bawaan",
                              style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _isCustom,
                        activeColor: Colors.white,
                        activeTrackColor: VynoraTheme.primary,
                        onChanged: (val) {
                          setState(() => _isCustom = val);
                          appState.updateSettings(appState.selectedServer, val, _keyController.text);
                        },
                      ),
                    ],
                  ),
                  if (_isCustom) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: _keyController,
                      style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontFamily: 'monospace'),
                      decoration: const InputDecoration(
                        hintText: "Masukkan API Key Anda",
                        hintStyle: TextStyle(color: VynoraTheme.textMuted, fontSize: 13),
                        prefixIcon: Icon(Icons.vpn_key_outlined, color: VynoraTheme.textSecondary, size: 20),
                      ),
                      onChanged: (val) {
                        appState.updateSettings(appState.selectedServer, _isCustom, val);
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Status Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: VynoraTheme.bgCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: VynoraTheme.border, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline, color: VynoraTheme.primaryLight, size: 18),
                      SizedBox(width: 8),
                      Text(
                        "API Key Aktif",
                        style: TextStyle(
                          color: VynoraTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: VynoraTheme.bgDark,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: VynoraTheme.border, width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _isCustom ? Icons.person : Icons.business,
                          color: VynoraTheme.success,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _isCustom 
                                ? (appState.customApiKey.isEmpty 
                                    ? "Belum diisi" 
                                    : "${appState.customApiKey.substring(0, appState.customApiKey.length > 10 ? 10 : appState.customApiKey.length)}••••")
                                : "API Bawaan Aplikasi",
                            style: const TextStyle(
                              color: VynoraTheme.textSecondary,
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
