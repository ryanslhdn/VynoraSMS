import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../utils/theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscureText = true;

  void _login() async {
    final user = _userCtrl.text.trim();
    final pass = _passCtrl.text.trim();
    
    if (user.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Username and Password cannot be empty"), backgroundColor: Colors.redAccent));
      return;
    }
    
    final appState = context.read<AppState>();
    final error = await appState.login(user, pass);
    
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.redAccent));
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isLoggingIn = appState.loadingServer == 'auth';

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF130A26), Color(0xFF0A0518), Color(0xFF05020D)]),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(gradient: VynoraTheme.primaryGradient, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: VynoraTheme.primary.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 10))]),
                  child: const Center(child: Text("V", style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900))),
                ),
                const SizedBox(height: 32),
                const Text("Welcome to Vynora", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text("Enter your credentials to access the hub", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 14)),
                const SizedBox(height: 40),
                
                // Username Field
                TextField(
                  controller: _userCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: "Username (e.g. budi_sms)",
                    hintStyle: const TextStyle(color: VynoraTheme.textMuted),
                    prefixIcon: const Icon(Icons.person_outline, color: VynoraTheme.primaryLight),
                    filled: true, fillColor: Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 20),
                  ),
                ),
                const SizedBox(height: 16),

                // Password Field
                TextField(
                  controller: _passCtrl,
                  obscureText: _obscureText,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: "Password / PIN",
                    hintStyle: const TextStyle(color: VynoraTheme.textMuted),
                    prefixIcon: const Icon(Icons.lock_outline, color: VynoraTheme.primaryLight),
                    suffixIcon: GestureDetector(
                      onTap: () => setState(() => _obscureText = !_obscureText),
                      child: Icon(_obscureText ? Icons.visibility_off : Icons.visibility, color: VynoraTheme.textSecondary, size: 20),
                    ),
                    filled: true, fillColor: Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 20),
                  ),
                  onSubmitted: (_) => _login(),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity, height: 54,
                  child: ElevatedButton(
                    onPressed: isLoggingIn ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VynoraTheme.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 8, shadowColor: VynoraTheme.primary.withOpacity(0.5),
                    ),
                    child: isLoggingIn 
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text("LOGIN / REGISTER", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
