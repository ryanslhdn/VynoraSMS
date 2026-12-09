import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models/lamix_number.dart';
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
    final screenWidth = MediaQuery.of(context).size.width;
    final hp = screenWidth < 360 ? 12.0 : (screenWidth < 600 ? 20.0 : 28.0);
    final maxWidth = screenWidth >= 600 ? 560.0 : double.infinity;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF130A26), Color(0xFF0A0518), Color(0xFF05020D)],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: hp, vertical: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(context),
                    const SizedBox(height: 28),
                    _buildServerSelector(appState),
                    const SizedBox(height: 24),
                    if (appState.selectedServer == 'ZebraSMS') ...[
                      _buildZebraSenderField(appState),
                      const SizedBox(height: 14),
                      _buildZebraRangeField(appState),
                      const SizedBox(height: 18),
                      _buildRangeInput(appState),
                    ] else if (appState.selectedServer == 'MKNetwork') ...[
                      _buildMkRangeField(appState),
                      const SizedBox(height: 18),
                      _buildRangeInput(appState),
                    ] else ...[
                      _buildLamixPanel(appState),
                    ],
                    const SizedBox(height: 24),
                    _buildActiveSession(appState),
                    const SizedBox(height: 28),
                    _buildLiveLogs(appState),
                    const SizedBox(height: 40),
                  ],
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
    return Row(
      children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFA855F7), Color(0xFF6D28D9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.5), blurRadius: 20, spreadRadius: 2, offset: const Offset(0, 8)),
            ],
          ),
          child: const Center(
            child: Text("V", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -1)),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Vynora SMS",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "SMS Panel Collection Hub",
                style: TextStyle(
                  color: VynoraTheme.textSecondary.withOpacity(0.8),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                ),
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
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
            ),
            child: const Icon(Icons.settings_outlined, color: Colors.white, size: 22),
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
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
      ),
      child: Row(
        children: [
          Expanded(child: _buildPill("Zebra", Icons.cloud_outlined, appState.selectedServer == 'ZebraSMS', () {
            if (appState.selectedServer != 'ZebraSMS') appState.updateSettings('ZebraSMS', appState.useCustomApi, appState.customApiKey);
          })),
          const SizedBox(width: 6),
          Expanded(child: _buildPill("MK", Icons.dns_outlined, appState.selectedServer == 'MKNetwork', () {
            if (appState.selectedServer != 'MKNetwork') appState.updateSettings('MKNetwork', appState.useCustomApi, appState.customApiKey);
          })),
          const SizedBox(width: 6),
          Expanded(child: _buildPill("Lamix", Icons.terminal, appState.selectedServer == 'LamixSMS', () {
            if (appState.selectedServer != 'LamixSMS') appState.updateSettings('LamixSMS', appState.useCustomApi, appState.customApiKey);
          })),
        ],
      ),
    );
  }

  Widget _buildPill(String label, IconData icon, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          gradient: isActive ? VynoraTheme.primaryGradient : null,
          color: isActive ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: isActive ? [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))] : null,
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
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============ LAMIX PANEL ============
  Widget _buildLamixPanel(AppState appState) {
    final hasPool = appState.lamixPool.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF00BCD4).withOpacity(0.15),
                Colors.white.withOpacity(0.02),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF00BCD4).withOpacity(0.3), width: 1.5),
            boxShadow: [
              BoxShadow(color: const Color(0xFF00BCD4).withOpacity(0.1), blurRadius: 30, spreadRadius: 5),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF00BCD4), Color(0xFF0097A7)]),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [BoxShadow(color: const Color(0xFF00BCD4).withOpacity(0.4), blurRadius: 12)],
                    ),
                    child: const Icon(Icons.terminal, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Lamix Pool", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        SizedBox(height: 2),
                        Text("Random pick from your pool", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: const Color(0xFF00BCD4).withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                    child: Text("${appState.lamixPool.length}", style: const TextStyle(color: Color(0xFF4DD0E1), fontSize: 14, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              if (appState.usingDefaultLamix) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xFF00BCD4).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Color(0xFF4DD0E1), size: 14),
                      SizedBox(width: 8),
                      Expanded(child: Text("Using Vynora's shared Lamix API", style: TextStyle(color: Color(0xFF4DD0E1), fontSize: 11))),
                    ],
                  ),
                ),
              ],
              if (appState.lamixImportError.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.withOpacity(0.3))),
                  child: Text(appState.lamixImportError, style: const TextStyle(color: Colors.redAccent, fontSize: 11)),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: appState.isLamixImporting
                      ? null
                      : () async {
                          if (hasPool) {
                            await _handleLamixGetNumber(appState);
                          } else {
                            await _handleLamixImport(appState);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: appState.isLamixImporting ? null : const LinearGradient(colors: [Color(0xFF00BCD4), Color(0xFF0097A7)]),
                      color: appState.isLamixImporting ? Colors.white10 : null,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: appState.isLamixImporting ? null : [BoxShadow(color: const Color(0xFF00BCD4).withOpacity(0.5), blurRadius: 20, offset: const Offset(0, 8))],
                    ),
                    child: Center(
                      child: appState.isLamixImporting
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
                                const SizedBox(width: 12),
                                Text("Importing ${appState.lamixImportProgress}...", style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                              ],
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(hasPool ? Icons.bolt : Icons.cloud_download, color: Colors.white, size: 22),
                                const SizedBox(width: 10),
                                Text(hasPool ? "GET NUMBER" : "IMPORT NUMBERS", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1)),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  hasPool ? "Tap again for different random numbers" : "Fetch all your Lamix numbers first",
                  style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 10, fontStyle: FontStyle.italic),
                ),
              ),
              if (hasPool) ...[
                const SizedBox(height: 16),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showManagePoolModal(appState),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.tune, size: 14, color: Color(0xFF4DD0E1)),
                        SizedBox(width: 6),
                        Text("Manage Pool", style: TextStyle(color: Color(0xFF4DD0E1), fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (hasPool) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.08))),
            child: Row(
              children: [
                const Icon(Icons.filter_alt_outlined, color: VynoraTheme.textSecondary, size: 16),
                const SizedBox(width: 10),
                const Text("Country", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(width: 14),
                Expanded(
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withOpacity(0.08))),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: appState.lamixFilterCountry.isEmpty ? null : appState.lamixFilterCountry,
                        isExpanded: true,
                        hint: const Text("All Countries", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 12)),
                        dropdownColor: const Color(0xFF1A0F2E),
                        icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF4DD0E1), size: 18),
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                        items: [
                          const DropdownMenuItem(value: '', child: Text("All Countries", style: TextStyle(fontSize: 12, color: VynoraTheme.textSecondary))),
                          ...appState.allCountries.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
                        ],
                        onChanged: (v) => appState.setLamixFilterCountry(v ?? ''),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ... [Sisa kode fungsi _handleLamixImport, _handleLamixGetNumber, _showNumberPickerModal, 
  //      _showManagePoolModal, _buildZebraSenderField, _buildZebraRangeField, _buildMkRangeField, 
  //      _buildPickerField, _buildRangeInput, _buildActiveSession, _buildPulseDot, 
  //      _buildCopyChip, _buildLiveLogs, _showPicker, _VynoraPickerSheet] ...

  // (Salin bagian sisa fungsi dari file sebelumnya ke sini. 
  // Saya sertakan Active Session dan Live Logs di bawah untuk memastikan UI-nya baru)

  // ============ ACTIVE SESSION (REDESIGNED) ============
  Widget _buildActiveSession(AppState appState) {
    final hasNumber = appState.currentNumber != 'No number yet' && !appState.currentNumber.startsWith('Failed') && !appState.currentNumber.startsWith('Requesting') && !appState.currentNumber.startsWith('Please');
    final hasOtp = appState.currentOtp != 'Waiting for SMS...' && appState.currentOtp.isNotEmpty && appState.currentOtp != 'Waiting...';
    final isWaiting = appState.currentNumber == 'Requesting number...' || (hasNumber && !hasOtp);
    final statusColor = hasOtp ? const Color(0xFF10B981) : isWaiting ? const Color(0xFFF59E0B) : VynoraTheme.textMuted;
    final statusLabel = hasOtp ? "SUCCESS" : isWaiting ? "WAITING" : "IDLE";

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutQuart,
      decoration: BoxDecoration(
        color: hasOtp ? const Color(0xFF10B981).withOpacity(0.05) : Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: hasOtp ? const Color(0xFF10B981).withOpacity(0.4) : Colors.white.withOpacity(0.08), width: 1.5),
        boxShadow: hasOtp ? [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.15), blurRadius: 30, spreadRadius: 5)] : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      _buildPulseDot(statusColor, isWaiting || hasOtp),
                      const SizedBox(width: 8),
                      Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
                  child: Text(appState.selectedServer, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text("YOUR NUMBER", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: Text(appState.currentNumber, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis)),
                if (hasNumber) _buildCopyChip(appState.currentNumber),
              ],
            ),
            const SizedBox(height: 24),
            const Text("VERIFICATION CODE", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    switchInCurve: Curves.easeOutBack,
                    child: hasOtp
                        ? Container(
                            key: ValueKey(appState.currentOtp),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3), width: 1),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                appState.currentOtp,
                                style: const TextStyle(color: Color(0xFF10B981), fontSize: 28, fontWeight: FontWeight.w900, fontFamily: 'monospace', letterSpacing: 6),
                              ),
                            ),
                          )
                        : Text(
                            appState.currentOtp,
                            style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 16, fontStyle: FontStyle.italic),
                          ),
                  ),
                ),
                if (hasOtp) ...[
                  const SizedBox(width: 12),
                  _buildCopyChip(appState.currentOtp, isOtp: true),
                ],
              ],
            ),
            if (appState.currentFullSms.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.05))),
                child: Text(appState.currentFullSms, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 11, height: 1.6)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ... (Fungsi _buildPulseDot, _buildCopyChip, _buildLiveLogs, dll sama seperti sebelumnya,
  //      tapi mari kita perbarui _buildLiveLogs agar lebih cantik)

  Widget _buildLiveLogs(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text("LIVE LOGS", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                const SizedBox(width: 10),
                if (appState.liveLogs.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                    child: Text("${appState.liveLogs.length}", style: const TextStyle(color: Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            if (appState.liveLogs.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => appState.clearLogs(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: const Text("Clear", style: TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (appState.liveLogs.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 40),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.05))),
            child: const Center(
              child: Column(
                children: [
                  Icon(Icons.inbox_outlined, color: VynoraTheme.textMuted, size: 36),
                  SizedBox(height: 10),
                  Text("No OTP history yet", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 13)),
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
            itemBuilder: (context, i) {
              final log = appState.liveLogs[i];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(log.number, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                          const SizedBox(height: 4),
                          Text("${log.server} • ${log.time}", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10)),
                        ],
                      ),
                    ),
                    Text(log.pureOtp, style: const TextStyle(color: Color(0xFF10B981), fontSize: 18, fontWeight: FontWeight.w900, fontFamily: 'monospace', letterSpacing: 2)),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
