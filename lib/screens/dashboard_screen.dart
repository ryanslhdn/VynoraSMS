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
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: hp, vertical: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(context, appState),
                    
                    // BANNER NOTIFIKASI DARI ADMIN
                    if (appState.notifications.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _buildNotificationBanner(appState),
                    ],

                    const SizedBox(height: 20),
                    _buildServerSelector(appState),
                    const SizedBox(height: 20),
                    
                    // TOMBOL GET NUMBER
                    _buildGetNumberButton(appState),
                    const SizedBox(height: 24),
                    
                    // DAFTAR NOMOR AKTIF
                    _buildActiveNumbersList(appState),
                    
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

  Widget _buildHeader(BuildContext context, AppState appState) {
    return Row(
      children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFA855F7), Color(0xFF6D28D9)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: const Center(child: Text("V", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -1))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Hi, ${appState.username}", style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
              Text("Vynora SMS Collection Hub", style: TextStyle(color: VynoraTheme.textSecondary.withOpacity(0.8), fontSize: 10, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.1))),
            child: const Icon(Icons.settings_outlined, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationBanner(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF3B82F6).withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.campaign, color: Color(0xFF60A5FA), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              appState.notifications.first,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServerSelector(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(0.08))),
      child: Row(
        children: [
          Expanded(child: _buildPill("Lamix", Icons.terminal, appState.selectedServer == 'Lamix', () => appState.setServer('Lamix'))),
          const SizedBox(width: 4),
          Expanded(child: _buildPill("Nexor", Icons.api, appState.selectedServer == 'Nexor', () => appState.setServer('Nexor'))),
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
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: isActive ? VynoraTheme.primaryGradient : null,
          color: isActive ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: isActive ? Colors.white : VynoraTheme.textSecondary),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: isActive ? Colors.white : VynoraTheme.textSecondary, fontSize: 13, fontWeight: isActive ? FontWeight.w800 : FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildGetNumberButton(AppState appState) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: appState.isLoading ? null : () => appState.getNumber(),
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
        ),
        child: Ink(
          decoration: BoxDecoration(
            gradient: appState.isLoading ? null : VynoraTheme.primaryGradient,
            color: appState.isLoading ? Colors.white10 : null,
            borderRadius: BorderRadius.circular(16),
            boxShadow: appState.isLoading ? null : [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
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
    );
  }

  Widget _buildActiveNumbersList(AppState appState) {
    if (appState.activeNumbers.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.05))),
        child: const Center(
          child: Column(
            children: [
              Icon(Icons.inbox_outlined, color: VynoraTheme.textMuted, size: 36),
              SizedBox(height: 10),
              Text("No active numbers", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 13)),
              Text("Tap GET NUMBER to request", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10)),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("ACTIVE NUMBERS", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        const SizedBox(height: 10),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: appState.activeNumbers.length,
          itemBuilder: (context, index) {
            final n = appState.activeNumbers[index];
            return _buildNumberCard(appState, n, index);
          },
        ),
      ],
    );
  }

  Widget _buildNumberCard(AppState appState, Map<String, dynamic> n, int index) {
    final hasOtp = n['status'] == 'success' && n['otp'] != null && n['otp'].toString().isNotEmpty;
    final isPending = n['status'] == 'pending';
    
    final statusColor = hasOtp ? const Color(0xFF10B981) : isPending ? const Color(0xFF3B82F6) : Colors.redAccent;
    final statusLabel = hasOtp ? "SUCCESS" : isPending ? "WAITING" : "EXPIRED";

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: hasOtp ? [const Color(0xFF10B981).withOpacity(0.08), Colors.white.withOpacity(0.02)] : [Colors.white.withOpacity(0.03), Colors.white.withOpacity(0.01)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: hasOtp ? const Color(0xFF10B981).withOpacity(0.4) : Colors.white.withOpacity(0.08), width: 1),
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
                    GestureDetector(onTap: () => appState.deleteActiveNumber(index), child: const Icon(Icons.close, color: VynoraTheme.textMuted, size: 16)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text("YOUR NUMBER", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Row(children: [Expanded(child: Text(n['number'].toString(), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis)), _buildCopyChip(n['number'].toString())]),
            const SizedBox(height: 12),
            const Text("VERIFICATION CODE", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            if (hasOtp)
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3))),
                      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(n['otp'].toString(), style: const TextStyle(color: Color(0xFF10B981), fontSize: 20, fontWeight: FontWeight.w900, fontFamily: 'monospace', letterSpacing: 4))),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildCopyChip(n['otp'].toString(), isOtp: true),
                ],
              )
            else if (isPending)
              const Padding(padding: EdgeInsets.symmetric(vertical: 2), child: Text("Waiting for SMS...", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 13, fontStyle: FontStyle.italic)))
            else
              const Padding(padding: EdgeInsets.symmetric(vertical: 2), child: Text("No OTP received", style: TextStyle(color: Colors.redAccent, fontSize: 13, fontStyle: FontStyle.italic))),
            
            if (hasOtp && n['fullSms'] != null && n['fullSms'].toString().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(6)), child: Text(n['fullSms'].toString(), style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis)),
            ],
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
            Row(children: [
              const Text("LIVE LOGS", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              const SizedBox(width: 8),
              if (appState.liveLogs.isNotEmpty) Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.15), borderRadius: BorderRadius.circular(6)), child: Text("${appState.liveLogs.length}", style: const TextStyle(color: Color(0xFF10B981), fontSize: 9, fontWeight: FontWeight.bold))),
            ]),
            if (appState.liveLogs.isNotEmpty) GestureDetector(onTap: () => appState.clearLogs(), child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(6)), child: const Text("Clear", style: TextStyle(color: Colors.redAccent, fontSize: 9, fontWeight: FontWeight.bold)))),
          ],
        ),
        const SizedBox(height: 10),
        if (appState.liveLogs.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 30),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.05))),
            child: const Center(child: Column(children: [Icon(Icons.inbox_outlined, color: VynoraTheme.textMuted, size: 30), SizedBox(height: 8), Text("No OTP history yet", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 12))])),
          )
        else
          ListView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: appState.liveLogs.length,
            itemBuilder: (context, index) {
              final log = appState.liveLogs[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.06))),
                child: Row(
                  children: [
                    Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.15), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 16)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(log.number, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'monospace')), const SizedBox(height: 2), Text("${log.server} • ${log.time}", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 9))])),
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
        tween: Tween(begin: 0.4, end: 1.0), duration: Duration(milliseconds: pulse ? 800 : 1),
        builder: (_, v, __) => Container(width: 6, height: 6, decoration: BoxDecoration(color: c.withOpacity(pulse ? v : 1), shape: BoxShape.circle, boxShadow: [BoxShadow(color: c.withOpacity(0.5 * v), blurRadius: 4, spreadRadius: 1 * v)])),
        onEnd: pulse ? () => setState(() {}) : null,
      );

  Widget _buildCopyChip(String v, {bool isOtp = false}) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () { Clipboard.setData(ClipboardData(text: v)); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("${isOtp ? 'OTP' : 'Number'} copied"), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFF10B981), duration: const Duration(seconds: 1))); },
        child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: (isOtp ? const Color(0xFF10B981) : const Color(0xFF8B5CF6)).withOpacity(0.15), borderRadius: BorderRadius.circular(8), border: Border.all(color: (isOtp ? const Color(0xFF10B981) : const Color(0xFF8B5CF6)).withOpacity(0.3))), child: Icon(Icons.copy_rounded, size: 14, color: isOtp ? const Color(0xFF10B981) : const Color(0xFFA78BFA))),
      );
}
