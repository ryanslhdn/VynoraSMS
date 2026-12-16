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
  String? _loadingAction;
  late Future<List<dynamic>?> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = ApiService.getUsers();
  }

  void _refreshUsers() {
    setState(() {
      _usersFuture = ApiService.getUsers();
    });
  }

  String _cleanMsg(String msg) =>
      msg.replaceFirst(RegExp(r'^(SUCCESS|ERROR):\s*'), '');

  void _sendBroadcast() async {
    if (_msgCtrl.text.isEmpty) return;
    setState(() => _loadingAction = 'broadcast');
    final success = await context.read<AppState>().sendBroadcast(_msgCtrl.text);
    setState(() => _loadingAction = null);

    if (success) {
      _msgCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Broadcast sent successfully!"),
            backgroundColor: VynoraTheme.success,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Failed to send broadcast."),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _syncNumbers(String type) async {
    setState(() => _loadingAction = type);
    final msg = await context.read<AppState>().adminSync(type);
    if (!mounted) return;
    setState(() => _loadingAction = null);

    if (msg != null && msg.startsWith('SUCCESS:')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_cleanMsg(msg)),
          backgroundColor: VynoraTheme.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg != null ? _cleanMsg(msg) : "Sync failed."),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _clearPool(String type) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16102A),
        title: const Text("Clear Pool?", style: TextStyle(color: Colors.white)),
        content: Text(
          "Remove ALL $type numbers from database? This action cannot be undone.",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Clear All"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _loadingAction = 'clear_$type');
      final msg = await context.read<AppState>().adminClear(type);
      if (!mounted) return;
      setState(() => _loadingAction = null);

      if (msg != null && msg.startsWith('SUCCESS:')) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_cleanMsg(msg)),
            backgroundColor: VynoraTheme.success,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg != null ? _cleanMsg(msg) : "Failed to clear pool."),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _deleteUser(String username) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF16102A),
        title: const Text("Delete User?", style: TextStyle(color: Colors.white)),
        content: Text(
          "Are you sure you want to permanently delete and ban $username?",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete & Ban"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _loadingAction = 'delete_$username');
      final msg = await context.read<AppState>().adminDeleteUser(username);
      if (!mounted) return;
      setState(() => _loadingAction = null);

      if (msg != null && msg.startsWith('SUCCESS:')) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_cleanMsg(msg)),
            backgroundColor: VynoraTheme.success,
          ),
        );
        _refreshUsers();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg != null ? _cleanMsg(msg) : "Failed to delete user."),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: VynoraTheme.bgDark,
        appBar: AppBar(
          title: const Text(
            "Admin Control Panel",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          backgroundColor: VynoraTheme.bgCard,
          iconTheme: const IconThemeData(color: Colors.white),
          elevation: 0,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2D2150), Color(0xFF16102A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          bottom: const TabBar(
            indicatorColor: VynoraTheme.primaryLight,
            indicatorWeight: 4,
            labelColor: VynoraTheme.primaryLight,
            unselectedLabelColor: VynoraTheme.textMuted,
            tabs: [
              Tab(icon: Icon(Icons.layers_rounded), text: "Pools"),
              Tab(icon: Icon(Icons.campaign_rounded), text: "Broadcast"),
              Tab(icon: Icon(Icons.group_rounded), text: "Users"),
            ],
          ),
        ),
        body: TabBarView(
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
          _buildPoolCard(
            "Lamix Server",
            Icons.terminal,
            const Color(0xFF00BCD4),
            'lamix',
          ),
          const SizedBox(height: 16),
          _buildPoolCard(
            "Nexor Server",
            Icons.api_rounded,
            const Color(0xFFF59E0B),
            'nexor',
          ),
        ],
      ),
    );
  }

  Widget _buildPoolCard(
    String title,
    IconData icon,
    Color color,
    String type,
  ) {
    final isSyncing = _loadingAction == type;
    final isClearing = _loadingAction == 'clear_$type';

    return Container(
      decoration: BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.2), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withOpacity(0.8), color],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              "Manage numbers from the Vercel database. Sync new numbers or completely wipe the pool.",
              style: TextStyle(
                color: VynoraTheme.textSecondary,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (_loadingAction != null)
                        ? null
                        : () => _syncNumbers(type),
                    icon: isSyncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.cloud_download_rounded, size: 20),
                    label: Text(
                      isSyncing ? "SYNCING..." : "SYNC",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color.withOpacity(0.15),
                      foregroundColor: color,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: color.withOpacity(0.3)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: (_loadingAction != null)
                      ? null
                      : () => _clearPool(type),
                  icon: isClearing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.redAccent,
                          ),
                        )
                      : const Icon(Icons.delete_sweep_rounded, size: 20),
                  label: const Text(
                    "CLEAR",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.withOpacity(0.1),
                    foregroundColor: Colors.redAccent,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 20,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: Colors.red.withOpacity(0.3)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBroadcastTab() {
    final isSending = _loadingAction == 'broadcast';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: VynoraTheme.bgCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: VynoraTheme.border, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: VynoraTheme.primary.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.campaign_rounded,
                    color: VynoraTheme.primaryLight, size: 28),
                SizedBox(width: 12),
                Text(
                  "Broadcast Message",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              "This message will appear on all users' dashboards.",
              style: TextStyle(
                color: VynoraTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _msgCtrl,
              maxLines: 5,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: "Type announcement here...",
                hintStyle: const TextStyle(color: VynoraTheme.textMuted),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: (_loadingAction != null) ? null : _sendBroadcast,
                icon: isSending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  isSending ? "SENDING..." : "SEND BROADCAST",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    letterSpacing: 1,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: VynoraTheme.primary,
                  foregroundColor: Colors.white,
                  elevation: 8,
                  shadowColor: VynoraTheme.primary.withOpacity(0.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab() {
    return FutureBuilder<List<dynamic>?>(
      future: _usersFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: VynoraTheme.primaryLight),
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.redAccent,
                  size: 40,
                ),
                const SizedBox(height: 10),
                const Text(
                  "Failed to load users",
                  style: TextStyle(color: Colors.redAccent),
                ),
                TextButton(
                  onPressed: _refreshUsers,
                  child: const Text("Try Again"),
                ),
              ],
            ),
          );
        }
        final users = snapshot.data!;

        if (users.isEmpty) {
          return const Center(
            child: Text(
              "No registered users found",
              style: TextStyle(color: VynoraTheme.textMuted),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final username = users[i].toString();
            final isDeleting = _loadingAction == 'delete_$username';

            return Container(
              decoration: BoxDecoration(
                color: VynoraTheme.bgCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: VynoraTheme.border),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: VynoraTheme.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person,
                      color: Colors.white, size: 20),
                ),
                title: Text(
                  username,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                subtitle: const Text(
                  "Active User",
                  style: TextStyle(color: VynoraTheme.success, fontSize: 11),
                ),
                trailing: IconButton(
                  icon: isDeleting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.redAccent,
                          ),
                        )
                      : const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.redAccent,
                        ),
                  onPressed:
                      (_loadingAction != null) ? null : () => _deleteUser(username),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
