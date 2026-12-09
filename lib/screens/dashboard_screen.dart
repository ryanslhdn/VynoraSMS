import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../utils/theme.dart';
import 'settings_screen.dart';

// Responsive breakpoints
class _Break {
  static const double small = 360;
  static const double large = 600;
  static const double tablet = 900;
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _rangeController = TextEditingController();

  @override
  void dispose() {
    _rangeController.dispose();
    super.dispose();
  }

  // ============ RESPONSIVE HELPERS ============
  double _hp(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w < _Break.small) return 12;
    if (w < _Break.large) return 20;
    if (w < _Break.tablet) return 28;
    return 40;
  }

  double _contentMaxWidth(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w >= _Break.large) return 560;
    return double.infinity;
  }

  bool _isSmall(BuildContext context) => MediaQuery.of(context).size.width < _Break.small;

  double _cardPadding(BuildContext context) {
    if (_isSmall(context)) return 14;
    return 20;
  }

  double _activeCardPadding(BuildContext context) {
    if (_isSmall(context)) return 16;
    return 22;
  }

  double _titleSize(BuildContext context) {
    if (_isSmall(context)) return 19;
    return 22;
  }

  double _logoSize(BuildContext context) {
    if (_isSmall(context)) return 46;
    return 52;
  }

  double _getBtnHeight(BuildContext context) {
    if (_isSmall(context)) return 48;
    return 54;
  }

  double _otpSize(BuildContext context) {
    if (_isSmall(context)) return 22;
    return 26;
  }

  double _numberSize(BuildContext context) {
    if (_isSmall(context)) return 16;
    return 18;
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final hp = _hp(context);
    final maxWidth = _contentMaxWidth(context);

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
          child: RefreshIndicator(
            color: VynoraTheme.primary,
            backgroundColor: VynoraTheme.bgCard,
            onRefresh: () async => await appState.fetchPlatforms(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: hp, vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 24),
                      _buildServerSelector(appState),
                      const SizedBox(height: 20),
                      if (appState.selectedServer == 'ZebraSMS') ...[
                        _buildZebraSenderField(appState),
                        const SizedBox(height: 12),
                        _buildZebraRangeField(appState),
                      ] else ...[
                        _buildMkRangeField(appState),
                      ],
                      const SizedBox(height: 16),
                      _buildRangeInput(appState),
                      const SizedBox(height: 20),
                      _buildActiveSession(appState),
                      const SizedBox(height: 24),
                      _buildLiveLogs(appState),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============ HEADER ============
  Widget _buildHeader(BuildContext context) {
    final logoSize = _logoSize(context);
    return Row(
      children: [
        Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            gradient: VynoraTheme.primaryGradient,
            borderRadius: BorderRadius.circular(logoSize * 0.3),
            boxShadow: [BoxShadow(color: VynoraTheme.primary.withOpacity(0.5), blurRadius: 24, offset: const Offset(0, 6))],
          ),
          child: Center(
            child: Text(
              "V",
              style: TextStyle(color: Colors.white, fontSize: logoSize * 0.5, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Vynora SMS",
                style: TextStyle(color: VynoraTheme.textPrimary, fontSize: _titleSize(context), fontWeight: FontWeight.bold, letterSpacing: -0.5),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              const Text(
                "SMS Panel Collection Hub",
                style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11, letterSpacing: 0.3),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: VynoraTheme.bgCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: VynoraTheme.border, width: 1),
            ),
            child: const Icon(Icons.settings_outlined, color: VynoraTheme.textPrimary, size: 22),
          ),
        ),
      ],
    );
  }

  // ============ SERVER SELECTOR ============
  Widget _buildServerSelector(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VynoraTheme.border, width: 1),
      ),
      child: Row(
        children: [
          _buildPillButton(
            label: "ZebraSMS",
            icon: Icons.cloud_outlined,
            isActive: appState.selectedServer == 'ZebraSMS',
            onTap: () {
              if (appState.selectedServer != 'ZebraSMS') {
                appState.updateSettings('ZebraSMS', appState.useCustomApi, appState.customApiKey);
              }
            },
          ),
          const SizedBox(width: 6),
          _buildPillButton(
            label: "MKNetwork",
            icon: Icons.dns_outlined,
            isActive: appState.selectedServer == 'MKNetwork',
            onTap: () {
              if (appState.selectedServer != 'MKNetwork') {
                appState.updateSettings('MKNetwork', appState.useCustomApi, appState.customApiKey);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPillButton({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: isActive ? VynoraTheme.primaryGradient : null,
            color: isActive ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isActive ? [BoxShadow(color: VynoraTheme.primary.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))] : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: isActive ? Colors.white : VynoraTheme.textSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isActive ? Colors.white : VynoraTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============ ZEBRA: SENDER ID FIELD ============
  Widget _buildZebraSenderField(AppState appState) {
    return _buildPickerField(
      label: "SENDER ID",
      hintText: appState.platforms.isEmpty ? "Loading..." : "Tap to select",
      currentDisplay: appState.selectedPlatform.isNotEmpty ? appState.selectedPlatform : "Not selected",
      onTap: appState.platforms.isEmpty
          ? null
          : () async {
              final picked = await _showVynoraPicker(
                title: "Select Sender ID",
                items: appState.platforms,
                titleBuilder: (item) => item['sender']?.toString() ?? 'Unknown',
                subtitleBuilder: (item) {
                  final ranges = item['ranges'];
                  if (ranges is List && ranges.isNotEmpty) {
                    return '${ranges.length} range${ranges.length > 1 ? "s" : ""} available';
                  }
                  return 'No ranges';
                },
                valueOf: (item) => item['sender']?.toString() ?? '',
                currentValue: appState.selectedPlatform,
              );
              if (picked != null && picked.isNotEmpty) {
                appState.setZebraPlatform(picked);
              }
            },
    );
  }

  // ============ ZEBRA: RANGE FIELD ============
  Widget _buildZebraRangeField(AppState appState) {
    final selectedPlatform = appState.platforms.firstWhere(
      (p) => p['sender']?.toString() == appState.selectedPlatform,
      orElse: () => <String, dynamic>{},
    );
    final ranges = (selectedPlatform['ranges'] is List) ? List<dynamic>.from(selectedPlatform['ranges']) : <dynamic>[];

    return _buildPickerField(
      label: "RANGE",
      hintText: ranges.isEmpty ? "Select sender first" : "Tap to select range",
      currentDisplay: appState.selectedRange.isNotEmpty ? appState.selectedRange : "Not selected",
      onTap: ranges.isEmpty
          ? null
          : () async {
              final picked = await _showVynoraPicker(
                title: "Select Range",
                items: ranges.map((r) => {'range': r.toString()}).toList(),
                titleBuilder: (item) => item['range']?.toString() ?? 'Unknown',
                valueOf: (item) => item['range']?.toString() ?? '',
                currentValue: appState.selectedRange,
              );
              if (picked != null && picked.isNotEmpty) {
                appState.setZebraRange(picked);
              }
            },
    );
  }

  // ============ MK: RANGE FIELD ============
  Widget _buildMkRangeField(AppState appState) {
    if (appState.isMkLoading) {
      return _buildCardWrapper(
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: VynoraTheme.primary)),
            SizedBox(width: 12),
            Flexible(child: Text("Loading ranges...", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 12))),
          ],
        ),
      );
    }

    if (appState.mkError.isNotEmpty) {
      return Container(
        padding: EdgeInsets.all(_cardPadding(context)),
        decoration: BoxDecoration(
          color: VynoraTheme.error.withOpacity(0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: VynoraTheme.error.withOpacity(0.3), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.error_outline, color: VynoraTheme.error, size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text("Could not load ranges", style: TextStyle(color: VynoraTheme.error, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: appState.mkError));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Error copied"), duration: Duration(seconds: 1)),
                    );
                  },
                  child: const Icon(Icons.copy, color: VynoraTheme.error, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: VynoraTheme.bgDark, borderRadius: BorderRadius.circular(8)),
              child: SelectableText(
                appState.mkError,
                style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontFamily: 'monospace', height: 1.5),
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => appState.fetchPlatforms(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: VynoraTheme.error.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh, color: VynoraTheme.error, size: 14),
                    SizedBox(width: 4),
                    Text("Retry", style: TextStyle(color: VynoraTheme.error, fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (appState.mkRanges.isEmpty) {
      return _buildInfoCard("No ranges available. Pull down to refresh.", Icons.inbox_outlined, VynoraTheme.textMuted);
    }

    final items = appState.mkRanges;

    return Container(
      padding: EdgeInsets.all(_cardPadding(context)),
      decoration: BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VynoraTheme.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "RANGE",
                style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => appState.fetchPlatforms(),
                child: const Row(
                  children: [
                    Icon(Icons.refresh, color: VynoraTheme.primaryLight, size: 12),
                    SizedBox(width: 3),
                    Text("Refresh", style: TextStyle(color: VynoraTheme.primaryLight, fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () async {
              final picked = await _showVynoraPicker(
                title: "Select Range (${items.length})",
                items: items,
                titleBuilder: (item) => item['country']?.toString() ?? item['range']?.toString() ?? 'Unknown',
                subtitleBuilder: (item) {
                  final op = item['operator']?.toString() ?? '';
                  final platforms = item['supported_platforms'];
                  String platformStr = '';
                  if (item['all_platforms'] == true) {
                    platformStr = 'All Platforms';
                  } else if (platforms is List && platforms.isNotEmpty) {
                    platformStr = platforms.join(', ');
                  }
                  if (op.isNotEmpty && platformStr.isNotEmpty) return '$op • $platformStr';
                  if (op.isNotEmpty) return op;
                  if (platformStr.isNotEmpty) return platformStr;
                  return 'No extra info';
                },
                trailingBuilder: (item) => (item['health']?.toString() ?? '').toUpperCase(),
                dotColorBuilder: (item) {
                  final h = item['health']?.toString() ?? 'idle';
                  return h == 'excellent' ? VynoraTheme.success : h == 'good' ? VynoraTheme.info : VynoraTheme.textMuted;
                },
                valueOf: (item) => item['range']?.toString() ?? '',
                currentValue: appState.selectedMkRange,
              );
              if (picked != null && picked.isNotEmpty) {
                appState.setMkRange(picked);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: VynoraTheme.bgCardLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: VynoraTheme.border, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      appState.selectedMkRange.isNotEmpty ? appState.selectedMkRange : "Tap to select range",
                      style: TextStyle(
                        color: appState.selectedMkRange.isNotEmpty ? VynoraTheme.textPrimary : VynoraTheme.textMuted,
                        fontSize: 14,
                        fontFamily: 'monospace',
                        fontWeight: appState.selectedMkRange.isNotEmpty ? FontWeight.bold : FontWeight.normal,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, color: VynoraTheme.primaryLight),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardWrapper(Widget child) {
    return Container(
      padding: EdgeInsets.all(_cardPadding(context)),
      decoration: BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VynoraTheme.border, width: 1),
      ),
      child: child,
    );
  }

  // ============ GENERIC PICKER FIELD ============
  Widget _buildPickerField({
    required String label,
    required String hintText,
    required String currentDisplay,
    required VoidCallback? onTap,
  }) {
    final hasValue = currentDisplay != 'Not selected' && currentDisplay != 'Loading...';
    return Container(
      padding: EdgeInsets.all(_cardPadding(context)),
      decoration: BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VynoraTheme.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: onTap == null ? VynoraTheme.bgDark.withOpacity(0.5) : VynoraTheme.bgCardLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: VynoraTheme.border, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      hasValue ? currentDisplay : hintText,
                      style: TextStyle(
                        color: hasValue ? VynoraTheme.textPrimary : VynoraTheme.textMuted,
                        fontSize: 14,
                        fontFamily: 'monospace',
                        fontWeight: hasValue ? FontWeight.bold : FontWeight.normal,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onTap != null)
                    const Icon(Icons.keyboard_arrow_down, color: VynoraTheme.primaryLight)
                  else
                    const Icon(Icons.lock_outline, color: VynoraTheme.textMuted, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============ MODAL PICKER ============
  Future<String?> _showVynoraPicker({
    required String title,
    required List<Map<String, dynamic>> items,
    required String Function(Map<String, dynamic>) titleBuilder,
    String Function(Map<String, dynamic>)? subtitleBuilder,
    String Function(Map<String, dynamic>)? trailingBuilder,
    Color Function(Map<String, dynamic>)? dotColorBuilder,
    required String Function(Map<String, dynamic>) valueOf,
    String? currentValue,
  }) async {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _VynoraPickerSheet(
          title: title,
          items: items,
          titleBuilder: titleBuilder,
          subtitleBuilder: subtitleBuilder,
          trailingBuilder: trailingBuilder,
          dotColorBuilder: dotColorBuilder,
          valueOf: valueOf,
          currentValue: currentValue,
        );
      },
    );
  }

  Widget _buildInfoCard(String message, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 16),
      decoration: BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VynoraTheme.border, width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 36),
          const SizedBox(height: 8),
          Text(message, style: TextStyle(color: color, fontSize: 12), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  // ============ RANGE INPUT + GET NUMBER ============
  Widget _buildRangeInput(AppState appState) {
    String hintText = "Enter custom range (e.g. 23762XXX)";
    if (appState.selectedServer == 'ZebraSMS' && appState.selectedRange.isNotEmpty) {
      hintText = appState.selectedRange;
    } else if (appState.selectedServer == 'MKNetwork' && appState.selectedMkRange.isNotEmpty) {
      hintText = appState.selectedMkRange;
    }
    if (hintText == 'null' || hintText.isEmpty) {
      hintText = "Enter custom range";
    }

    return Container(
      padding: EdgeInsets.all(_cardPadding(context)),
      decoration: BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: VynoraTheme.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text("CUSTOM RANGE", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: VynoraTheme.primary.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
                child: const Text("OPTIONAL", style: TextStyle(color: VynoraTheme.primaryLight, fontSize: 8, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _rangeController,
            style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(color: VynoraTheme.textMuted, fontSize: 12),
              prefixIcon: const Icon(Icons.tag, color: VynoraTheme.textSecondary, size: 20),
              suffixIcon: _rangeController.text.isNotEmpty
                  ? GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _rangeController.clear();
                        setState(() {});
                      },
                      child: const Icon(Icons.close, color: VynoraTheme.textSecondary, size: 18),
                    )
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: _getBtnHeight(context),
            child: ElevatedButton(
              onPressed: appState.isLoading ? null : () => appState.requestNumber(_rangeController.text.trim()),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
              ),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: appState.isLoading ? null : VynoraTheme.primaryGradient,
                  color: appState.isLoading ? VynoraTheme.bgElevated : null,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: appState.isLoading ? null : [BoxShadow(color: VynoraTheme.primary.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Center(
                  child: appState.isLoading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bolt, color: Colors.white, size: _isSmall(context) ? 18 : 22),
                            const SizedBox(width: 8),
                            Text(
                              "GET NUMBER",
                              style: TextStyle(
                                fontSize: _isSmall(context) ? 14 : 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============ ACTIVE SESSION ============
  Widget _buildActiveSession(AppState appState) {
    final hasNumber = appState.currentNumber != 'No number yet' &&
        !appState.currentNumber.startsWith('Failed') &&
        !appState.currentNumber.startsWith('Requesting') &&
        !appState.currentNumber.startsWith('Please');
    final hasOtp = appState.currentOtp != 'Waiting for SMS...' && appState.currentOtp.isNotEmpty && appState.currentOtp != 'Waiting...';
    final isWaiting = appState.currentNumber == 'Requesting number...' || (hasNumber && !hasOtp);

    final statusColor = hasOtp ? VynoraTheme.success : isWaiting ? VynoraTheme.warning : VynoraTheme.textMuted;
    final statusLabel = hasOtp ? "SUCCESS" : isWaiting ? "WAITING" : "IDLE";

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [VynoraTheme.bgCardLight, VynoraTheme.bgCard]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: hasOtp ? VynoraTheme.success.withOpacity(0.4) : VynoraTheme.border, width: 1.5),
        boxShadow: hasOtp
            ? [BoxShadow(color: VynoraTheme.success.withOpacity(0.2), blurRadius: 28, spreadRadius: 2)]
            : [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Padding(
        padding: EdgeInsets.all(_activeCardPadding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _buildPulseDot(statusColor, isWaiting || hasOtp),
                    const SizedBox(width: 8),
                    Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: VynoraTheme.primary.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                  child: Text(appState.selectedServer, style: const TextStyle(color: VynoraTheme.primaryLight, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text("YOUR NUMBER", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    appState.currentNumber,
                    style: TextStyle(
                      color: VynoraTheme.textPrimary,
                      fontSize: _numberSize(context),
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                      letterSpacing: 0.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (hasNumber) _buildCopyChip(appState.currentNumber),
              ],
            ),
            const SizedBox(height: 20),
            const Text("VERIFICATION CODE", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: FadeTransition(opacity: animation, child: child)),
                    child: Container(
                      key: ValueKey(appState.currentOtp),
                      padding: hasOtp ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8) : EdgeInsets.zero,
                      decoration: hasOtp
                          ? BoxDecoration(
                              color: VynoraTheme.success.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: VynoraTheme.success.withOpacity(0.25), width: 1),
                            )
                          : null,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          appState.currentOtp,
                          style: TextStyle(
                            color: hasOtp ? VynoraTheme.success : VynoraTheme.textSecondary,
                            fontSize: hasOtp ? _otpSize(context) : 15,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                            letterSpacing: hasOtp ? 4 : 0.5,
                            fontStyle: hasOtp ? FontStyle.normal : FontStyle.italic,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (hasOtp) _buildCopyChip(appState.currentOtp, isOtp: true),
              ],
            ),
            if (appState.currentFullSms.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: VynoraTheme.bgDark.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: VynoraTheme.border, width: 1),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.message_outlined, color: VynoraTheme.textMuted, size: 14),
                    const SizedBox(width: 8),
                    Expanded(child: Text(appState.currentFullSms, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 11, height: 1.5))),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPulseDot(Color color, bool shouldPulse) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1.0),
      duration: Duration(milliseconds: shouldPulse ? 800 : 1),
      builder: (context, value, child) {
        return Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color.withOpacity(shouldPulse ? value : 1),
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: color.withOpacity(0.5 * value), blurRadius: 8, spreadRadius: 2 * value)],
          ),
        );
      },
      onEnd: shouldPulse ? () => setState(() {}) : null,
    );
  }

  Widget _buildCopyChip(String value, {bool isOtp = false}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${isOtp ? 'OTP' : 'Number'} copied to clipboard"),
            behavior: SnackBarBehavior.floating,
            backgroundColor: VynoraTheme.success,
            duration: const Duration(seconds: 1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: (isOtp ? VynoraTheme.success : VynoraTheme.primary).withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: (isOtp ? VynoraTheme.success : VynoraTheme.primary).withOpacity(0.3), width: 1),
        ),
        child: Row(
          children: [
            Icon(Icons.copy_rounded, size: 14, color: isOtp ? VynoraTheme.success : VynoraTheme.primaryLight),
            const SizedBox(width: 6),
            Text("Copy", style: TextStyle(color: isOtp ? VynoraTheme.success : VynoraTheme.primaryLight, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  // ============ LIVE LOGS ============
  Widget _buildLiveLogs(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text("LIVE LOGS", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                if (appState.liveLogs.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: VynoraTheme.success.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                    child: Text("${appState.liveLogs.length}", style: const TextStyle(color: VynoraTheme.success, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            if (appState.liveLogs.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => appState.clearLogs(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: VynoraTheme.error.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: const Text("Clear", style: TextStyle(color: VynoraTheme.error, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (appState.liveLogs.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 40),
            decoration: BoxDecoration(
              color: VynoraTheme.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: VynoraTheme.border, width: 1),
            ),
            child: const Center(
              child: Column(
                children: [
                  Icon(Icons.inbox_outlined, color: VynoraTheme.textMuted, size: 40),
                  SizedBox(height: 10),
                  Text("No OTP history yet", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 13)),
                  SizedBox(height: 4),
                  Text("New OTPs will appear here", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10)),
                ],
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: appState.liveLogs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final log = appState.liveLogs[index];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: VynoraTheme.bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: VynoraTheme.border, width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: VynoraTheme.success.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.check_circle, color: VynoraTheme.success, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.number,
                            style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text("${log.server} • ${log.time}", style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 10)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      log.pureOtp,
                      style: const TextStyle(color: VynoraTheme.success, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'monospace', letterSpacing: 2),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

// ============ PICKER SHEET WIDGET (RESPONSIVE) ============
class _VynoraPickerSheet extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> items;
  final String Function(Map<String, dynamic>) titleBuilder;
  final String Function(Map<String, dynamic>)? subtitleBuilder;
  final String Function(Map<String, dynamic>)? trailingBuilder;
  final Color Function(Map<String, dynamic>)? dotColorBuilder;
  final String Function(Map<String, dynamic>) valueOf;
  final String? currentValue;

  const _VynoraPickerSheet({
    required this.title,
    required this.items,
    required this.titleBuilder,
    this.subtitleBuilder,
    this.trailingBuilder,
    this.dotColorBuilder,
    required this.valueOf,
    this.currentValue,
  });

  @override
  State<_VynoraPickerSheet> createState() => _VynoraPickerSheetState();
}

class _VynoraPickerSheetState extends State<_VynoraPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  late List<Map<String, dynamic>> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = widget.items;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filter(String query) {
    setState(() {
      if (query.isEmpty) {
        _filtered = widget.items;
      } else {
        final q = query.toLowerCase();
        _filtered = widget.items.where((item) {
          final title = widget.titleBuilder(item).toLowerCase();
          final subtitle = (widget.subtitleBuilder?.call(item) ?? '').toLowerCase();
          final value = widget.valueOf(item).toLowerCase();
          return title.contains(q) || subtitle.contains(q) || value.contains(q);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;
    final horizontalPad = isSmallScreen ? 16.0 : 20.0;
    final sheetHeight = MediaQuery.of(context).size.height * 0.75;

    return Container(
      height: sheetHeight,
      decoration: const BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: VynoraTheme.border, borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(horizontalPad, 16, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: TextStyle(color: VynoraTheme.textPrimary, fontSize: isSmallScreen ? 16 : 17, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: VynoraTheme.textSecondary),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                child: TextField(
                  controller: _searchController,
                  onChanged: _filter,
                  style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: "Search...",
                    hintStyle: const TextStyle(color: VynoraTheme.textMuted, fontSize: 13),
                    prefixIcon: const Icon(Icons.search, color: VynoraTheme.textSecondary, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              _filter('');
                            },
                            child: const Icon(Icons.close, color: VynoraTheme.textSecondary, size: 18),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "${_filtered.length} item${_filtered.length > 1 ? 's' : ''}",
                      style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 11),
                    ),
                    if (_filtered.length < widget.items.length)
                      Text(
                        "of ${widget.items.length}",
                        style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 11),
                      ),
                  ],
                ),
              ),
              const Divider(color: VynoraTheme.border, height: 1),
              Expanded(
                child: _filtered.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off, color: VynoraTheme.textMuted, size: 40),
                            SizedBox(height: 8),
                            Text("No results", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 13)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _filtered.length,
                        itemBuilder: (ctx, index) {
                          final item = _filtered[index];
                          final value = widget.valueOf(item);
                          final isSelected = widget.currentValue == value;
                          final dotColor = widget.dotColorBuilder?.call(item);
                          final subtitle = widget.subtitleBuilder?.call(item);
                          final trailing = widget.trailingBuilder?.call(item);
                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => Navigator.pop(context, value),
                              child: Container(
                                padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 14),
                                decoration: BoxDecoration(
                                  color: isSelected ? VynoraTheme.primary.withOpacity(0.12) : null,
                                  border: Border(bottom: BorderSide(color: VynoraTheme.border.withOpacity(0.3), width: 0.5)),
                                ),
                                child: Row(
                                  children: [
                                    if (dotColor != null) ...[
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: dotColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [BoxShadow(color: dotColor.withOpacity(0.5), blurRadius: 4)],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                    ],
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            widget.titleBuilder(item),
                                            style: TextStyle(
                                              color: VynoraTheme.textPrimary,
                                              fontSize: isSmallScreen ? 13 : 14,
                                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (subtitle != null && subtitle.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 2),
                                              child: Text(
                                                subtitle,
                                                style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 11, fontFamily: 'monospace'),
                                                overflow: TextOverflow.ellipsis,
                                                maxLines: 1,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (trailing != null && trailing.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(left: 8),
                                        child: Text(
                                          trailing,
                                          style: TextStyle(
                                            color: dotColor ?? VynoraTheme.textMuted,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                    if (isSelected) ...[
                                      const SizedBox(width: 8),
                                      const Icon(Icons.check_circle, color: VynoraTheme.primaryLight, size: 18),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
