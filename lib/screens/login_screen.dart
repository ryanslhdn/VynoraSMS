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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Username and Password cannot be empty"), backgroundColor: Colors.redAccent)
      );
      return;
    }
    
    final appState = context.read<AppState>();
    final error = await appState.login(user, pass);
    
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.redAccent)
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isLoggingIn = appState.loadingServer == 'auth';

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: const Color(0xFF0A0612),
      body: Stack(
        children: [
          // === BACKGROUND EFFECTS (GLOWING ORBS) ===
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: VynoraTheme.primary.withOpacity(0.2),
                boxShadow: [BoxShadow(color: VynoraTheme.primary.withOpacity(0.3), blurRadius: 100, spreadRadius: 50)],
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -100,
            child: Container(
              width: 250, height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: VynoraTheme.primaryDark.withOpacity(0.2),
                boxShadow: [BoxShadow(color: VynoraTheme.primaryDark.withOpacity(0.3), blurRadius: 100, spreadRadius: 50)],
              ),
            ),
          ),
          
          // === MAIN CONTENT ===
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 20),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 50 * (1 - value)), // Animasi Slide Up
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // LOGO
                      Container(
                        width: 100, height: 100,
                        decoration: BoxDecoration(
                          gradient: VynoraTheme.primaryGradient, 
                          borderRadius: BorderRadius.circular(30), 
                          boxShadow: [
                            BoxShadow(color: VynoraTheme.primary.withOpacity(0.5), blurRadius: 30, offset: const Offset(0, 10)),
                            BoxShadow(color: Colors.white.withOpacity(0.2), blurRadius: 5, offset: const Offset(0, -2)), // Highlight atas
                          ],
                        ),
                        child: const Center(
                          child: Text("V", style: TextStyle(color: Colors.white, fontSize: 50, fontWeight: FontWeight.w900, letterSpacing: -2))
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // TITLE
                      const Text("Welcome Back", style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                      const SizedBox(height: 8),
                      const Text("Sign in to your Vynora SMS Hub", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 14)),
                      const SizedBox(height: 40),
                      
                      // USERNAME FIELD
                      TextField(
                        controller: _userCtrl,
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                        decoration: InputDecoration(
                          hintText: "Username",
                          hintStyle: const TextStyle(color: VynoraTheme.textMuted),
                          prefixIcon: const Icon(Icons.person_outline_rounded, color: VynoraTheme.primaryLight, size: 22),
                          filled: true, 
                          fillColor: Colors.white.withOpacity(0.05),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: VynoraTheme.primaryLight, width: 1.5)),
                          contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // PASSWORD FIELD
                      TextField(
                        controller: _passCtrl,
                        obscureText: _obscureText,
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                        decoration: InputDecoration(
                          hintText: "Password",
                          hintStyle: const TextStyle(color: VynoraTheme.textMuted),
                          prefixIcon: const Icon(Icons.lock_outline_rounded, color: VynoraTheme.primaryLight, size: 22),
                          suffixIcon: GestureDetector(
                            onTap: () => setState(() => _obscureText = !_obscureText),
                            child: Icon(_obscureText ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: VynoraTheme.textSecondary, size: 20),
                          ),
                          filled: true, 
                          fillColor: Colors.white.withOpacity(0.05),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: VynoraTheme.primaryLight, width: 1.5)),
                          contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                        ),
                        onSubmitted: (_) => _login(),
                      ),
                      const SizedBox(height: 32),

                      // LOGIN BUTTON
                      SizedBox(
                        width: double.infinity, height: 58,
                        child: ElevatedButton(
                          onPressed: isLoggingIn ? null : _login,
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                          ),
                          child: Ink(
                            decoration: BoxDecoration(
                              gradient: isLoggingIn ? null : VynoraTheme.primaryGradient,
                              color: isLoggingIn ? Colors.white10 : null,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: isLoggingIn ? null : [BoxShadow(color: VynoraTheme.primary.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))],
                            ),
                            child: Center(
                              child: isLoggingIn 
                                ? const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                                : const Text("LOGIN", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.white, letterSpacing: 2)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      
                      // FOOTER
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.security_rounded, color: VynoraTheme.textMuted, size: 14),
                          const SizedBox(width: 6),
                          const Text("Secure authentication powered by Vynora", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11)),
                        ],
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
}
