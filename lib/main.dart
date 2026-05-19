import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/router/app_router.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.
  initializeApp();
  await initializeDateFormatting('ar_MA', null);
  await initializeDateFormatting('ar', null);

  final prefs = await SharedPreferences.getInstance();
  
  runApp(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
      ],
      child: const MaalemApp(),
    ),
  );
}

class MaalemApp extends ConsumerWidget {
  const MaalemApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    
    return MaterialApp.router(
      title: 'Maalem Pro',
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'MA'),
      supportedLocales: const [
        Locale('ar', 'MA'),
        Locale('ar'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('config').doc('app').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingScreen();
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return Directionality(textDirection: TextDirection.rtl, child: child!);
            }
            final data = snapshot.data?.data() as Map<String, dynamic>?;
            final isEnabled = data?['enabled'] ?? true;
            if (isEnabled) {
              return Directionality(textDirection: TextDirection.rtl, child: child!);
            } else {
              return const Directionality(textDirection: TextDirection.rtl, child: _AppDisabledScreen());
            }
          },
        );
      },
      routerConfig: router,
    );
  }
}

class _AppDisabledScreen extends StatelessWidget {
  const _AppDisabledScreen();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100, height: 100,
                decoration: BoxDecoration(
                  color: Colors.white, 
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20)],
                ),
                child: const Icon(Icons.lock_clock_rounded, size: 48, color: Color(0xFFEF4444)),
              ),
              const SizedBox(height: 32),
              Text(
                'التطبيق موقوف مؤقتاً',
                style: GoogleFonts.tajawal(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF14142B)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'نحن نقوم ببعض التحسينات حالياً لضمان تجربة أفضل. يرجى مراجعة التطبيق لاحقاً.',
                style: GoogleFonts.tajawal(fontSize: 14, color: const Color(0xFF6E7191), height: 1.6),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();
  @override
  Widget build(BuildContext context) {
    const navyColor = Color(0xFF1E1B4B);
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: navyColor,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(
                Icons.format_paint_rounded,
                color: Colors.white,
                size: 48,
              ),
            ),
            const SizedBox(height: 24),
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
    );
  }
}
