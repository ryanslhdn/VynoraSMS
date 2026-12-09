import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../utils/theme.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _rangeController = TextEditingController();
  late AppState _appState;

  @override
  void initState() {
    super.initState();
    // Safety: pastikan setiap notifyListeners trigger rebuild
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _appState = context.read<AppState>();
      _appState.addListener(_onStateChange);
    });
  }

  void _onStateChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    try {
      _appState.removeListener(_onStateChange);
    } catch (_) {}
    _rangeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 28),
                  _buildStepHeader("STEP 1", "Choose Server"),
                  const SizedBox(height: 12),
                  _buildServerSelector(appState),
                  const SizedBox(height: 24),
                  _buildStepHeader("STEP 2", "Select Range"),
                  const SizedBox(height: 12),
                  if (appState.selectedServer == 'ZebraSMS')
                    _buildZebraPlatformSection(appState)
                  else
                    _buildMkRangeSection(appState),
                  const SizedBox(height: 24),
                  _buildStepHeader("STEP 3", "Get Number"),
                  const SizedBox(height: 12),
                  _buildRangeInput(appState),
                  const SizedBox(height: 24),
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
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            gradient: VynoraTheme.primaryGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: VynoraTheme.primary.withOpacity(0.5), blurRadius: 24, offset: const Offset(0, 6))],
          ),
          child: const Center(
            child: Text("V", style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Vynora SMS", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: -0.5)),
              SizedBox(height: 2),
              Text("SMS Panel Collection Hub", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 12, letterSpacing: 0.3)),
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

  Widget _buildStepHeader(String step, String title) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: VynoraTheme.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: VynoraTheme.primary.withOpacity(0.3), width: 1),
          ),
          child: Text(step, style: const TextStyle(color: VynoraTheme.primaryLight, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
        ),
        const SizedBox(width: 10),
        Text(title, style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildServerSelector(AppState appState) {
    return Row(
      children: [
        Expanded(
          child: _buildServerCard(
            "ZebraSMS", "api.zebrasms.com", Icons.cloud_outlined,
            appState.selectedServer == 'ZebraSMS',
            () {
              if (appState.selectedServer != 'ZebraSMS') {
                appState.updateSettings('ZebraSMS', appState.useCustomApi, appState.customApiKey);
              }
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildServerCard(
            "MKNetwork", "v1mknetwork.com", Icons.dns_outlined,
            appState.selectedServer == 'MKNetwork',
            () {
              if (appState.selectedServer != 'MKNetwork') {
                appState.updateSettings('MKNetwork', appState.useCustomApi, appState.customApiKey);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildServerCard(String title, String subtitle, IconData icon, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: isActive ? VynoraTheme.primaryGradient : null,
          color: isActive ? null : VynoraTheme.bgCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: isActive ? Colors.transparent : VynoraTheme.border, width: 1.5),
          boxShadow: isActive ? [BoxShadow(color: VynoraTheme.primary.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 6))] : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 22, color: isActive ? Colors.white : VynoraTheme.textSecondary),
                if (isActive)
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.check, color: VynoraTheme.primary, size: 12),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(title, style: TextStyle(color: isActive ? Colors.white : VynoraTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(subtitle, style: TextStyle(color: isActive ? Colors.white70 : VynoraTheme.textMuted, fontSize: 10, fontFamily: 'monospace')),
          ],
        ),
      ),
    );
  }

  Widget _buildZebraPlatformSection(AppState appState) {
    if (appState.platforms.isEmpty) {
      return _buildEmptyState("Loading platforms...", Icons.hourglass_empty);
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VynoraTheme.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Available platforms from ZebraSMS:", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: appState.platforms.map((p) {
              final isActive = appState.selectedPlatform == p['sender'].toString();
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => appState.setPlatform(p['sender'].toString(), p['ranges'][0].toString()),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: isActive ? VynoraTheme.primaryGradient : null,
                    color: isActive ? null : VynoraTheme.bgCardLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isActive ? Colors.transparent : VynoraTheme.border, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(p['sender'].toString(), style: TextStyle(color: isActive ? Colors.white : VynoraTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(p['ranges'][0].toString(), style: TextStyle(color: isActive ? Colors.white70 : VynoraTheme.textMuted, fontSize: 9, fontFamily: 'monospace')),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ============ MK RANGE SECTION (FIXED: Column + HitTestBehavior) ============
  Widget _buildMkRangeSection(AppState appState) {
    // Loading
    if (appState.isMkLoading) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: VynoraTheme.bgCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: VynoraTheme.border, width: 1),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: VynoraTheme.primary)),
            SizedBox(width: 12),
            Text("Loading ranges from MKNetwork...", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 12)),
          ],
        ),
      );
    }

    // Error
    if (appState.mkError.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: VynoraTheme.error.withOpacity(0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: VynoraTheme.error.withOpacity(0.3), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.error_outline, color: VynoraTheme.error, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text("Could not load ranges", style: TextStyle(color: VynoraTheme.error, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(appState.mkError, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 11)),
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

    // Empty
    if (appState.mkRanges.isEmpty) {
      return _buildEmptyState("No ranges available. Tap to refresh.", Icons.inbox_outlined);
    }

    // List - PAKAI COLUMN (bukan ListView)
    return Container(
      padding: const EdgeInsets.all(14),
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
              Text("${appState.mkRanges.length} ranges available", style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 11)),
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
          // COLUMN, BUKAN LISTVIEW
          ...appState.mkRanges.map((r) {
            final isActive = appState.selectedMkRange == r['range'].toString();
            final health = r['health']?.toString() ?? 'idle';
            final healthColor = health == 'excellent'
                ? VynoraTheme.success
                : health == 'good'
                    ? VynoraTheme.info
                    : VynoraTheme.textMuted;

            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    appState.setMkRange(r['range'].toString());
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: isActive ? VynoraTheme.primaryGradient : null,
                      color: isActive ? null : VynoraTheme.bgCardLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isActive ? Colors.transparent : VynoraTheme.border, width: 1),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isActive ? Colors.white : healthColor,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: (isActive ? Colors.white : healthColor).withOpacity(0.5), blurRadius: 6)],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r['country']?.toString() ?? 'Unknown',
                                style: TextStyle(color: isActive ? Colors.white : VynoraTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Text(
                                    r['range']?.toString() ?? '',
                                    style: TextStyle(color: isActive ? Colors.white70 : VynoraTheme.textMuted, fontSize: 10, fontFamily: 'monospace'),
                                  ),
                                  if (r['operator'] != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      "• ${r['operator']}",
                                      style: TextStyle(color: isActive ? Colors.white60 : VynoraTheme.textMuted, fontSize: 10),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        Text(
                          health.toUpperCase(),
                          style: TextStyle(color: isActive ? Colors.white70 : healthColor, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                        ),
                        if (isActive) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.check_circle, color: Colors.white, size: 16),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 30),
      decoration: BoxDecoration(
        color: VynoraTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VynoraTheme.border, width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, color: VynoraTheme.textMuted, size: 36),
          const SizedBox(height: 8),
          Text(message, style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 12), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildRangeInput(AppState appState) {
    final hintRange = appState.selectedServer == 'ZebraSMS' ? appState.selectedRange : appState.selectedMkRange;

    return Container(
      padding: const EdgeInsets.all(20),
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
              const Text("CUSTOM RANGE", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              const SizedBox(width: 6),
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
              hintText: hintRange.isNotEmpty ? hintRange : "Leave empty to use selection above",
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
            height: 54,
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
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bolt, color: Colors.white, size: 22),
                            SizedBox(width: 8),
                            Text("GET NUMBER", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1)),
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
        padding: const EdgeInsets.all(22),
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
                  child: Text(appState.currentNumber, style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'monospace', letterSpacing: 0.5)),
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
                      child: Text(
                        appState.currentOtp,
                        style: TextStyle(
                          color: hasOtp ? VynoraTheme.success : VynoraTheme.textSecondary,
                          fontSize: hasOtp ? 26 : 15,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          letterSpacing: hasOtp ? 4 : 0.5,
                          fontStyle: hasOtp ? FontStyle.normal : FontStyle.italic,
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
                    Expanded(
                      child: Text(appState.currentFullSms, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 11, height: 1.5)),
                    ),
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

  Widget _buildLiveLogs(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text("LIVE LOGS", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                const SizedBox(width: 8),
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
                          Text(log.number, style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                          const SizedBox(height: 2),
                          Text("${log.server} • ${log.time}", style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 10)),
                        ],
                      ),
                    ),
                    Text(log.pureOtp, style: const TextStyle(color: VynoraTheme.success, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'monospace', letterSpacing: 2)),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
