import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/recent_activity/data/recent_activity_provider.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';

class PayoutScreen extends ConsumerStatefulWidget {
  final String workshopId;
  const PayoutScreen({super.key, required this.workshopId});

  @override
  ConsumerState<PayoutScreen> createState() => _PayoutScreenState();
}

class _PayoutScreenState extends ConsumerState<PayoutScreen> {
  List<PayoutSummary>? _payouts;
  bool _isLoading = true;
  DateTime _weekStart = _getLastSunday();
  DateTime _weekEnd = DateTime.now();

  static DateTime _getLastSunday() {
    final now = DateTime.now();
    return now.subtract(Duration(days: now.weekday % 7));
  }

  @override
  void initState() {
    super.initState();
    _calculatePayouts();
  }

  Future<void> _calculatePayouts() async {
    setState(() => _isLoading = true);
    final workersAsync = await ref.read(workshopWorkersProvider(widget.workshopId).future);
    final trackingDao = ref.read(trackingDaoProvider);
    final startStr = DateFormat('yyyy-MM-dd').format(_weekStart);
    final endStr = DateFormat('yyyy-MM-dd').format(_weekEnd);

    final payouts = <PayoutSummary>[];
    for (final worker in workersAsync) {
      final payout = await trackingDao.calculatePayout(
        worker: worker,
        workshopId: widget.workshopId,
        startDate: startStr,
        endDate: endStr,
      );
      payouts.add(payout);
    }

    setState(() {
      _payouts = payouts;
      _isLoading = false;
    });
  }

  Future<void> _settleAll() async {
    if (_payouts == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('تصفية الحساب', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
        content: Text('سيتم تسجيل تصفية الحسابات لكل العمال.\nهل أنت متأكد؟', style: GoogleFonts.tajawal(fontWeight: FontWeight.w600)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: GoogleFonts.tajawal(color: AppColors.textSecondary, fontWeight: FontWeight.w700))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text('تأكيد ✅', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final trackingDao = ref.read(trackingDaoProvider);
      for (final payout in _payouts!) {
        if (payout.totalDaysWorked > 0) {
          final settlement = Settlement(
            workerId: payout.workerId, workshopId: widget.workshopId, settlementDate: DateTime.now(),
            totalWage: payout.totalWageEarned, totalAdvances: payout.totalAdvances, netAmount: payout.netPayout,
          );
          await trackingDao.upsertSettlement(settlement);
        }
      }
      
      ref.read(recentActivityProvider.notifier).addLog(
        message: 'تمت تصفية حسابات العمال بنجاح (الخلاص)',
        icon: Icons.price_check_rounded,
        color: const Color(0xFF10B981),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت التصفية بنجاح ✅'), backgroundColor: AppColors.success));
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalNet = _payouts?.fold<double>(0, (sum, p) => sum + p.netPayout) ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('تصفية الحساب', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accentAmber))
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  color: AppColors.primaryIndigo.withValues(alpha: 0.05),
                  child: Row(
                    children: [
                      const Icon(Icons.date_range_rounded, size: 20, color: AppColors.primaryIndigo),
                      const SizedBox(width: 10),
                      Text(
                        'الفترة: ${DateFormat('dd/MM', 'ar').format(_weekStart)} إلى ${DateFormat('dd/MM', 'ar').format(_weekEnd)}',
                        style: GoogleFonts.tajawal(fontWeight: FontWeight.w800, color: AppColors.primaryIndigo),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () async {
                          final picked = await showDateRangePicker(
                            context: context, firstDate: DateTime.now().subtract(const Duration(days: 90)), lastDate: DateTime.now(),
                            initialDateRange: DateTimeRange(start: _weekStart, end: _weekEnd),
                          );
                          if (picked != null) { _weekStart = picked.start; _weekEnd = picked.end; _calculatePayouts(); }
                        },
                        child: Text('تعديل', style: GoogleFonts.tajawal(color: AppColors.accentAmber, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _payouts == null || _payouts!.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: _payouts!.length,
                          itemBuilder: (context, index) {
                            final p = _payouts![index];
                            final isPositive = p.netPayout >= 0;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
                                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.workerName, style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      _PayoutDetail(label: 'أيام العمل', value: p.totalDaysWorked.toStringAsFixed(1), color: AppColors.info),
                                      _PayoutDetail(label: 'الأجرة', value: p.totalWageEarned.toStringAsFixed(0), color: AppColors.success),
                                      _PayoutDetail(label: 'التسبيقات', value: p.totalAdvances.toStringAsFixed(0), color: AppColors.danger),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: isPositive ? AppColors.success.withValues(alpha: 0.05) : AppColors.danger.withValues(alpha: 0.05),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('صافي الحساب', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800, color: isPositive ? AppColors.success : AppColors.danger)),
                                        Text(
                                          '${p.netPayout.toStringAsFixed(0)} درهم',
                                          style: GoogleFonts.tajawal(fontSize: 22, fontWeight: FontWeight.w900, color: isPositive ? AppColors.success : AppColors.danger),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, -6))],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('إجمالي المبلغ المراد صرفه', style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textSecondary)),
                          Text(
                            '${totalNet.toStringAsFixed(0)} درهم',
                            style: GoogleFonts.tajawal(fontSize: 24, fontWeight: FontWeight.w900, color: totalNet >= 0 ? AppColors.success : AppColors.danger),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: ElevatedButton(
                          onPressed: _settleAll,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                            elevation: 4,
                            shadowColor: AppColors.success.withValues(alpha: 0.3),
                          ),
                          child: Text('تصفية الحساب بالكامل 💰', style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.money_off_csred_rounded, size: 64, color: AppColors.textSecondary),
          const SizedBox(height: 16),
          Text('لا يوجد عمال في هذه الفترة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _PayoutDetail extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _PayoutDetail({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
          const SizedBox(height: 4),
          Text(label, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
