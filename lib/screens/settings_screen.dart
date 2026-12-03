import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';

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
    _keyController = TextEditingController(text: appState.apiKey);
    _isCustom = appState.useCustomApi;
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text("Gunakan API Key Sendiri"),
              subtitle: const Text("Matikan jika ingin menggunakan API bawaan aplikasi"),
              value: _isCustom,
              onChanged: (val) {
                setState(() => _isCustom = val);
                appState.setApiKey(_keyController.text, val);
              },
            ),
            if (_isCustom)
              TextField(
                controller: _keyController,
                decoration: const InputDecoration(
                  labelText: "Masukkan API Key Anda",
                  border: OutlineInputBorder(),
                ),
                onChanged: (val) => appState.setApiKey(val, _isCustom),
              ),
            const SizedBox(height: 20),
            const Text(
              "Floating Window Permission Granted ✔",
              style: TextStyle(color: Colors.green),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () {
                // Logika meminta izin overlay (flutter_overlay_window)
              },
              child: const Text("GRANT FLOATING WINDOW PERMISSION"),
            ),
          ],
        ),
      ),
    );
  }
}
