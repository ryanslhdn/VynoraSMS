import 'dart:async';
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
  late TextEditingController _lamixController;
  late bool _isCustom;

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    _zebraController = TextEditingController(text: appState.customZebraKey);
    _mkController = TextEditingController(text: appState.customMkKey);
    _stexController = TextEditingController(text: appState.customStexKey);
    _lamixController = TextEditingController(text: appState.lamixToken);
    _isCustom = appState.useCustomApi;
  }

  @override
  void dispose() {
    _saveNow();
    _zebraController.dispose();
    _mkController.dispose();
    _stexController.dispose();
    _lamixController.dispose();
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
    appState.updateLamixToken(_lamixController.text.trim());
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Settings saved permanently"), behavior: SnackBarBehavior.floating, backgroundColor: VynoraTheme.success),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 360;
    final horizontalPad = isSmall ? 12.0 : 20.0;
    final contentMaxWidth = screenWidth >= 600 ? 560.0 : double.infinity;
    final cardPadding = isSmall ? 16.0 : 20.0;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0F2E), Color(0xFF0F0920), VynoraTheme.bgDark],
            stops: [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(horizontalPad, 8, horizontalPad, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _saveNow();
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: VynoraTheme.bgCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: VynoraTheme.border, width: 1),
                        ),
                        child: const Icon(Icons.arrow_back, color: VynoraTheme.textPrimary, size: 20),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text("Settings", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
                    ),
                    TextButton(
                      onPressed: _saveNow,
                      child: const Text("Save", style: TextStyle(color: VynoraTheme.primaryLight, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(horizontalPad),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: contentMaxWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildApiCard(appState, cardPadding, isSmall),
                          const SizedBox(height: 16),
                          _buildLamixCard(appState, cardPadding, isSmall),
                          const SizedBox(height: 16),
                          _buildInfoCard(cardPadding),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildApiCard(AppState appState, double padding, bool isSmall) {
    return Container(
      padding: EdgeInsets.all(padding),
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
                decoration: BoxDecoration(gradient: VynoraTheme.primaryGradient, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.key, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("API Configuration", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: isSmall ? 15 : 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    const Text("Configure custom API keys", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11)),
                  ],
                ),
              ),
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
              Switch(
                value: _isCustom,
                activeColor: Colors.white,
                activeTrackColor: VynoraTheme.primary,
                onChanged: (val) {
                  setState(() => _isCustom = val);
                },
              ),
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
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: VynoraTheme.primary.withOpacity(0.15),
                  foregroundColor: VynoraTheme.primaryLight,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: BorderSide(color: VynoraTheme.primary.withOpacity(0.3), width: 1),
                ),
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
        suffixIcon: controller.text.isNotEmpty
            ? GestureDetector(
                onTap: () {
                  controller.clear();
                  setState(() {});
                },
                child: const Icon(Icons.close, color: VynoraTheme.textSecondary, size: 16),
              )
            : null,
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildLamixCard(AppState appState, double padding, bool isSmall) {
    final usingDefault = appState.usingDefaultLamix;

    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF00BCD4).withOpacity(0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF00BCD4), Color(0xFF0097A7)]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.terminal, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Lamix API", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: isSmall ? 15 : 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(
                      usingDefault ? "Using shared default token" : "Using your custom token",
                      style: TextStyle(color: usingDefault ? const Color(0xFF4DD0E1) : VynoraTheme.success, fontSize: 11, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text("OPTIONAL: YOUR OWN LAMIX TOKEN", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 8),
          TextField(
            controller: _lamixController,
            style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText: usingDefault ? "Paste token to override" : "Your custom Lamix token",
              hintStyle: const TextStyle(color: VynoraTheme.textMuted, fontSize: 12),
              prefixIcon: const Icon(Icons.vpn_key_outlined, color: VynoraTheme.textSecondary, size: 18),
              suffixIcon: _lamixController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        _lamixController.clear();
                        _saveNow();
                        setState(() {});
                      },
                      child: const Icon(Icons.close, color: VynoraTheme.textSecondary, size: 18),
                    )
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00BCD4).withOpacity(0.15),
                foregroundColor: const Color(0xFF4DD0E1),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                side: BorderSide(color: const Color(0xFF00BCD4).withOpacity(0.3), width: 1),
              ),
              onPressed: _saveNow,
              icon: const Icon(Icons.save, size: 16),
              label: const Text("Save Lamix Token", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(double padding) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: VynoraTheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: VynoraTheme.primary.withOpacity(0.2), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_outline, color: VynoraTheme.primaryLight, size: 18),
              SizedBox(width: 8),
              Text("Where to get API Keys", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            "• ZebraSMS: api.zebrasms.com → Developer API\n"
            "• MKNetwork: v1mknetwork.com → API Access\n"
            "• StexSMS: api.2oo9.cloud → Profile\n"
            "• Lamix: panel.lamix.org → REST API",
            style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11, height: 1.6),
          ),
        ],
      ),
    );
  }
}
