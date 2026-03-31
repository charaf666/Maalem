import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';
import 'package:maalem/features/workers/domain/worker.dart';

class WeeklySettlementModal extends ConsumerWidget {
  final String workshopId;
  final String date;
  final List<Worker> workers;

  const WeeklySettlementModal({
    super.key,
    required this.workshopId,
    required this.date,
    required this.workers,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Generate dates for current week
    final dateObj = DateTime.parse(date);
    final monday = dateObj.subtract(Duration(days: dateObj.weekday - 1));
    final startDate = monday.toIso8601String().substring(0, 10);
    final endDate = monday.add(const Duration(days: 6)).toIso8601String().substring(0, 10);
    
    final formattedStart = DateFormat('dd MMMM', 'ar').format(monday);
    final formattedEnd = DateFormat('dd MMMM', 'ar').format(monday.add(const Duration(days: 6)));
    final dateRangeStr = '$formattedStart - $formattedEnd';

    final settlementAsync = ref.watch(weeklySettlementProvider((
      workshopId: workshopId,
      startDate: startDate,
      endDate: endDate,
    )));

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          _buildDragHandle(),
          _buildHeader(context, dateRangeStr),
          Expanded(
            child: settlementAsync.when(
              data: (payouts) => _buildContent(context, payouts),
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo)),
              error: (e, _) => Center(child: Text('خطأ في تحميل البيانات: $e')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDragHandle() {
    return Center(
      child: Container(
        width: 40, height: 5,
        margin: const EdgeInsets.only(top: 12, bottom: 8),
        decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(3)),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String dateRangeStr) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back/Close Button
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(color: Colors.transparent),
              child: const Icon(Icons.chevron_right_rounded, color: Color(0xFF6E7191), size: 28),
            ),
          ),
          
          // Title
          Column(
            children: [
              Text('تقرير كشف الأجور', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
              Text(dateRangeStr, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
            ],
          ),
          
          // Right Icon
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFE2E8F0).withValues(alpha: 0.5), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.assignment_turned_in_rounded, color: Color(0xFF1E1B4B), size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<PayoutSummary> payouts) {
    // Calculate totals
    var totalNet = 0.0;
    var totalAdvances = 0.0;
    for (final p in payouts) {
      if (p.totalWageEarned > 0) {
        totalNet += p.netPayout;
        totalAdvances += p.totalAdvances;
      }
    }

    final isWeekend = DateTime.now().weekday == DateTime.saturday || DateTime.now().weekday == DateTime.sunday;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSummaryCards(totalNet, totalAdvances),
                const SizedBox(height: 24),
                Text('تفاصيل تصفية مستحقات العمال', 
                  style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                _buildWorkersList(payouts),
              ],
            ),
          ),
        ),
        _buildBottomAction(context, isWeekend),
      ],
    );
  }

  Widget _buildSummaryCards(double totalNet, double totalAdvances) {
    return Row(
      children: [
        // Net Card (Dark Blue)
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B4B),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: const Color(0xFF1E1B4B).withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Column(
              children: [
                Text('إجمالي المستحقات\nالمتبقية', textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white70, height: 1.3)),
                const SizedBox(height: 8),
                Text('${totalNet.toStringAsFixed(0)} درهم', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Advances Card (Light Red)
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFECDD3), width: 1),
            ),
            child: Column(
              children: [
                Text('إجمالي المستحقات\nالمدفوعة مسبقاً', textAlign: TextAlign.center, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF9F1239), height: 1.3)),
                const SizedBox(height: 8),
                Text('${totalAdvances.toStringAsFixed(0)} درهم', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: const Color(0xFFE11D48))),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkersList(List<PayoutSummary> payouts) {
    // Filter only workers who actually worked
    final activePayouts = payouts.where((p) => p.totalWageEarned > 0).toList();
    
    if (activePayouts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
        child: const Center(child: Text('لا توجد مستحقات مسجلة لهذا الأسبوع')),
      );
    }

    final avatarColors = [
      const Color(0xFF6366F1), const Color(0xFFEC4899), const Color(0xFFF59E0B), 
      const Color(0xFF10B981), const Color(0xFF3B82F6), const Color(0xFF8B5CF6)
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: activePayouts.length,
        separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
        itemBuilder: (context, index) {
          final p = activePayouts[index];
          final color = avatarColors[index % avatarColors.length];
          return _buildWorkerRow(p, color);
        },
      ),
    );
  }

  Widget _buildWorkerRow(PayoutSummary payout, Color avatarColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Math & Net Amount (Left side in RTL screenshot)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('${payout.totalWageEarned.toStringAsFixed(0)}', style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
                  if (payout.totalAdvances > 0) ...[
                    const SizedBox(width: 4),
                    Text('—', style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF94A3B8))),
                    const SizedBox(width: 4),
                    Text('${payout.totalAdvances.toStringAsFixed(0)}', style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w900, color: const Color(0xFFE11D48))),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text('${payout.netPayout.toStringAsFixed(0)} درهم', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: const Color(0xFF10B981))),
            ],
          ),
          
          // Avatar & Name (Right side in RTL screenshot)
          Row(
            children: [
              Text(payout.workerName, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
              const SizedBox(width: 12),
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(color: avatarColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Center(child: Text(payout.workerName[0], style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w900, color: avatarColor))),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomAction(BuildContext context, bool isWeekend) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Material(
        color: isWeekend ? const Color(0xFFF59E0B) : const Color(0xFF334155),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            if (!isWeekend) {
              _showWeekendWarning(context);
              return;
            }
            // Perform weekly settlement logic
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 56,
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(isWeekend ? Icons.check_circle_rounded : Icons.lock_outline_rounded, color: Colors.white, size: 24),
                const SizedBox(width: 10),
                Text('تصفية الأسبوع', style: GoogleFonts.tajawal(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showWeekendWarning(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(color: Color(0xFF1E1B4B), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.info_outline_rounded, color: Color(0xFFF59E0B), size: 48),
            const SizedBox(height: 16),
            Text(
              'تنبيه الحساب لم يكتمل',
              style: GoogleFonts.tajawal(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            Text(
              'عذراً، هذا الخيار متاح فقط خلال عطلة نهاية الأسبوع لضمان دقة واكتمال الحسابات النهائية.',
              textAlign: TextAlign.center,
              style: GoogleFonts.tajawal(color: Colors.white70, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF334155), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                child: const Text('حسناً، فهمت'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
