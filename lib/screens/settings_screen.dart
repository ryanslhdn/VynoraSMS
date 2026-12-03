import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import '../providers/app_state.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _keyController;
  late bool _isCustom;
  late String _server;

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    _keyController = TextEditingController(text: appState.customApiKey);
    _isCustom = appState.useCustomApi;
    _server = appState.selectedServer;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            SwitchListTile(
              title: const Text("Gunakan API Key Sendiri"),
              subtitle: const Text("Matikan untuk menggunakan API bawaan aplikasi"),
              value: _isCustom,
              onChanged: (val) {
                setState(() => _isCustom = val);
                context.read<AppState>().updateSettings(_server, val, _keyController.text);
              },
            ),
            if (_isCustom)
              TextField(
                controller: _keyController,
                decoration: const InputDecoration(labelText: "Masukkan API Key Anda", border: OutlineInputBorder()),
                onChanged: (val) => context.read<AppState>().updateSettings(_server, _isCustom, val),
              ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () async {
                if (await FlutterOverlayWindow.isPermissionGranted()) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Izin Floating Window sudah aktif ✔")));
                  return;
                }
                await FlutterOverlayWindow.requestPermission();
                bool granted = await FlutterOverlayWindow.isPermissionGranted();
                if (granted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Izin berhasil diberikan!")));
                }
              },
              child: const Text("GRANT FLOATING WINDOW PERMISSION"),
            ),
          ],
        ),
      ),
    );
  }
}
