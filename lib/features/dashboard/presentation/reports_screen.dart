import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';

// Design tokens
const _bg = Color(0xFFF6F7FB);
const _ink = Color(0xFF14142B);
const _sub = Color(0xFF6E7191);

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('التقرير المالي', style: GoogleFonts.tajawal(fontSize: 26, fontWeight: FontWeight.w900, color: _ink)),
                    const SizedBox(height: 2),
                    Text('نظرة شاملة على الوضع المالي للمشاريع والعمال', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w500, color: _sub)),
                  ],
                ),
              ),

              // Placeholder Content
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Animated-like Logo/Icon
                        Container(
                          width: 120, height: 120,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(40),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 24, offset: const Offset(0, 12)),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const Icon(Icons.analytics_rounded, size: 48, color: Color(0xFF6366F1)),
                              Positioned(
                                top: 18, right: 18,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(color: Color(0xFFF59E0B), shape: BoxShape.circle),
                                  child: const Icon(Icons.lock_rounded, size: 12, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),
                        
                        // Text
                        Text(
                          'هذه الميزة قيد التطوير حالياً',
                          style: GoogleFonts.tajawal(fontSize: 22, fontWeight: FontWeight.w900, color: _ink),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'نعمل حالياً على بناء نظام تقارير ذكي يوفر لك تحليلات دقيقة لأرباح الورشات ومصاريف المواد وأجور العمال بكل احترافية.',
                          style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w600, color: _sub, height: 1.6),
                          textAlign: TextAlign.center,
                        ),
                        
                        const SizedBox(height: 32),
                        
                        // Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6366F1).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 12, height: 12,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6366F1)),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'النسخة التجريبية (VIP)',
                                style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: const Color(0xFF6366F1)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
