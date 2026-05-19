import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:maalem/core/providers/app_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cycle = ref.watch(settlementCycleProvider);
    
    String cycleText = 'أسبوعي';
    if (cycle == 'biweekly') cycleText = 'كل 15 يوم';
    if (cycle == 'monthly') cycleText = 'شهري';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('الإعدادات', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSettingsTile(
            context,
            icon: Icons.calendar_month_rounded,
            title: 'دورة سداد الأجور',
            subtitle: 'النظام الحالي: $cycleText',
            color: const Color(0xFF4361EE), // Indigo / Blue
            onTap: () => context.push('/settlement-cycle'),
          ),
          
          const SizedBox(height: 12),

          _buildSettingsTile(
            context,
            icon: Icons.security_rounded,
            title: 'الخزنة الأمنية',
            subtitle: 'حماية التطبيق بالبصمة أو الرمز',
            color: const Color(0xFF10B981), // Emerald Green
            onTap: () => context.push('/security'),
          ),

          const SizedBox(height: 12),

          _buildSettingsTile(
            context,
            icon: Icons.cloud_sync_rounded,
            title: 'النسخ الاحتياطي',
            subtitle: 'حماية واسترجاع بياناتك يدوياً',
            color: const Color(0xFFF59E0B), // Amber Orange
            onTap: () => context.push('/backup-restore'),
          ),
          
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w800, fontSize: 15, color: const Color(0xFF1E293B))),
        subtitle: Text(subtitle, style: GoogleFonts.tajawal(fontWeight: FontWeight.w600, fontSize: 11, color: const Color(0xFF64748B))),
        trailing: const Icon(Icons.chevron_left_rounded, color: Color(0xFFCBD5E1)),
        onTap: onTap,
      ),
    );
  }
}
