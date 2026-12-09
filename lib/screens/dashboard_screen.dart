import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
                    if (appState.selectedServer == 'ZebraSMS' && appState.platforms.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: DropdownButtonFormField<String>(
                          value: appState.selectedPlatform.isNotEmpty ? appState.selectedPlatform : null,
                          decoration: const InputDecoration(labelText: "Pilih Platform", contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5)),
                          dropdownColor: const Color(0xFF2C2C44),
                          items: appState.platforms.map((p) {
                            return DropdownMenuItem<String>(
                              value: p['sender'].toString(),
                              child: Text("${p['sender']} (${p['ranges'][0]})"),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              final p = appState.platforms.firstWhere((element) => element['sender'] == val);
                              appState.setPlatform(val, p['ranges'][0]);
                            }
                          },
                        ),
                      ),
                    TextField(
                      controller: _rangeController,
                      decoration: const InputDecoration(labelText: "Atau Custom Range (e.g. 23762XXX)"),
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
                    const Text("YOUR NUMBER", style: TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(appState.currentNumber, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.copy, size: 18, color: Colors.grey),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: appState.currentNumber));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Nomor berhasil di-copy!")));
                          },
                        )
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text("VERIFICATION CODE", style: TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(appState.currentOtp, style: const TextStyle(fontSize: 28, color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                    if (appState.currentFullSms.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(appState.currentFullSms, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text("Copy OTP"),
                          onPressed: () {
                            if (appState.currentOtp != 'Waiting for SMS...') {
                              Clipboard.setData(ClipboardData(text: appState.currentOtp));
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("OTP berhasil di-copy!")));
                            }
                          },
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            if (await FlutterOverlayWindow.isPermissionGranted()) {
                              if (!await FlutterOverlayWindow.isActive()) {
                                await FlutterOverlayWindow.showOverlay(
                                  height: 520, 
                                  width: 340,
                                  enableDrag: false, // MATIKAN DRAG NATIVE
                                  overlayTitle: "Vynora OTP",
                                  overlayContent: "Floating Window",
                                  flag: OverlayFlag.focusPointer, 
                                  visibility: NotificationVisibility.visibilityPublic,
                                  positionGravity: PositionGravity.auto,
                                  startPosition: const OverlayPosition(0, 0),
                                );
                                // Kirim data awal ke overlay setelah muncul
                                Future.delayed(const Duration(milliseconds: 500), () {
                                  FlutterOverlayWindow.shareData({
                                    "type": "init_overlay",
                                    "server": appState.selectedServer,
                                    "platforms": appState.platforms,
                                    "selectedPlatform": appState.selectedPlatform,
                                    "selectedRange": appState.selectedRange,
                                  });
                                });
                              } else {
                                await FlutterOverlayWindow.closeOverlay();
                              }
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
            const Text("LIVE LOGS", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: appState.liveLogs.isEmpty 
              ? const Center(child: Text("Belum ada riwayat OTP", style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                itemCount: appState.liveLogs.length,
                itemBuilder: (context, index) {
                  final log = appState.liveLogs[index];
                  return Card(
                    color: const Color(0xFF2C2C44),
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(log.number, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("${log.server} • ${log.time}", style: const TextStyle(fontSize: 12)),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(log.pureOtp, style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 18)),
                          const Text("OTP", style: TextStyle(color: Colors.grey, fontSize: 10)),
                        ],
                      ),
                    ),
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
