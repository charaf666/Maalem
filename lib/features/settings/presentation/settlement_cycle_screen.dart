import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/features/recent_activity/data/recent_activity_provider.dart';

class SettlementCycleScreen extends ConsumerWidget {
  const SettlementCycleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentCycle = ref.watch(settlementCycleProvider);
    final currentPayday = ref.watch(paydayProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('دورة سداد الأجور', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('اختر نظام السداد'),
            const SizedBox(height: 16),
            
            _CycleTile(
              title: 'أسبوعي (7 أيام)',
              subtitle: 'الحساب كيكون كل سيمانة (الجمعة أو السبت)',
              isSelected: currentCycle == 'weekly',
              onTap: () {
                ref.read(settlementCycleProvider.notifier).state = 'weekly';
                ref.read(prefsProvider).setString('settlement_cycle', 'weekly');
                ref.read(recentActivityProvider.notifier).addLog(
                  message: 'تغيير دورة الحساب إلى: أسبوعي',
                  icon: Icons.calendar_view_week_rounded,
                  color: AppColors.primaryIndigo,
                );
              },
            ),
            const SizedBox(height: 12),
            _CycleTile(
              title: 'كل 15 يوم (نصف شهر)',
              subtitle: 'الحساب كيكون فـ 15 و 1 فكل شهر',
              isSelected: currentCycle == 'biweekly',
              onTap: () {
                ref.read(settlementCycleProvider.notifier).state = 'biweekly';
                ref.read(prefsProvider).setString('settlement_cycle', 'biweekly');
                ref.read(recentActivityProvider.notifier).addLog(
                  message: 'تغيير دورة الحساب إلى: كل 15 يوم',
                  icon: Icons.calendar_month_rounded,
                  color: AppColors.primaryIndigo,
                );
              },
            ),
            const SizedBox(height: 12),
            _CycleTile(
              title: 'شهري (30 يوم)',
              subtitle: 'تصفية الحساب كاملة مرة وحدة فكل شهر',
              isSelected: currentCycle == 'monthly',
              onTap: () {
                ref.read(settlementCycleProvider.notifier).state = 'monthly';
                ref.read(prefsProvider).setString('settlement_cycle', 'monthly');
                ref.read(recentActivityProvider.notifier).addLog(
                  message: 'تغيير دورة الحساب إلى: شهري',
                  icon: Icons.history_rounded,
                  color: AppColors.primaryIndigo,
                );
              },
            ),

            if (currentCycle == 'weekly') ...[
              const SizedBox(height: 32),
              _buildSectionHeader('يوم الحساب الأسبوعي'),
              const SizedBox(height: 16),
              Row(
                children: [
                  _DayButton(
                    label: 'السبت', 
                    isSelected: currentPayday == 'saturday',
                    onTap: () {
                      ref.read(paydayProvider.notifier).state = 'saturday';
                      ref.read(prefsProvider).setString('payday', 'saturday');
                      ref.read(recentActivityProvider.notifier).addLog(
                        message: 'تغيير يوم الحساب الأسبوعي إلى السبت',
                        icon: Icons.event_repeat_rounded,
                        color: AppColors.primaryIndigo,
                      );
                    }
                  ),
                  const SizedBox(width: 12),
                  _DayButton(
                    label: 'الجمعة', 
                    isSelected: currentPayday == 'friday',
                    onTap: () {
                      ref.read(paydayProvider.notifier).state = 'friday';
                      ref.read(prefsProvider).setString('payday', 'friday');
                      ref.read(recentActivityProvider.notifier).addLog(
                        message: 'تغيير يوم الحساب الأسبوعي إلى الجمعة',
                        icon: Icons.event_repeat_rounded,
                        color: AppColors.primaryIndigo,
                      );
                    }
                  ),
                ],
              ),
            ],
            
            const SizedBox(height: 60),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryIndigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Text('حفظ التغييرات', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF64748B), letterSpacing: 0.5),
    );
  }
}

class _CycleTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _CycleTile({required this.title, required this.subtitle, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryIndigo.withValues(alpha: 0.05) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppColors.primaryIndigo : const Color(0xFFE2E8F0), width: isSelected ? 2 : 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w900, color: isSelected ? AppColors.primaryIndigo : const Color(0xFF1E293B))),
                  const SizedBox(height: 4),
                  Text(subtitle, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF64748B))),
                ],
              ),
            ),
            if (isSelected) 
              const Icon(Icons.check_circle_rounded, color: AppColors.primaryIndigo, size: 24)
            else
              const Icon(Icons.circle_outlined, color: Color(0xFFCBD5E1), size: 24),
          ],
        ),
      ),
    );
  }
}

class _DayButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _DayButton({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryIndigo : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isSelected ? AppColors.primaryIndigo : const Color(0xFFE2E8F0)),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w800, color: isSelected ? Colors.white : const Color(0xFF64748B)),
            ),
          ),
        ),
      ),
    );
  }
}
