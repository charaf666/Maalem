import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';

// Design tokens — same as the rest of the app
const _bg   = Color(0xFFF6F7FB);
const _ink  = Color(0xFF14142B);
const _sub  = Color(0xFF6E7191);
const _line = Color(0xFFEFF0F6);
const _card = Colors.white;

class WorkerProfileScreen extends ConsumerWidget {
  final Worker worker;
  final Color avatarColor;

  const WorkerProfileScreen({super.key, required this.worker, required this.avatarColor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(workerCareerStatsProvider(worker.id));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _bg,
        body: CustomScrollView(
          slivers: [
            // ── Ultra-Compact App Bar (matches ChantierDetailsScreen) ──
            SliverAppBar(
              pinned: true,
              expandedHeight: 100,
              backgroundColor: _bg,
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: Padding(
                padding: const EdgeInsets.all(8),
                child: Material(
                  color: _line,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _ink),
                  ),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              worker.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: _ink),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: avatarColor),
                              ),
                              child: Text(
                                worker.rankLabel,
                                style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w800, color: avatarColor),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.payments_rounded, size: 11, color: _sub),
                            const SizedBox(width: 3),
                            Text(
                              '${worker.defaultWage.toStringAsFixed(0)} د.م/يوم',
                              style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: _sub),
                            ),
                            if (worker.phone != null && worker.phone!.isNotEmpty) ...[
                              const SizedBox(width: 12),
                              Icon(Icons.phone_rounded, size: 11, color: _sub),
                              const SizedBox(width: 3),
                              Text(
                                worker.phone!,
                                style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: _sub),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Stats & Content ──
            SliverToBoxAdapter(
              child: statsAsync.when(
                data: (stats) => _StatsContent(stats: stats, worker: worker, avatarColor: avatarColor),
                loading: () => const SizedBox(height: 300, child: Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo))),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(child: Text('حدث خطأ أثناء تحميل البيانات', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700))),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _StatsContent extends StatelessWidget {
  final WorkerCareerStats stats;
  final Worker worker;
  final Color avatarColor;

  const _StatsContent({required this.stats, required this.worker, required this.avatarColor});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'en_US');
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── KPI Cards Grid ──
          Row(
            children: [
              _KPICard(
                label: 'إجمالي الأيام',
                value: stats.totalDaysWorked.toStringAsFixed(1),
                icon: Icons.calendar_today_rounded,
                gradient: const [Color(0xFF4361EE), Color(0xFF7C3AED)],
              ),
              const SizedBox(width: 12),
              _KPICard(
                label: 'إجمالي الأجور',
                value: '${fmt.format(stats.totalWagesEarned)} د.م',
                icon: Icons.payments_rounded,
                gradient: const [Color(0xFF0891B2), Color(0xFF06B6D4)],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _KPICard(
                label: 'إجمالي التسبيقات',
                value: '${fmt.format(stats.totalAdvancesTaken)} د.م',
                icon: Icons.money_off_rounded,
                gradient: const [Color(0xFFF59E0B), Color(0xFFD97706)],
              ),
              const SizedBox(width: 12),
              _KPICard(
                label: 'صافي الرصيد',
                value: '${stats.netBalance >= 0 ? "+" : ""}${fmt.format(stats.netBalance)} د.م',
                icon: stats.netBalance >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                gradient: stats.netBalance >= 0
                    ? const [Color(0xFF10B981), Color(0xFF059669)]
                    : const [Color(0xFFEF4444), Color(0xFFDC2626)],
              ),
            ],
          ),

          const SizedBox(height: 28),

          // ── Workshop History Section ──
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppColors.primaryIndigo.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.history_rounded, color: AppColors.primaryIndigo, size: 18),
              ),
              const SizedBox(width: 12),
              Text('سجل الورشات', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: _ink)),
            ],
          ),
          const SizedBox(height: 14),

          if (stats.workshopHistory.isEmpty)
            _EmptyHistoryCard()
          else
            ...stats.workshopHistory.map((h) => _WorkshopHistoryCard(history: h)),
        ],
      ),
    );
  }
}

class _KPICard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final List<Color> gradient;

  const _KPICard({
    required this.label,
    required this.value,
    required this.icon,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: GoogleFonts.tajawal(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                height: 1,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.tajawal(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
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
    final fmt = NumberFormat('#,##0', 'en_US');
    final isPositive = history.netBalance >= 0;
    final balanceColor = isPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryIndigo.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.construction_rounded, color: AppColors.primaryIndigo, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(history.workshopTitle, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 14, color: _ink)),
                const SizedBox(height: 4),
                Text(
                  '${history.daysWorked.toStringAsFixed(1)} يوم  ·  ${fmt.format(history.totalEarned)} د.م',
                  style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: _sub),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isPositive ? "+" : ""}${fmt.format(history.netBalance)}',
                style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w900, color: balanceColor),
              ),
              Text('د.م', style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w600, color: _sub)),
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
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          const Icon(Icons.work_off_rounded, size: 40, color: Color(0xFFCBD5E1)),
          const SizedBox(height: 12),
          Text('لا توجد سجلات ورشات بعد', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800, fontSize: 14, color: _sub)),
        ],
      ),
    );
  }
}
