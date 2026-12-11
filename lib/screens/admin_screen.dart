import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../services/api_service.dart';
import '../utils/theme.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _msgCtrl = TextEditingController();
  final _lamixKeyCtrl = TextEditingController();
  final _nexorKeyCtrl = TextEditingController();
  bool _loading = false;

  void _sendBroadcast() async {
    if (_msgCtrl.text.isEmpty) return;
    setState(() => _loading = true);
    final success = await context.read<AppState>().sendBroadcast(_msgCtrl.text);
    setState(() => _loading = false);
    if (success) {
      _msgCtrl.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Broadcast sent!"), backgroundColor: VynoraTheme.success));
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to send broadcast."), backgroundColor: Colors.redAccent));
    }
  }

  void _syncNumbers(String type) async {
    final key = type == 'lamix' ? _lamixKeyCtrl.text.trim() : _nexorKeyCtrl.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter API Key first"), backgroundColor: Colors.orange));
      return;
    }
    setState(() => _loading = true);
    final msg = await context.read<AppState>().adminSync(type, key);
    setState(() => _loading = false);
    if (msg != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: VynoraTheme.success));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sync failed."), backgroundColor: Colors.redAccent));
    }
  }

  void _clearPool(String type) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF130A26),
        title: const Text("Clear Pool?", style: TextStyle(color: Colors.white)),
        content: Text("Remove ALL $type numbers from database?", style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text("Clear All")),
        ],
      ),
    );
    if (confirm == true) {
      setState(() => _loading = true);
      final success = await context.read<AppState>().adminClear(type);
      setState(() => _loading = false);
      if (success) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$type Pool cleared!"), backgroundColor: VynoraTheme.success));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0518),
      appBar: AppBar(
        title: const Text("Admin Panel", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSection("POOL MANAGEMENT", [
                  _buildSyncRow("Lamix", _lamixKeyCtrl, () => _syncNumbers('lamix'), () => _clearPool('lamix')),
                  const SizedBox(height: 12),
                  _buildSyncRow("Nexor", _nexorKeyCtrl, () => _syncNumbers('nexor'), () => _clearPool('nexor')),
                ]),
                const SizedBox(height: 24),
                _buildSection("BROADCAST NOTIFICATION", [
                  TextField(
                    controller: _msgCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(hintText: "Type message...", hintStyle: const TextStyle(color: VynoraTheme.textMuted), filled: true, fillColor: Colors.white10, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(onPressed: _sendBroadcast, style: ElevatedButton.styleFrom(backgroundColor: VynoraTheme.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text("SEND BROADCAST")),
                ]),
                const SizedBox(height: 24),
                _buildSection("TOTAL USERS", [
                  FutureBuilder<List<dynamic>?>(
                    future: ApiService.getUsers('VYNORA_ADMIN_2026'),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      if (snapshot.hasError || !snapshot.hasData) return const Text("Failed to load users", style: TextStyle(color: Colors.redAccent));
                      final users = snapshot.data!;
                      return Column(
                        children: users.map((u) => ListTile(leading: const Icon(Icons.person, color: Colors.white), title: Text(u.toString(), style: const TextStyle(color: Colors.white)))).toList(),
                      );
                    },
                  ),
                ]),
              ],
            ),
          ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSyncRow(String type, TextEditingController ctrl, VoidCallback onSync, VoidCallback onClear) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: InputDecoration(hintText: "$type API Key", hintStyle: const TextStyle(color: VynoraTheme.textMuted), filled: true, fillColor: Colors.black26, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: ElevatedButton.icon(onPressed: onSync, icon: const Icon(Icons.sync, size: 16), label: Text("SYNC $type"), style: ElevatedButton.styleFrom(backgroundColor: Colors.green))),
            const SizedBox(width: 8),
            ElevatedButton.icon(onPressed: onClear, icon: const Icon(Icons.delete, size: 16), label: const Text("CLEAR"), style: ElevatedButton.styleFrom(backgroundColor: Colors.red)),
          ],
        ),
      ],
    );
  }
}
