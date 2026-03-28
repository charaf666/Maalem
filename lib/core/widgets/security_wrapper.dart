import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';

class SecurityWrapper extends ConsumerStatefulWidget {
  final Widget child;
  const SecurityWrapper({super.key, required this.child});

  @override
  ConsumerState<SecurityWrapper> createState() => _SecurityWrapperState();
}

class _SecurityWrapperState extends ConsumerState<SecurityWrapper> {
  bool _isUnlocked = false;

  @override
  Widget build(BuildContext context) {
    final isLockEnabled = ref.watch(appLockEnabledProvider);

    if (!isLockEnabled || _isUnlocked) {
      return widget.child;
    }

    return Scaffold(
      backgroundColor: AppColors.primaryIndigo,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_person_rounded, size: 80, color: AppColors.accentAmber),
            const SizedBox(height: 24),
            Text(
              'تطبيق معلم محمي',
              style: GoogleFonts.tajawal(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'يرجى فتح القفل للمتابعة',
              style: GoogleFonts.tajawal(color: Colors.white70),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: () {
                // Simulate biometric/PIN unlock
                setState(() => _isUnlocked = true);
              },
              icon: const Icon(Icons.fingerprint_rounded),
              label: Text('فتح القفل', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentAmber,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
