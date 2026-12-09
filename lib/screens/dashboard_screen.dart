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

  @override
  void dispose() {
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
            colors: [
              Color(0xFF1A0F2E),
              VynoraTheme.bgDark,
              VynoraTheme.bgDark,
            ],
            stops: [0.0, 0.3, 1.0],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                const SizedBox(height: 24),
                _buildServerSelector(appState),
                const SizedBox(height: 20),
                if (appState.selectedServer == 'ZebraSMS' && appState.platforms.isNotEmpty)
                  _buildPlatformSelector(appState),
                if (appState.selectedServer == 'ZebraSMS' && appState.platforms.isNotEmpty)
                  const SizedBox(height: 20),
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
    );
  }

  // ============ HEADER ============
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
            boxShadow: [
              BoxShadow(
                color: VynoraTheme.primary.withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: Text(
              "V",
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Vynora SMS",
                style: TextStyle(
                  color: VynoraTheme.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 2),
              Text(
                "SMS Panel Collection Hub",
                style: TextStyle(
                  color: VynoraTheme.textSecondary,
                  fontSize: 12,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ),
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

  // ============ SERVER SELECTOR (PILLS) ============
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
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: isActive ? VynoraTheme.primaryGradient : null,
            color: isActive ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: VynoraTheme.primary.withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isActive ? Colors.white : VynoraTheme.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : VynoraTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============ PLATFORM SELECTOR (CHIPS) ============
  Widget _buildPlatformSelector(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            "PILIH PLATFORM",
            style: TextStyle(
              color: VynoraTheme.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: appState.platforms.length,
            itemBuilder: (context, index) {
              final p = appState.platforms[index];
              final isActive = appState.selectedPlatform == p['sender'];
              return GestureDetector(
                onTap: () => appState.setPlatform(p['sender'], p['ranges'][0]),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: isActive ? VynoraTheme.primaryGradient : null,
                    color: isActive ? null : VynoraTheme.bgCard,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isActive ? Colors.transparent : VynoraTheme.border,
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      p['sender'].toString(),
                      style: TextStyle(
                        color: isActive ? Colors.white : VynoraTheme.textSecondary,
                        fontSize: 13,
                        fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ============ RANGE INPUT + GET NUMBER ============
  Widget _buildRangeInput(AppState appState) {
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
          const Text(
            "CUSTOM RANGE (OPSIONAL)",
            style: TextStyle(
              color: VynoraTheme.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _rangeController,
            style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 15),
            decoration: InputDecoration(
              hintText: appState.selectedRange.isNotEmpty 
                  ? appState.selectedRange 
                  : "Contoh: 23762XXX",
              hintStyle: const TextStyle(color: VynoraTheme.textMuted, fontSize: 14),
              prefixIcon: const Icon(Icons.tag, color: VynoraTheme.textSecondary, size: 20),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: appState.isLoading
                  ? null
                  : () {
                      final range = _rangeController.text.trim();
                      appState.requestNumber(range.isNotEmpty ? range : appState.selectedRange);
                    },
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ).copyWith(
                backgroundColor: WidgetStateProperty.all(Colors.transparent),
                shadowColor: WidgetStateProperty.all(Colors.transparent),
              ),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: appState.isLoading ? null : VynoraTheme.primaryGradient,
                  color: appState.isLoading ? VynoraTheme.bgElevated : null,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: appState.isLoading
                      ? null
                      : [
                          BoxShadow(
                            color: VynoraTheme.primary.withOpacity(0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                ),
                child: Center(
                  child: appState.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bolt, color: Colors.white, size: 22),
                            SizedBox(width: 8),
                            Text(
                              "GET NUMBER",
                              style: TextStyle(
                                fontSize: 16,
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

  // ============ ACTIVE SESSION CARD ============
  Widget _buildActiveSession(AppState appState) {
    final hasNumber = appState.currentNumber != 'Belum ada nomor' &&
        !appState.currentNumber.startsWith('Gagal') &&
        !appState.currentNumber.startsWith('Meminta');
    final hasOtp = appState.currentOtp != 'Waiting for SMS...' &&
        appState.currentOtp.isNotEmpty &&
        appState.currentOtp != 'Waiting...';
    final isWaiting = appState.currentNumber == 'Meminta nomor...' ||
        (hasNumber && !hasOtp);

    final statusColor = hasOtp
        ? VynoraTheme.success
        : isWaiting
            ? VynoraTheme.warning
            : VynoraTheme.textMuted;
    final statusLabel = hasOtp
        ? "SUCCESS"
        : isWaiting
            ? "WAITING"
            : "IDLE";

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            VynoraTheme.bgCardLight,
            VynoraTheme.bgCard,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: hasOtp ? VynoraTheme.success.withOpacity(0.3) : VynoraTheme.border,
          width: 1.5,
        ),
        boxShadow: hasOtp
            ? [
                BoxShadow(
                  color: VynoraTheme.success.withOpacity(0.15),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _buildPulseDot(statusColor, isWaiting || hasOtp),
                    const SizedBox(width: 8),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: VynoraTheme.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    appState.selectedServer,
                    style: const TextStyle(
                      color: VynoraTheme.primaryLight,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // Number
            const Text(
              "YOUR NUMBER",
              style: TextStyle(
                color: VynoraTheme.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    appState.currentNumber,
                    style: const TextStyle(
                      color: VynoraTheme.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                if (hasNumber)
                  _buildCopyChip(appState.currentNumber),
              ],
            ),
            const SizedBox(height: 22),
            
            // OTP
            const Text(
              "VERIFICATION CODE",
              style: TextStyle(
                color: VynoraTheme.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    transitionBuilder: (child, animation) {
                      return ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      );
                    },
                    child: Text(
                      appState.currentOtp,
                      key: ValueKey(appState.currentOtp),
                      style: TextStyle(
                        color: hasOtp ? VynoraTheme.success : VynoraTheme.textSecondary,
                        fontSize: hasOtp ? 36 : 20,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        letterSpacing: hasOtp ? 6 : 0.5,
                        fontStyle: hasOtp ? FontStyle.normal : FontStyle.italic,
                      ),
                    ),
                  ),
                ),
                if (hasOtp)
                  _buildCopyChip(appState.currentOtp, isOtp: true),
              ],
            ),
            
            // Full SMS
            if (appState.currentFullSms.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: VynoraTheme.bgDark.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: VynoraTheme.border, width: 1),
                ),
                child: Text(
                  appState.currentFullSms,
                  style: const TextStyle(
                    color: VynoraTheme.textSecondary,
                    fontSize: 11,
                    height: 1.5,
                  ),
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
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.5 * value),
                blurRadius: 8,
                spreadRadius: 2 * value,
              ),
            ],
          ),
        );
      },
      onEnd: shouldPulse
          ? () => setState(() {})
          : null,
    );
  }

  Widget _buildCopyChip(String value, {bool isOtp = false}) {
    return GestureDetector(
      onTap: () {
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${isOtp ? 'OTP' : 'Nomor'} berhasil disalin"),
            behavior: SnackBarBehavior.floating,
            backgroundColor: VynoraTheme.success,
            duration: const Duration(seconds: 1),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: (isOtp ? VynoraTheme.success : VynoraTheme.primary).withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: (isOtp ? VynoraTheme.success : VynoraTheme.primary).withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.copy_rounded,
              size: 14,
              color: isOtp ? VynoraTheme.success : VynoraTheme.primaryLight,
            ),
            const SizedBox(width: 6),
            Text(
              "Copy",
              style: TextStyle(
                color: isOtp ? VynoraTheme.success : VynoraTheme.primaryLight,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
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
            const Text(
              "LIVE LOGS",
              style: TextStyle(
                color: VynoraTheme.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            if (appState.liveLogs.isNotEmpty)
              GestureDetector(
                onTap: () => appState.clearLogs(),
                child: const Text(
                  "Clear",
                  style: TextStyle(
                    color: VynoraTheme.error,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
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
                  Text(
                    "Belum ada riwayat OTP",
                    style: TextStyle(color: VynoraTheme.textMuted, fontSize: 13),
                  ),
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
                      decoration: BoxDecoration(
                        color: VynoraTheme.success.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.check_circle, color: VynoraTheme.success, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.number,
                            style: const TextStyle(
                              color: VynoraTheme.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "${log.server} • ${log.time}",
                            style: const TextStyle(
                              color: VynoraTheme.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      log.pureOtp,
                      style: const TextStyle(
                        color: VynoraTheme.success,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        letterSpacing: 2,
                      ),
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
