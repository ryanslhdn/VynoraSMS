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
  late TextEditingController _lamixController;
  late bool _isCustom;
  Timer? _debounce;
  Timer? _lamixDebounce;
  bool _justSaved = false;
  bool _lamixJustSaved = false;

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    _keyController = TextEditingController(text: appState.customApiKey);
    _lamixController = TextEditingController(text: appState.lamixToken);
    _isCustom = appState.useCustomApi;
  }

  @override
  void dispose() {
    _saveNow();
    _saveLamixNow();
    _debounce?.cancel();
    _lamixDebounce?.cancel();
    _keyController.dispose();
    _lamixController.dispose();
    super.dispose();
  }

  void _saveNow() {
    if (!mounted) return;
    final appState = Provider.of<AppState>(context, listen: false);
    appState.updateSettings(appState.selectedServer, _isCustom, _keyController.text.trim());
  }

  void _saveLamixNow() {
    if (!mounted) return;
    final appState = Provider.of<AppState>(context, listen: false);
    appState.updateLamixToken(_lamixController.text.trim());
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

  void _scheduleLamixSave() {
    _lamixDebounce?.cancel();
    _lamixDebounce = Timer(const Duration(milliseconds: 400), () {
      _saveLamixNow();
      if (mounted) {
        setState(() => _lamixJustSaved = true);
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) setState(() => _lamixJustSaved = false);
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
              Padding(
                padding: EdgeInsets.fromLTRB(horizontalPad, 8, horizontalPad, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _saveNow();
                        _saveLamixNow();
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
                          _buildLamixCard(appState, cardPadding, isSmall),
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

  // ============ ZEBRA/MK API CARD ============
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
                      "Zebra / MK API",
                      style: TextStyle(color: VynoraTheme.textPrimary, fontSize: isSmall ? 15 : 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      "Optional custom key",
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
          const SizedBox(height: 16),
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
            const SizedBox(height: 12),
            TextField(
              controller: _keyController,
              style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontFamily: 'monospace'),
              decoration: InputDecoration(
                hintText: "Enter API Key for Zebra / MK",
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
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: VynoraTheme.primary.withOpacity(0.15),
                  foregroundColor: VynoraTheme.primaryLight,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: BorderSide(color: VynoraTheme.primary.withOpacity(0.3), width: 1),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
                label: const Text("Save API Key", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============ LAMIX CARD ============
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
                    Text(
                      "Lamix API",
                      style: TextStyle(color: VynoraTheme.textPrimary, fontSize: isSmall ? 15 : 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      usingDefault ? "Using shared default token" : "Using your custom token",
                      style: TextStyle(
                        color: usingDefault ? const Color(0xFF4DD0E1) : VynoraTheme.success,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (_lamixJustSaved)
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
          const SizedBox(height: 14),

          // Info box
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF00BCD4).withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF00BCD4).withOpacity(0.2), width: 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: Color(0xFF4DD0E1), size: 14),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    usingDefault
                        ? "Lamix works out of the box with our shared token. If you want to use your own Lamix account data, paste your token below to override."
                        : "Your own token is active. Clear the field to revert to Vynora's shared token.",
                    style: const TextStyle(color: Color(0xFF4DD0E1), fontSize: 10, height: 1.5),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Label
          const Text(
            "OPTIONAL: YOUR OWN LAMIX TOKEN",
            style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2),
          ),
          const SizedBox(height: 8),

          TextField(
            controller: _lamixController,
            style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText: usingDefault ? "Paste your token to override (optional)" : "Your custom Lamix token",
              hintStyle: const TextStyle(color: VynoraTheme.textMuted, fontSize: 12),
              prefixIcon: const Icon(Icons.vpn_key_outlined, color: VynoraTheme.textSecondary, size: 18),
              suffixIcon: _lamixController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        _lamixController.clear();
                        _saveLamixNow();
                        setState(() {});
                      },
                      child: const Icon(Icons.close, color: VynoraTheme.textSecondary, size: 18),
                    )
                  : null,
            ),
            onChanged: (_) {
              setState(() {});
              _scheduleLamixSave();
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00BCD4).withOpacity(0.15),
                foregroundColor: const Color(0xFF4DD0E1),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                side: BorderSide(color: const Color(0xFF00BCD4).withOpacity(0.3), width: 1),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              ),
              onPressed: () {
                _saveLamixNow();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(_lamixController.text.isEmpty
                        ? "Reverted to Vynora's default Lamix token"
                        : "Custom Lamix token saved"),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: VynoraTheme.success,
                    duration: const Duration(seconds: 2),
                  ),
                );
                setState(() => _lamixJustSaved = true);
                Future.delayed(const Duration(seconds: 1), () {
                  if (mounted) setState(() => _lamixJustSaved = false);
                });
              },
              icon: const Icon(Icons.save, size: 16),
              label: Text(
                _lamixController.text.isEmpty ? "Use Default Token" : "Save Custom Token",
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============ STATUS CARD ============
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
                "Active API Status",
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
            child: Column(
              children: [
                _buildStatusRow(
                  "Zebra / MK",
                  _isCustom
                      ? (_keyController.text.isEmpty ? "Not set" : "${_maskKey(_keyController.text)} (${_keyController.text.length} chars)")
                      : "Default API (from app)",
                  (_isCustom ? _keyController.text.isNotEmpty : true),
                ),
                const SizedBox(height: 10),
                _buildStatusRow(
                  "Lamix",
                  appState.usingDefaultLamix
                      ? "Shared default (Vynora)"
                      : "${_maskKey(appState.lamixToken)} (${appState.lamixToken.length} chars)",
                  true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "All tokens stored permanently on this device. Nothing lost after closing the app.",
            style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(String label, String value, bool isOk) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(label, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
        ),
        Icon(isOk ? Icons.check_circle : Icons.error_outline, color: isOk ? VynoraTheme.success : VynoraTheme.warning, size: 12),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontFamily: 'monospace'),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  String _maskKey(String key) {
    if (key.length <= 8) return '••••';
    return '${key.substring(0, 6)}••••${key.substring(key.length - 4)}';
  }

  // ============ INFO CARD ============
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
                "Where to get API Keys",
                style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            "• ZebraSMS: api.zebrasms.com → Developer API\n"
            "• MKNetwork: v1mknetwork.com → API Access\n"
            "• Lamix: panel.lamix.org → REST API (optional, default is provided)",
            style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11, height: 1.6),
          ),
        ],
      ),
    );
  }
}
