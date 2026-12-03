import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import '../providers/app_state.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _rangeController = TextEditingController(text: "23762XXX");

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Vynora SMS", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24)),
            Text("SMS Panel Collection Hub", style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: const Color(0xFF2C2C44),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Server:", style: TextStyle(fontSize: 16)),
                        DropdownButton<String>(
                          value: appState.selectedServer,
                          dropdownColor: const Color(0xFF2C2C44),
                          items: ['ZebraSMS', 'MKNetwork'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                          onChanged: (val) {
                            if (val != null) appState.updateSettings(val, appState.useCustomApi, appState.customApiKey);
                          },
                        ),
                      ],
                    ),
                    TextField(
                      controller: _rangeController,
                      decoration: const InputDecoration(labelText: "Custom Range (e.g. 23762XXX)"),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: appState.isLoading ? null : () => appState.requestNumber(_rangeController.text),
                      child: appState.isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("GET NUMBER"),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFF3D1C5A),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text("YOUR NUMBER", style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 8),
                    Text(appState.currentNumber, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    const Text("VERIFICATION CODE", style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 8),
                    Text(appState.currentOtp, style: const TextStyle(fontSize: 18, color: Colors.greenAccent, fontStyle: FontStyle.italic)),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text("Copy OTP"),
                          onPressed: () {},
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            if (await FlutterOverlayWindow.isPermissionGranted()) {
                              FlutterOverlayWindow.showOverlay(
                                height: 200, width: 300,
                                enableDrag: true,
                                overlayTitle: "Vynora SMS",
                                overlayContent: "Floating OTP",
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Izin overlay belum diberikan!")));
                            }
                          },
                          child: const Text("Floating Mode"),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text("LIVE LOGS", style: TextStyle(color: Colors.grey)),
            Expanded(
              child: ListView.builder(
                itemCount: appState.liveLogs.length,
                itemBuilder: (context, index) {
                  final log = appState.liveLogs[index];
                  return ListTile(
                    title: Text(log.number),
                    subtitle: Text("${log.server} • ${log.time}"),
                    trailing: Text(log.otp, style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}
