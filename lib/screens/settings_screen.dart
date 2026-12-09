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
  late TextEditingController _keyController;
  late bool _isCustom;
  Timer? _debounce;
  bool _justSaved = false;

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    _keyController = TextEditingController(text: appState.customApiKey);
    _isCustom = appState.useCustomApi;
  }

  @override
  void dispose() {
    // Save terakhir sebelum keluar (safety)
    _saveNow();
    _debounce?.cancel();
    _keyController.dispose();
    super.dispose();
  }

  void _saveNow() {
    if (!mounted) return;
    final appState = Provider.of<AppState>(context, listen: false);
    appState.updateSettings(
      appState.selectedServer,
      _isCustom,
      _keyController.text.trim(),
    );
  }

  void _scheduleSave() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _saveNow();
      if (mounted) {
        setState(() => _justSaved = true);
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) setState(() => _justSaved = false);
        });
      }
    });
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
              // Custom top bar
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
                      child: Text(
                        "Settings",
                        style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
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
                          _buildStatusCard(appState, cardPadding),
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
                decoration: BoxDecoration(
                  gradient: VynoraTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.key, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "API Configuration",
                      style: TextStyle(color: VynoraTheme.textPrimary, fontSize: isSmall ? 15 : 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      "Configure your API access",
                      style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (_justSaved)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: VynoraTheme.success.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle, color: VynoraTheme.success, size: 12),
                      SizedBox(width: 4),
                      Text("Saved", style: TextStyle(color: VynoraTheme.success, fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Use Custom API Key",
                      style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "Turn off to use app's default API",
                      style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _isCustom,
                activeColor: Colors.white,
                activeTrackColor: VynoraTheme.primary,
                onChanged: (val) {
                  setState(() => _isCustom = val);
                  _saveNow();
                },
              ),
            ],
          ),
          if (_isCustom) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _keyController,
              style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontFamily: 'monospace'),
              decoration: InputDecoration(
                hintText: "Enter your API Key",
                hintStyle: const TextStyle(color: VynoraTheme.textMuted, fontSize: 13),
                prefixIcon: const Icon(Icons.vpn_key_outlined, color: VynoraTheme.textSecondary, size: 20),
                suffixIcon: _keyController.text.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _keyController.clear();
                          _saveNow();
                          setState(() {});
                        },
                        child: const Icon(Icons.close, color: VynoraTheme.textSecondary, size: 18),
                      )
                    : null,
              ),
              onChanged: (_) {
                setState(() {});
                _scheduleSave();
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: VynoraTheme.primary.withOpacity(0.15),
                  foregroundColor: VynoraTheme.primaryLight,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: BorderSide(color: VynoraTheme.primary.withOpacity(0.3), width: 1),
                ),
                onPressed: () {
                  _saveNow();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("API Key saved permanently"),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: VynoraTheme.success,
                      duration: Duration(seconds: 2),
                    ),
                  );
                  setState(() => _justSaved = true);
                  Future.delayed(const Duration(seconds: 1), () {
                    if (mounted) setState(() => _justSaved = false);
                  });
                },
                icon: const Icon(Icons.save, size: 16),
                label: const Text("Save API Key", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusCard(AppState appState, double padding) {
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
          const Row(
            children: [
              Icon(Icons.info_outline, color: VynoraTheme.primaryLight, size: 18),
              SizedBox(width: 8),
              Text(
                "Active API Key",
                style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: VynoraTheme.bgDark,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: VynoraTheme.border, width: 1),
            ),
            child: Row(
              children: [
                Icon(
                  _isCustom ? Icons.person : Icons.business,
                  color: VynoraTheme.success,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isCustom
                        ? (appState.customApiKey.isEmpty
                            ? "Not set yet"
                            : "${_maskKey(appState.customApiKey)} (${appState.customApiKey.length} chars)")
                        : "Default API (from app)",
                    style: const TextStyle(
                      color: VynoraTheme.textSecondary,
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  appState.customApiKey.isNotEmpty || !_isCustom ? Icons.check_circle : Icons.error_outline,
                  color: (appState.customApiKey.isNotEmpty || !_isCustom) ? VynoraTheme.success : VynoraTheme.warning,
                  size: 14,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Your API Key is saved automatically on this device and will be available even after closing the app.",
            style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10, height: 1.5),
          ),
        ],
      ),
    );
  }

  String _maskKey(String key) {
    if (key.length <= 8) return '••••';
    return '${key.substring(0, 6)}••••${key.substring(key.length - 4)}';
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
              Text(
                "How to get your API Key",
                style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            "• ZebraSMS: Login to api.zebrasms.com → Developer API → copy your key\n"
            "• MKNetwork: Login to v1mknetwork.com → API Access → copy your key",
            style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11, height: 1.6),
          ),
        ],
      ),
    );
  }
}
