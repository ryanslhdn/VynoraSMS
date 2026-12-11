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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Broadcast sent successfully!"), backgroundColor: VynoraTheme.success));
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sync failed. Check API Key."), backgroundColor: Colors.redAccent));
    }
  }

  void _clearPool(String type) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16102A),
        title: const Text("Clear Pool?", style: TextStyle(color: Colors.white)),
        content: Text("Remove ALL $type numbers from database? This action cannot be undone.", style: const TextStyle(color: Colors.white70)),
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
      if (success && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("$type Pool cleared!"), backgroundColor: VynoraTheme.success));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: VynoraTheme.bgDark,
        appBar: AppBar(
          title: const Text("Admin Control Panel", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          backgroundColor: VynoraTheme.bgCard,
          iconTheme: const IconThemeData(color: Colors.white),
          bottom: const TabBar(
            indicatorColor: VynoraTheme.primary,
            labelColor: VynoraTheme.primary,
            unselectedLabelColor: VynoraTheme.textSecondary,
            tabs: [
              Tab(icon: Icon(Icons.storage), text: "Pools"),
              Tab(icon: Icon(Icons.campaign), text: "Broadcast"),
              Tab(icon: Icon(Icons.people), text: "Users"),
            ],
          ),
        ),
        body: _loading 
          ? const Center(child: CircularProgressIndicator(color: VynoraTheme.primary))
          : TabBarView(
              children: [
                _buildPoolsTab(),
                _buildBroadcastTab(),
                _buildUsersTab(),
              ],
            ),
      ),
    );
  }

  Widget _buildPoolsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildPoolCard("Lamix SMS Pool", Icons.terminal, const Color(0xFF00BCD4), _lamixKeyCtrl, 'lamix'),
          const SizedBox(height: 16),
          _buildPoolCard("Nexor SMS Pool", Icons.api, const Color(0xFFF59E0B), _nexorKeyCtrl, 'nexor'),
        ],
      ),
    );
  }

  Widget _buildPoolCard(String title, IconData icon, Color color, TextEditingController ctrl, String type) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 24)),
            const SizedBox(width: 12),
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 20),
          TextField(
            controller: ctrl,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText: "Enter Admin API Key for $type",
              hintStyle: const TextStyle(color: VynoraTheme.textMuted),
              prefixIcon: const Icon(Icons.vpn_key, color: VynoraTheme.textSecondary, size: 20),
              filled: true, fillColor: Colors.black26,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _syncNumbers(type), 
                  icon: const Icon(Icons.sync, size: 18), 
                  label: Text("SYNC $type".toUpperCase()), 
                  style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () => _clearPool(type), 
                icon: const Icon(Icons.delete_sweep, size: 18), 
                label: const Text("CLEAR"), 
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red.withOpacity(0.2), foregroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBroadcastTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: VynoraTheme.border)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Send Push Notification", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text("This message will appear on all users' dashboards.", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 12)),
            const SizedBox(height: 20),
            TextField(
              controller: _msgCtrl,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Type announcement here...",
                hintStyle: const TextStyle(color: VynoraTheme.textMuted),
                filled: true, fillColor: Colors.black26,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton.icon(
                onPressed: _sendBroadcast,
                icon: const Icon(Icons.send),
                label: const Text("SEND BROADCAST NOW"),
                style: ElevatedButton.styleFrom(backgroundColor: VynoraTheme.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab() {
    return FutureBuilder<List<dynamic>?>(
      future: ApiService.getUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: VynoraTheme.primary));
        if (snapshot.hasError || snapshot.data == null) return const Center(child: Text("Failed to load users", style: TextStyle(color: Colors.redAccent)));
        final users = snapshot.data!;
        
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          itemBuilder: (context, i) {
            return Card(
              color: VynoraTheme.bgCard,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: VynoraTheme.border)),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: VynoraTheme.primary.withOpacity(0.2), child: const Icon(Icons.person, color: VynoraTheme.primaryLight)),
                title: Text(users[i].toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                trailing: const Icon(Icons.verified_user, color: VynoraTheme.success, size: 16),
              ),
            );
          },
        );
      },
    );
  }
}
