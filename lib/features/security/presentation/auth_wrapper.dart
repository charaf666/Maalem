import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:maalem/core/widgets/main_scaffold.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/onboarding/presentation/onboarding_screen.dart';
import 'package:maalem/features/security/data/security_provider.dart';
import 'package:maalem/features/security/presentation/lock_screen.dart';

class AuthWrapper extends ConsumerStatefulWidget {
  final Widget child;
  const AuthWrapper({super.key, required this.child});

  @override
  ConsumerState<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends ConsumerState<AuthWrapper> {
  bool? _onboardingComplete;
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    _checkOnboarding();
    _startSplashTimer();
  }

  void _checkOnboarding() {
    final prefs = ref.read(prefsProvider);
    setState(() {
      _onboardingComplete = prefs.getBool('onboarding_complete') ?? false;
    });
  }

  void _startSplashTimer() {
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _showSplash = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return const SplashScreen();
    }

    if (_onboardingComplete == null) {
      return const SplashScreen();
    }

    if (!_onboardingComplete!) {
      return OnboardingScreen(
        onComplete: () {
          setState(() {
            _onboardingComplete = true;
          });
        },
      );
    }

    final securityStateAsync = ref.watch(securityProvider);

    return securityStateAsync.when(
      loading: () => const SplashScreen(),
      error: (e, s) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (state) {
        if (!state.isAuthenticated) {
          return const LockScreen();
        }
        return MainScaffold(child: widget.child);
      },
    );
  }
}

// ── Premium Splash Screen Widget ───────────────────────────────────────────

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _scale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const navyColor = Color(0xFF1E1B4B); // Royal deep dark navy from settlement card
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB), // Bright clean backdrop
      body: FadeTransition(
        opacity: _fade,
        child: ScaleTransition(
          scale: _scale,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Premium Paint Roller Logo Badge
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: navyColor,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: navyColor.withValues(alpha: 0.15),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.format_paint_rounded, // Beautiful paint roller icon matching painters
                    color: Colors.white,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 24),
                // App Name
                Text(
                  'معلم برو',
                  style: GoogleFonts.tajawal(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: navyColor,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                // App Subtitle
                Text(
                  'النظام الذكي لإدارة المقاولات والأوراش',
                  style: GoogleFonts.tajawal(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF6E7191),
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
