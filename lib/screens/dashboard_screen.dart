import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _rangeController = TextEditingController(text: "23762XXX"); // Default Cameroon
  String _currentNumber = "Belum ada nomor";
  String _status = "Menunggu...";

  void _requestNumber() async {
    final appState = Provider.of<AppState>(context, listen: false);
    String key = appState.getActiveApiKey();
    String server = appState.selectedServer;
    
    setState(() => _status = "Meminta nomor...");
    
    // Logika pemanggilan API (contoh Zebra)
    if (server == 'ZebraSMS') {
      // Panggil ApiService.getZebraNumber
      // Simulasi hasil:
      setState(() {
        _currentNumber = "+237621114250";
        _status = "Menunggu OTP...";
      });
    } else {
      // Panggil MK Network
      setState(() {
        _currentNumber = "+23276345652";
        _status = "Menunggu OTP...";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
            // Card Pemilihan Server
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
                          value: context.watch<AppState>().selectedServer,
                          dropdownColor: const Color(0xFF2C2C44),
                          items: ['ZebraSMS', 'MKNetwork'].map((String value) {
                            return DropdownMenuItem<String>(value: value, child: Text(value));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) context.read<AppState>().setServer(val);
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
                      onPressed: _requestNumber,
                      child: const Text("GET NUMBER"),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Card Nomor & OTP
            Card(
              color: const Color(0xFF3D1C5A), // Warna ungu gelap
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text("YOUR NUMBER", style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 8),
                    Text(_currentNumber, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    const Text("VERIFICATION CODE", style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 8),
                    Text(_status, style: const TextStyle(fontSize: 18, fontStyle: FontStyle.italic)),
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
                          onPressed: () {
                            // Fitur Floating Window akan dipanggil di sini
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
            // Live Logs (Sementara / Tanpa DB)
            const Text("LIVE LOGS", style: TextStyle(color: Colors.grey)),
            Expanded(
              child: ListView.builder(
                itemCount: context.watch<AppState>().liveLogs.length,
                itemBuilder: (context, index) {
                  final log = context.watch<AppState>().liveLogs[index];
                  return ListTile(
                    title: Text(log['number']),
                    subtitle: Text("${log['server']} • ${log['time']}"),
                    trailing: Text(log['otp'], style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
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
