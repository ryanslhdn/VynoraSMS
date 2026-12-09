import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models/lamix_number.dart';
import '../models/active_number.dart';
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
            // Gunakan ClampingScrollPhysics agar tidak memantul
            physics: const ClampingScrollPhysics(),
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
                    
                    // ===== ZEBRA =====
                    if (appState.selectedServer == 'ZebraSMS') ...[
                      _buildZebraSenderField(appState),
                      const SizedBox(height: 12),
                      _buildZebraRangeField(appState),
                      const SizedBox(height: 16),
                      _buildRangeInput(appState),
                      const SizedBox(height: 20),
                      _buildActiveNumbersList(appState),
                    ] 
                    // ===== MK NETWORK =====
                    else if (appState.selectedServer == 'MKNetwork') ...[
                      _buildMkRangeField(appState),
                      const SizedBox(height: 16),
                      _buildRangeInput(appState),
                      const SizedBox(height: 20),
                      _buildActiveNumbersList(appState),
                    ] 
                    // ===== LAMIX =====
                    else ...[
                      _buildLamixPanel(appState),
                      const SizedBox(height: 20),
                      _buildLamixActiveSession(appState),
                    ],
                    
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
    );
  }

  // ==========================================
  // HEADER & SERVER SELECTOR
  // ==========================================
  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFA855F7), Color(0xFF6D28D9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.5), blurRadius: 16, spreadRadius: 1, offset: const Offset(0, 6)),
            ],
          ),
          child: const Center(
            child: Text("V", style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -1)),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Vynora SMS",
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5),
              ),
              const SizedBox(height: 2),
              Text(
                "SMS Panel Collection Hub",
                style: TextStyle(color: VynoraTheme.textSecondary.withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.5),
              ),
            ],
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
            ),
            child: const Icon(Icons.settings_outlined, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildServerSelector(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
      ),
      child: Row(
        children: [
          Expanded(child: _buildPill("Zebra", Icons.cloud_outlined, appState.selectedServer == 'ZebraSMS', () {
            if (appState.selectedServer != 'ZebraSMS') appState.updateSettings('ZebraSMS', appState.useCustomApi, appState.customApiKey);
          })),
          const SizedBox(width: 4),
          Expanded(child: _buildPill("MK", Icons.dns_outlined, appState.selectedServer == 'MKNetwork', () {
            if (appState.selectedServer != 'MKNetwork') appState.updateSettings('MKNetwork', appState.useCustomApi, appState.customApiKey);
          })),
          const SizedBox(width: 4),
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
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          gradient: isActive ? VynoraTheme.primaryGradient : null,
          color: isActive ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isActive ? [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 2))] : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: isActive ? Colors.white : VynoraTheme.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : VynoraTheme.textSecondary,
                  fontSize: 12,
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

  // ==========================================
  // ZEBRA & MK FIELDS
  // ==========================================
  Widget _buildZebraSenderField(AppState appState) => _buildPickerField(
        label: "SENDER ID",
        hintText: appState.platforms.isEmpty ? "Loading..." : "Tap to select",
        currentDisplay: appState.selectedPlatform.isNotEmpty ? appState.selectedPlatform : "Not selected",
        onTap: appState.platforms.isEmpty ? null : () async {
          final picked = await _showPicker(
            title: "Select Sender ID",
            items: appState.platforms,
            titleBuilder: (i) => i['sender']?.toString() ?? 'Unknown',
            subtitleBuilder: (i) {
              final r = i['ranges'];
              return (r is List && r.isNotEmpty) ? '${r.length} range${r.length > 1 ? "s" : ""}' : 'No ranges';
            },
            valueOf: (i) => i['sender']?.toString() ?? '',
            currentValue: appState.selectedPlatform,
          );
          if (picked != null && picked.isNotEmpty) appState.setZebraPlatform(picked);
        },
      );

  Widget _buildZebraRangeField(AppState appState) {
    final sp = appState.platforms.firstWhere((p) => p['sender']?.toString() == appState.selectedPlatform, orElse: () => <String, dynamic>{});
    final ranges = (sp['ranges'] is List) ? List<dynamic>.from(sp['ranges']) : <dynamic>[];
    return _buildPickerField(
      label: "RANGE",
      hintText: ranges.isEmpty ? "Select sender first" : "Tap to select range",
      currentDisplay: appState.selectedRange.isNotEmpty ? appState.selectedRange : "Not selected",
      onTap: ranges.isEmpty ? null : () async {
        final picked = await _showPicker(
          title: "Select Range",
          items: ranges.map((r) => {'range': r.toString()}).toList(),
          titleBuilder: (i) => i['range']?.toString() ?? 'Unknown',
          valueOf: (i) => i['range']?.toString() ?? '',
          currentValue: appState.selectedRange,
        );
        if (picked != null && picked.isNotEmpty) appState.setZebraRange(picked);
      },
    );
  }

  Widget _buildMkRangeField(AppState appState) {
    if (appState.isMkLoading) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.05))),
        child: const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }
    if (appState.mkError.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.withOpacity(0.3))),
        child: Text(appState.mkError, style: const TextStyle(color: Colors.redAccent, fontSize: 10)),
      );
    }
    if (appState.mkRanges.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.05))),
        child: const Center(child: Text("No ranges available", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 12))),
      );
    }
    return _buildPickerField(
      label: "RANGE",
      hintText: "Tap to select",
      currentDisplay: appState.selectedMkRange.isNotEmpty ? appState.selectedMkRange : "Not selected",
      onTap: () async {
        final picked = await _showPicker(
          title: "Select Range (${appState.mkRanges.length})",
          items: appState.mkRanges,
          titleBuilder: (i) => i['country']?.toString() ?? i['range']?.toString() ?? 'Unknown',
          subtitleBuilder: (i) {
            final op = i['operator']?.toString() ?? '';
            final p = i['supported_platforms'];
            String ps = '';
            if (i['all_platforms'] == true) { ps = 'All'; } 
            else if (p is List && p.isNotEmpty) { ps = p.join(', '); }
            return [op, ps].where((s) => s.isNotEmpty).join(' • ');
          },
          trailingBuilder: (i) => (i['health']?.toString() ?? '').toUpperCase(),
          dotColorBuilder: (i) {
            final h = i['health']?.toString() ?? 'idle';
            return h == 'excellent' ? const Color(0xFF10B981) : h == 'good' ? const Color(0xFF3B82F6) : VynoraTheme.textMuted;
          },
          valueOf: (i) => i['range']?.toString() ?? '',
          currentValue: appState.selectedMkRange,
        );
        if (picked != null && picked.isNotEmpty) appState.setMkRange(picked);
      },
    );
  }

  Widget _buildPickerField({required String label, required String hintText, required String currentDisplay, required VoidCallback? onTap}) {
    final hasValue = currentDisplay != 'Not selected' && currentDisplay != 'Loading...';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(0.06), width: 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 6),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: onTap == null ? Colors.black26 : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      hasValue ? currentDisplay : hintText,
                      style: TextStyle(
                        color: hasValue ? Colors.white : VynoraTheme.textMuted,
                        fontSize: 13,
                        fontFamily: 'monospace',
                        fontWeight: hasValue ? FontWeight.bold : FontWeight.normal,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onTap != null) const Icon(Icons.keyboard_arrow_down, color: VynoraTheme.primaryLight, size: 18) else const Icon(Icons.lock_outline, color: VynoraTheme.textMuted, size: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRangeInput(AppState appState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.06), width: 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("CUSTOM RANGE (OPTIONAL)", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 8),
          TextField(
            controller: _rangeController,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText: appState.selectedServer == 'ZebraSMS' ? appState.selectedRange : appState.selectedMkRange,
              hintStyle: const TextStyle(color: VynoraTheme.textMuted, fontSize: 12),
              prefixIcon: const Icon(Icons.tag, color: VynoraTheme.textSecondary, size: 18),
              filled: true,
              fillColor: Colors.black26,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: appState.isLoading ? null : () => appState.requestNumber(_rangeController.text.trim()),
              style: ElevatedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: appState.isLoading ? null : VynoraTheme.primaryGradient,
                  color: appState.isLoading ? Colors.white10 : null,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: appState.isLoading ? null : [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Center(
                  child: appState.isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bolt, color: Colors.white, size: 20),
                            SizedBox(width: 6),
                            Text("GET NUMBER", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1)),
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

  // ==========================================
  // COMPACT ACTIVE NUMBERS LIST (BUG FIXED)
  // ==========================================
  Widget _buildActiveNumbersList(AppState appState) {
    final filtered = appState.activeNumbers.where((n) => n.server == appState.selectedServer).toList();
    if (filtered.isEmpty) {
      return const SizedBox();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("ACTIVE NUMBERS (${filtered.length})", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            GestureDetector(
              onTap: () => appState.clearActiveNumbers(),
              child: const Text("Clear All", style: TextStyle(color: Colors.redAccent, fontSize: 9, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            return _buildNumberCard(appState, filtered[index]);
          },
        ),
      ],
    );
  }

  Widget _buildNumberCard(AppState appState, ActiveNumber n) {
    // 1. Cek apakah OTP ada terlebih dahulu
    final hasOtp = n.otp.isNotEmpty;
    final isPending = n.status == 'pending' && !n.isExpired;
    final isExpired = n.status == 'expired' || n.isExpired;

    // 2. Tentukan Label & Warna berdasarkan prioritas
    Color statusColor;
    String statusLabel;
    
    if (hasOtp) {
      if (isExpired) {
        statusLabel = "EXPIRED"; // OTP ada, tapi nomor expired
        statusColor = const Color(0xFFF59E0B); // Orange
      } else {
        statusLabel = "SUCCESS";
        statusColor = const Color(0xFF10B981); // Hijau
      }
    } else if (isPending) {
      statusLabel = "WAITING";
      statusColor = const Color(0xFF3B82F6); // Biru
    } else {
      statusLabel = "EXPIRED";
      statusColor = Colors.redAccent; // Merah
    }

    String timerText = "--:--";
    if (isPending) {
      final left = n.timeLeft.inSeconds;
      final m = (left ~/ 60).toString().padLeft(2, '0');
      final s = (left % 60).toString().padLeft(2, '0');
      timerText = "$m:$s";
    }

    // 3. Border Card
    Color borderColor;
    if (hasOtp) {
      borderColor = isExpired ? const Color(0xFFF59E0B).withOpacity(0.4) : const Color(0xFF10B981).withOpacity(0.4);
    } else {
      borderColor = Colors.white.withOpacity(0.08);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: hasOtp 
            ? [
                (isExpired ? const Color(0xFFF59E0B) : const Color(0xFF10B981)).withOpacity(0.08), 
                Colors.white.withOpacity(0.02)
              ]
            : [Colors.white.withOpacity(0.03), Colors.white.withOpacity(0.01)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: hasOtp && !isExpired ? [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.1), blurRadius: 15, spreadRadius: 1)] : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                  child: Row(
                    children: [
                      _buildPulseDot(statusColor, isPending),
                      const SizedBox(width: 6),
                      Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    ],
                  ),
                ),
                Row(
                  children: [
                    if (isPending) ...[
                      const Icon(Icons.timer_outlined, color: Color(0xFF3B82F6), size: 12),
                      const SizedBox(width: 4),
                      Text(timerText, style: const TextStyle(color: Color(0xFF3B82F6), fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                      const SizedBox(width: 10),
                    ],
                    GestureDetector(
                      onTap: () => appState.deleteActiveNumber(n.id),
                      child: const Icon(Icons.close, color: VynoraTheme.textMuted, size: 16),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text("YOUR NUMBER", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Text(n.number, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis)),
                _buildCopyChip(n.number),
              ],
            ),
            const SizedBox(height: 12),
            const Text("VERIFICATION CODE", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            
            // 4. TAMPILAN OTP (PRIORITAS UTAMA: Jika ada OTP, TAMPILKAN!)
            if (hasOtp)
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: (isExpired ? const Color(0xFFF59E0B) : const Color(0xFF10B981)).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: (isExpired ? const Color(0xFFF59E0B) : const Color(0xFF10B981)).withOpacity(0.3), width: 1),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(n.otp, style: TextStyle(color: (isExpired ? const Color(0xFFF59E0B) : const Color(0xFF10B981)), fontSize: 20, fontWeight: FontWeight.w900, fontFamily: 'monospace', letterSpacing: 4)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildCopyChip(n.otp, isOtp: true),
                ],
              )
            else if (isPending)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 2),
                child: Text("Waiting for SMS...", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 13, fontStyle: FontStyle.italic)),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 2),
                child: Text("No OTP received", style: TextStyle(color: Colors.redAccent, fontSize: 13, fontStyle: FontStyle.italic)),
              ),

            if (hasOtp && n.fullSms.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.white.withOpacity(0.05))),
                child: Text(n.fullSms, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // LAMIX PANEL & ACTIVE SESSION
  // ==========================================
  Widget _buildLamixPanel(AppState appState) {
    final hasPool = appState.lamixPool.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [const Color(0xFF00BCD4).withOpacity(0.12), Colors.white.withOpacity(0.02)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF00BCD4).withOpacity(0.3), width: 1),
            boxShadow: [BoxShadow(color: const Color(0xFF00BCD4).withOpacity(0.08), blurRadius: 20, spreadRadius: 2)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF00BCD4), Color(0xFF0097A7)]),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.terminal, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Lamix Pool", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                        SizedBox(height: 2),
                        Text("Random pick from your pool", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFF00BCD4).withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                    child: Text("${appState.lamixPool.length}", style: const TextStyle(color: Color(0xFF4DD0E1), fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              if (appState.usingDefaultLamix) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFF00BCD4).withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Color(0xFF4DD0E1), size: 12),
                      SizedBox(width: 6),
                      Expanded(child: Text("Using Vynora's shared Lamix API", style: TextStyle(color: Color(0xFF4DD0E1), fontSize: 10))),
                    ],
                  ),
                ),
              ],
              if (appState.lamixImportError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.red.withOpacity(0.3))),
                  child: Text(appState.lamixImportError, style: const TextStyle(color: Colors.redAccent, fontSize: 10)),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: appState.isLamixImporting ? null : () async {
                    if (hasPool) {
                      await _handleLamixGetNumber(appState);
                    } else {
                      await _handleLamixImport(appState);
                    }
                  },
                  style: ElevatedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: appState.isLamixImporting ? null : const LinearGradient(colors: [Color(0xFF00BCD4), Color(0xFF0097A7)]),
                      color: appState.isLamixImporting ? Colors.white10 : null,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: appState.isLamixImporting ? null : [BoxShadow(color: const Color(0xFF00BCD4).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
                    ),
                    child: Center(
                      child: appState.isLamixImporting
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                                const SizedBox(width: 10),
                                Text("Importing ${appState.lamixImportProgress}...", style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                              ],
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(hasPool ? Icons.bolt : Icons.cloud_download, color: Colors.white, size: 20),
                                const SizedBox(width: 8),
                                Text(hasPool ? "GET NUMBER" : "IMPORT NUMBERS", style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1)),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  hasPool ? "Tap again for different random numbers" : "Fetch all your Lamix numbers first",
                  style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontStyle: FontStyle.italic),
                ),
              ),
              if (hasPool) ...[
                const SizedBox(height: 12),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showManagePoolModal(appState),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(border: Border.all(color: Colors.white.withOpacity(0.1)), borderRadius: BorderRadius.circular(10)),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.tune, size: 12, color: Color(0xFF4DD0E1)),
                        SizedBox(width: 6),
                        Text("Manage Pool", style: TextStyle(color: Color(0xFF4DD0E1), fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (hasPool) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.08))),
            child: Row(
              children: [
                const Icon(Icons.filter_alt_outlined, color: VynoraTheme.textSecondary, size: 14),
                const SizedBox(width: 8),
                const Text("Country", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white.withOpacity(0.08))),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: appState.lamixFilterCountry.isEmpty ? null : appState.lamixFilterCountry,
                        isExpanded: true,
                        hint: const Text("All Countries", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11)),
                        dropdownColor: const Color(0xFF1A0F2E),
                        icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF4DD0E1), size: 16),
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                        items: [
                          const DropdownMenuItem(value: '', child: Text("All Countries", style: TextStyle(fontSize: 11, color: VynoraTheme.textSecondary))),
                          ...appState.allCountries.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis))),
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

  Widget _buildLamixActiveSession(AppState appState) {
    if (!appState.isLamixMonitoring) return const SizedBox();
    
    final hasOtp = appState.currentLamixOtp != 'Waiting for SMS...' && appState.currentLamixOtp.isNotEmpty && appState.currentLamixOtp != 'Waiting...';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutQuart,
      decoration: BoxDecoration(
        color: hasOtp ? const Color(0xFF10B981).withOpacity(0.05) : Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: hasOtp ? const Color(0xFF10B981).withOpacity(0.4) : Colors.white.withOpacity(0.08), width: 1),
        boxShadow: hasOtp ? [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.15), blurRadius: 20, spreadRadius: 2)] : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: (hasOtp ? const Color(0xFF10B981) : const Color(0xFFF59E0B)).withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                  child: Row(
                    children: [
                      _buildPulseDot(hasOtp ? const Color(0xFF10B981) : const Color(0xFFF59E0B), !hasOtp),
                      const SizedBox(width: 6),
                      Text(hasOtp ? "SUCCESS" : "WAITING", style: TextStyle(color: hasOtp ? const Color(0xFF10B981) : const Color(0xFFF59E0B), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => appState.stopLamixMonitoring(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                    child: const Text("STOP", style: TextStyle(color: Colors.redAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text("YOUR NUMBER", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Text(appState.lamixNumber, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis)),
                _buildCopyChip(appState.lamixNumber),
              ],
            ),
            const SizedBox(height: 16),
            const Text("VERIFICATION CODE", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeOutBack,
                    child: hasOtp
                        ? Container(
                            key: ValueKey(appState.currentLamixOtp),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3), width: 1),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(appState.currentLamixOtp, style: const TextStyle(color: Color(0xFF10B981), fontSize: 20, fontWeight: FontWeight.w900, fontFamily: 'monospace', letterSpacing: 4)),
                            ),
                          )
                        : const Text("Waiting for SMS...", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 13, fontStyle: FontStyle.italic)),
                  ),
                ),
                if (hasOtp) ...[
                  const SizedBox(width: 8),
                  _buildCopyChip(appState.currentLamixOtp, isOtp: true),
                ],
              ],
            ),
            if (appState.currentLamixFullSms.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white.withOpacity(0.05))),
                child: Text(appState.currentLamixFullSms, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // LIVE LOGS & HELPERS
  // ==========================================
  Widget _buildLiveLogs(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text("LIVE LOGS", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                const SizedBox(width: 8),
                if (appState.liveLogs.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                    child: Text("${appState.liveLogs.length}", style: const TextStyle(color: Color(0xFF10B981), fontSize: 9, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            if (appState.liveLogs.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => appState.clearLogs(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                  child: const Text("Clear", style: TextStyle(color: Colors.redAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (appState.liveLogs.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 30),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.05))),
            child: const Center(
              child: Column(
                children: [
                  Icon(Icons.inbox_outlined, color: VynoraTheme.textMuted, size: 30),
                  SizedBox(height: 8),
                  Text("No OTP history yet", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 12)),
                ],
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: appState.liveLogs.length,
            itemBuilder: (context, index) {
              final log = appState.liveLogs[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.03),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 16),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(log.number, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                          const SizedBox(height: 2),
                          Text("${log.server} • ${log.time}", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 9)),
                        ],
                      ),
                    ),
                    Text(log.pureOtp, style: const TextStyle(color: Color(0xFF10B981), fontSize: 16, fontWeight: FontWeight.w900, fontFamily: 'monospace', letterSpacing: 2)),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildPulseDot(Color c, bool pulse) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.4, end: 1.0),
        duration: Duration(milliseconds: pulse ? 800 : 1),
        builder: (_, v, __) => Container(
          width: 6, height: 6,
          decoration: BoxDecoration(color: c.withOpacity(pulse ? v : 1), shape: BoxShape.circle, boxShadow: [BoxShadow(color: c.withOpacity(0.5 * v), blurRadius: 4, spreadRadius: 1 * v)]),
        ),
        onEnd: pulse ? () => setState(() {}) : null,
      );

  Widget _buildCopyChip(String v, {bool isOtp = false}) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Clipboard.setData(ClipboardData(text: v));
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("${isOtp ? 'OTP' : 'Number'} copied"),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF10B981),
            duration: const Duration(seconds: 1),
          ));
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: (isOtp ? const Color(0xFF10B981) : const Color(0xFF8B5CF6)).withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: (isOtp ? const Color(0xFF10B981) : const Color(0xFF8B5CF6)).withOpacity(0.3), width: 1),
          ),
          child: Icon(Icons.copy_rounded, size: 14, color: isOtp ? const Color(0xFF10B981) : const Color(0xFFA78BFA)),
        ),
      );

  // ==========================================
  // MODALS & DIALOGS
  // ==========================================
  Future<String?> _showPicker({
    required String title,
    required List<Map<String, dynamic>> items,
    required String Function(Map<String, dynamic>) titleBuilder,
    String Function(Map<String, dynamic>)? subtitleBuilder,
    String Function(Map<String, dynamic>)? trailingBuilder,
    Color Function(Map<String, dynamic>)? dotColorBuilder,
    required String Function(Map<String, dynamic>) valueOf,
    String? currentValue,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _VynoraPickerSheet(
        title: title,
        items: items,
        titleBuilder: titleBuilder,
        subtitleBuilder: subtitleBuilder,
        trailingBuilder: trailingBuilder,
        dotColorBuilder: dotColorBuilder,
        valueOf: valueOf,
        currentValue: currentValue,
      ),
    );
  }

  Future<void> _handleLamixImport(AppState appState) async {
    await appState.importLamixNumbers();
    if (!mounted) return;
    if (appState.lamixPool.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Imported ${appState.lamixPool.length} numbers"), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFF10B981), duration: const Duration(seconds: 2)));
    } else if (appState.lamixImportError.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(appState.lamixImportError), behavior: SnackBarBehavior.floating, backgroundColor: Colors.redAccent));
    }
  }

  Future<void> _handleLamixGetNumber(AppState appState) async {
    final candidates = appState.getRandomCandidates(3);
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No candidates match your filter"), behavior: SnackBarBehavior.floating, backgroundColor: Colors.orange));
      return;
    }
    await _showNumberPickerModal(appState, candidates);
  }

  Future<void> _showNumberPickerModal(AppState appState, List<LamixNumber> initialCandidates) async {
    List<LamixNumber> candidates = List.from(initialCandidates);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocalState) {
            return Container(
              decoration: const BoxDecoration(color: Color(0xFF130A26), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                      child: Row(
                        children: [
                          const Icon(Icons.bolt, color: Color(0xFF4DD0E1), size: 20),
                          const SizedBox(width: 8),
                          const Expanded(child: Text("Choose a Number", style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold))),
                          IconButton(icon: const Icon(Icons.close, color: VynoraTheme.textSecondary), onPressed: () => Navigator.pop(ctx)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text("Pick one of ${candidates.length} random number${candidates.length > 1 ? 's' : ''}", style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 11)),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: candidates.map((ln) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white12, width: 1)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(ln.number, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'monospace'))),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: const Color(0xFF00BCD4).withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                                    child: const Text("AVAILABLE", style: TextStyle(color: Color(0xFF4DD0E1), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(Icons.public, size: 11, color: VynoraTheme.textSecondary),
                                  const SizedBox(width: 4),
                                  Expanded(child: Text(ln.country, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 11), overflow: TextOverflow.ellipsis)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                height: 36,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00BCD4), foregroundColor: Colors.white, padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    appState.monitorLamixNumber(ln);
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Monitoring ${ln.number}"), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFF10B981), duration: const Duration(seconds: 2)));
                                  },
                                  child: const Text("USE THIS NUMBER", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                                ),
                              ),
                            ],
                          ),
                        )).toList(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF4DD0E1), side: const BorderSide(color: Colors.white12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          onPressed: () {
                            final newCandidates = appState.getRandomCandidates(3);
                            if (newCandidates.isEmpty) return;
                            setLocalState(() { candidates = newCandidates; });
                          },
                          icon: const Icon(Icons.shuffle, size: 16),
                          label: const Text("SHUFFLE - 3 DIFFERENT NUMBERS", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showManagePoolModal(AppState appState) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: const BoxDecoration(color: Color(0xFF130A26), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
              child: Column(
                children: [
                  Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Manage Pool", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              Text("${appState.lamixPool.length} numbers total", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10)),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: ctx,
                              builder: (_) => AlertDialog(
                                backgroundColor: const Color(0xFF130A26),
                                title: const Text("Clear Pool?", style: TextStyle(color: Colors.white)),
                                content: Text("Remove all ${appState.lamixPool.length} numbers?", style: const TextStyle(color: VynoraTheme.textSecondary)),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(_, false), child: const Text("Cancel")),
                                  ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(_, true), child: const Text("Clear")),
                                ],
                              ),
                            );
                            if (ok == true) {
                              appState.clearLamixPool();
                              setLocalState(() {});
                              if (ctx.mounted) Navigator.pop(ctx);
                            }
                          },
                          icon: const Icon(Icons.delete_sweep, size: 14, color: Colors.redAccent),
                          label: const Text("Clear All", style: TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                        IconButton(icon: const Icon(Icons.close, color: VynoraTheme.textSecondary), onPressed: () => Navigator.pop(ctx)),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white12, height: 1),
                  Expanded(
                    child: appState.lamixPool.isEmpty
                        ? const Center(child: Text("No numbers in pool", style: TextStyle(color: VynoraTheme.textMuted)))
                        : ListView.builder(
                            itemCount: appState.lamixPool.length,
                            itemBuilder: (_, i) {
                              final n = appState.lamixPool[i];
                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: Colors.white.withOpacity(0.04), borderRadius: BorderRadius.circular(8)),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(n.number, style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.bold)),
                                          Text(n.country, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10)),
                                        ],
                                      ),
                                    ),
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () { appState.deleteLamixNumber(n.number); setLocalState(() {}); },
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                                        child: const Icon(Icons.delete_outline, size: 14, color: Colors.redAccent),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ============ PICKER SHEET WIDGET ============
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

  void _filter(String q) {
    setState(() {
      if (q.isEmpty) {
        _filtered = widget.items;
      } else {
        final s = q.toLowerCase();
        _filtered = widget.items.where((i) =>
            widget.titleBuilder(i).toLowerCase().contains(s) ||
            (widget.subtitleBuilder?.call(i) ?? '').toLowerCase().contains(s) ||
            widget.valueOf(i).toLowerCase().contains(s)).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(color: Color(0xFF130A26), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: Column(
        children: [
          Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
            child: Row(
              children: [
                Expanded(child: Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
                IconButton(icon: const Icon(Icons.close, color: VynoraTheme.textSecondary), onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              onChanged: _filter,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: "Search...",
                hintStyle: const TextStyle(color: VynoraTheme.textMuted),
                prefixIcon: const Icon(Icons.search, color: VynoraTheme.textSecondary, size: 18),
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Text("${_filtered.length} item${_filtered.length > 1 ? 's' : ''}", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10)),
          ),
          const Divider(color: Colors.white12, height: 1),
          Expanded(
            child: _filtered.isEmpty
                ? const Center(child: Text("No results", style: TextStyle(color: VynoraTheme.textMuted)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _filtered.length,
                    itemBuilder: (ctx, i) {
                      final item = _filtered[i];
                      final value = widget.valueOf(item);
                      final isSelected = widget.currentValue == value;
                      final dc = widget.dotColorBuilder?.call(item);
                      final sub = widget.subtitleBuilder?.call(item);
                      final tr = widget.trailingBuilder?.call(item);
                      return InkWell(
                        onTap: () => Navigator.pop(context, value),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF8B5CF6).withOpacity(0.1) : null,
                            border: Border(bottom: BorderSide(color: Colors.white12, width: 0.5)),
                          ),
                          child: Row(
                            children: [
                              if (dc != null) ...[
                                Container(width: 6, height: 6, decoration: BoxDecoration(color: dc, shape: BoxShape.circle)),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(widget.titleBuilder(item), style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500), overflow: TextOverflow.ellipsis),
                                    if (sub != null && sub.isNotEmpty)
                                      Text(sub, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                              if (tr != null && tr.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: Text(tr, style: TextStyle(color: dc ?? VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold)),
                                ),
                              if (isSelected) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.check_circle, color: Color(0xFFA78BFA), size: 16),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
