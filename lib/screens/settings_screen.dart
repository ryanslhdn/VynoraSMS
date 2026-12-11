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
  late TextEditingController _zebraController;
  late TextEditingController _mkController;
  late TextEditingController _stexController;
  late bool _isCustom;

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    _zebraController = TextEditingController(text: appState.customZebraKey);
    _mkController = TextEditingController(text: appState.customMkKey);
    _stexController = TextEditingController(text: appState.customStexKey);
    _isCustom = appState.useCustomApi;
  }

  @override
  void dispose() {
    _saveNow();
    _zebraController.dispose();
    _mkController.dispose();
    _stexController.dispose();
    super.dispose();
  }

  void _saveNow() {
    if (!mounted) return;
    final appState = Provider.of<AppState>(context, listen: false);
    appState.updateApiSettings(
      _isCustom,
      _zebraController.text.trim(),
      _mkController.text.trim(),
      _stexController.text.trim(),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Settings saved permanently"), behavior: SnackBarBehavior.floating, backgroundColor: VynoraTheme.success),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final horizontalPad = MediaQuery.of(context).size.width < 360 ? 12.0 : 20.0;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0F2E), Color(0xFF0F0920), VynoraTheme.bgDark],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // HEADER
              Padding(
                padding: EdgeInsets.fromLTRB(horizontalPad, 8, horizontalPad, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () { _saveNow(); Navigator.pop(context); },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: VynoraTheme.border)),
                        child: const Icon(Icons.arrow_back, color: VynoraTheme.textPrimary, size: 20),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(child: Text("Settings", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold))),
                    TextButton(onPressed: _saveNow, child: const Text("Save", style: TextStyle(color: VynoraTheme.primaryLight, fontWeight: FontWeight.bold, fontSize: 14))),
                  ],
                ),
              ),
              // BODY
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(horizontalPad),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildProfileCard(appState),
                      const SizedBox(height: 16),
                      _buildApiCard(appState),
                      const SizedBox(height: 16),
                      _buildLogoutButton(appState),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: VynoraTheme.border)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(gradient: VynoraTheme.primaryGradient, shape: BoxShape.circle),
            child: Icon(appState.isAdmin ? Icons.admin_panel_settings : Icons.person, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(appState.username, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                Text(appState.isAdmin ? "Administrator" : "Regular User", style: TextStyle(color: appState.isAdmin ? Colors.redAccent : VynoraTheme.textSecondary, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApiCard(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: VynoraTheme.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.key, color: VynoraTheme.primaryLight, size: 20),
              SizedBox(width: 8),
              Text("Custom API Keys (Zebra/MK/Stex)", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Use Custom API Keys", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                    SizedBox(height: 2),
                    Text("Turn off to use app's default APIs", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11)),
                  ],
                ),
              ),
              Switch(value: _isCustom, activeColor: Colors.white, activeTrackColor: VynoraTheme.primary, onChanged: (val) => setState(() => _isCustom = val)),
            ],
          ),
          if (_isCustom) ...[
            const SizedBox(height: 16),
            _buildKeyField("ZebraSMS API Key", _zebraController),
            const SizedBox(height: 12),
            _buildKeyField("MKNetwork API Key", _mkController),
            const SizedBox(height: 12),
            _buildKeyField("StexSMS API Key", _stexController),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity, height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: VynoraTheme.primary.withOpacity(0.15), foregroundColor: VynoraTheme.primaryLight, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), side: BorderSide(color: VynoraTheme.primary.withOpacity(0.3))),
                onPressed: _saveNow,
                icon: const Icon(Icons.save, size: 16),
                label: const Text("Save All Keys", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKeyField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontFamily: 'monospace'),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 12),
        prefixIcon: const Icon(Icons.vpn_key_outlined, color: VynoraTheme.textSecondary, size: 18),
        suffixIcon: controller.text.isNotEmpty ? GestureDetector(onTap: () { controller.clear(); setState(() {}); }, child: const Icon(Icons.close, color: VynoraTheme.textSecondary, size: 16)) : null,
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildLogoutButton(AppState appState) {
    return SizedBox(
      width: double.infinity, height: 50,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(backgroundColor: Colors.red.withOpacity(0.1), foregroundColor: Colors.redAccent, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), side: BorderSide(color: Colors.red.withOpacity(0.3))),
        onPressed: () {
          appState.logout();
          Navigator.pushReplacementNamed(context, '/');
        },
        icon: const Icon(Icons.logout, size: 18),
        label: const Text("Log Out", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
