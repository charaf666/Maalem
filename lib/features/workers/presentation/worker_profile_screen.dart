import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';

class WorkerProfileScreen extends ConsumerWidget {
  final Worker worker;
  final Color avatarColor;

  const WorkerProfileScreen({super.key, required this.worker, required this.avatarColor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(workerCareerStatsProvider(worker.id));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Header
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: const Color(0xFF0F172A),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  // Decorative circles
                  Positioned(right: -40, top: -20, child: Container(width: 150, height: 150, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.03), shape: BoxShape.circle))),
                  Positioned(left: -30, bottom: 20, child: Container(width: 100, height: 100, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.03), shape: BoxShape.circle))),

                  // Profile Info
                  Positioned(
                    bottom: 30, left: 24, right: 24,
                    child: Row(
                      children: [
                        Container(
                          width: 72, height: 72,
                          decoration: BoxDecoration(
                            color: avatarColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: avatarColor.withValues(alpha: 0.4), width: 2),
                          ),
                          child: Center(
                            child: Text(worker.name[0], style: GoogleFonts.tajawal(fontSize: 30, fontWeight: FontWeight.w900, color: avatarColor)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(worker.name, style: GoogleFonts.tajawal(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(color: avatarColor.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
                                    child: Text(worker.rankLabel, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: avatarColor)),
                                  ),
                                  const SizedBox(width: 10),
                                  Text('${worker.defaultWage.toStringAsFixed(0)} درهم/يوم', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.6))),
                                ],
                              ),
                              if (worker.phone != null && worker.phone!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(Icons.phone_rounded, size: 14, color: Colors.white.withValues(alpha: 0.4)),
                                    const SizedBox(width: 6),
                                    Text(worker.phone!, style: GoogleFonts.tajawal(fontSize: 12, color: Colors.white.withValues(alpha: 0.5), fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Stats Cards
          SliverToBoxAdapter(
            child: statsAsync.when(
              data: (stats) => _StatsContent(stats: stats, worker: worker),
              loading: () => const SizedBox(height: 300, child: Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo))),
              error: (e, _) => Padding(padding: const EdgeInsets.all(40), child: Center(child: Text('حدث خطأ أثناء تحميل البيانات'))),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsContent extends StatelessWidget {
  final WorkerCareerStats stats;
  final Worker worker;

  const _StatsContent({required this.stats, required this.worker});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick Stats Row
          Row(
            children: [
              _QuickStatCard(label: 'إجمالي الأيام', value: stats.totalDaysWorked.toStringAsFixed(1), icon: Icons.calendar_today_rounded, color: AppColors.primaryIndigo),
              const SizedBox(width: 12),
              _QuickStatCard(label: 'إجمالي الأجور', value: NumberFormat('#,##0', 'en_US').format(stats.totalWagesEarned), icon: Icons.payments_rounded, color: const Color(0xFF10B981)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _QuickStatCard(label: 'إجمالي التسبيقات', value: NumberFormat('#,##0', 'en_US').format(stats.totalAdvancesTaken), icon: Icons.money_off_rounded, color: const Color(0xFFF59E0B)),
              const SizedBox(width: 12),
              _QuickStatCard(
                label: 'صافي الرصيد',
                value: NumberFormat('#,##0', 'en_US').format(stats.netBalance.abs()),
                icon: stats.netBalance >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                color: stats.netBalance >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                suffix: stats.netBalance >= 0 ? '' : '(تسبيق زائد)',
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Workshop History
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppColors.primaryIndigo.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.history_rounded, color: AppColors.primaryIndigo, size: 18),
              ),
              const SizedBox(width: 12),
              Text('سجل الورشات', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
            ],
          ),
          const SizedBox(height: 16),
          if (stats.workshopHistory.isEmpty)
            _EmptyHistoryCard()
          else
            ...stats.workshopHistory.map((h) => _WorkshopHistoryCard(history: h)),

          const SizedBox(height: 32),

          // Performance Note
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: const Color(0xFFF59E0B).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.assessment_rounded, color: Color(0xFFF59E0B), size: 18),
                    ),
                    const SizedBox(width: 12),
                    Text('تقييم الأداء', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
                  ],
                ),
                const SizedBox(height: 16),
                _PerformanceRow(label: 'نسبة الحضور', value: '${stats.attendanceRate.toStringAsFixed(0)}%', color: _getAttendanceColor(stats.attendanceRate)),
                const SizedBox(height: 12),
                _PerformanceRow(label: 'متوسط اليومية الفعلي', value: '${stats.avgDailyEarning.toStringAsFixed(0)} د.م', color: AppColors.primaryIndigo),
                const SizedBox(height: 12),
                _PerformanceRow(
                  label: 'المديونية',
                  value: stats.netBalance >= 0 ? 'لا توجد' : '${NumberFormat('#,##0', 'en_US').format(stats.netBalance.abs())} د.م',
                  color: stats.netBalance >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getAttendanceColor(double rate) {
    if (rate >= 80) return const Color(0xFF10B981);
    if (rate >= 50) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }
}

class _QuickStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? suffix;

  const _QuickStatCard({required this.label, required this.value, required this.icon, required this.color, this.suffix});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, color: color, size: 16),
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 12),
            Text(value, style: GoogleFonts.tajawal(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
            if (suffix != null && suffix!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(suffix!, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w700, color: const Color(0xFFEF4444))),
            ],
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF94A3B8))),
          ],
        ),
      ),
    );
  }
}

class _WorkshopHistoryCard extends StatelessWidget {
  final WorkshopHistoryItem history;
  const _WorkshopHistoryCard({required this.history});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryIndigo.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.construction_rounded, color: AppColors.primaryIndigo, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(history.workshopTitle, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 14, color: const Color(0xFF1E293B))),
                const SizedBox(height: 4),
                Text(
                  '${history.daysWorked.toStringAsFixed(1)} يوم  |  ${NumberFormat('#,##0', 'en_US').format(history.totalEarned)} د.م',
                  style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF94A3B8)),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${history.netBalance >= 0 ? "+" : ""}${NumberFormat('#,##0', 'en_US').format(history.netBalance)}',
                style: GoogleFonts.tajawal(
                  fontSize: 16, fontWeight: FontWeight.w900,
                  color: history.netBalance >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                ),
              ),
              Text('د.م', style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w600, color: const Color(0xFF94A3B8))),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyHistoryCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        children: [
          const Icon(Icons.work_off_rounded, size: 40, color: Color(0xFFCBD5E1)),
          const SizedBox(height: 12),
          Text('لا توجد سجلات ورشات بعد', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800, fontSize: 14, color: const Color(0xFF94A3B8))),
        ],
      ),
    );
  }
}

class _PerformanceRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _PerformanceRow({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
          child: Text(value, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
        ),
      ],
    );
  }
}
