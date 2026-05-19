import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/recent_activity/data/recent_activity_provider.dart';

// ─── Design tokens ────────────────────────────────────────────────────────────
const _ink     = Color(0xFF0D0F1A);
const _sub     = Color(0xFF8890A6);
const _white   = Colors.white;
const _indigo  = Color(0xFF4361EE);
const _emerald = Color(0xFF10B981);
const _rose    = Color(0xFFEF4444);
const _line    = Color(0xFFE8EAF0);

class WeeklySettlementModal extends ConsumerStatefulWidget {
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
  ConsumerState<WeeklySettlementModal> createState() => _WeeklySettlementModalState();
}

class _WeeklySettlementModalState extends ConsumerState<WeeklySettlementModal> {
  bool _isSettling = false;
  bool _settled    = false;

  @override
  Widget build(BuildContext context) {
    final dateObj   = DateTime.parse(widget.date);
    final monday    = dateObj.subtract(Duration(days: dateObj.weekday - 1));
    final startDate = monday.toIso8601String().substring(0, 10);
    final endDate   = monday.add(const Duration(days: 6)).toIso8601String().substring(0, 10);

    final fmtStart = DateFormat('d MMMM', 'ar').format(monday);
    final fmtEnd   = DateFormat('d MMMM yyyy', 'ar').format(monday.add(const Duration(days: 6)));

    final settlementAsync = ref.watch(weeklySettlementProvider((
      workshopId: widget.workshopId,
      startDate:  startDate,
      endDate:    endDate,
    )));

    final now       = DateTime.now();
    final isWeekend = now.weekday == DateTime.saturday || now.weekday == DateTime.sunday;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.92,
          decoration: const BoxDecoration(
            color: Color(0xFFF6F7FB),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(children: [
        // ── Drag handle ────────────────────────────────────────────────────
        Center(child: Container(
          width: 40, height: 5,
          margin: const EdgeInsets.only(top: 12, bottom: 6),
          decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(3)),
        )),

        // ── Header ────────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.chevron_right_rounded, color: _sub, size: 22),
              ),
            ),
            Expanded(child: Column(children: [
              Text('تقرير كشف الأجور',
                  style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w900, color: _ink)),
              Text('$fmtStart — $fmtEnd',
                  style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w600, color: _sub)),
            ])),
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: _indigo.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.assignment_turned_in_rounded, color: _indigo, size: 18),
            ),
          ]),
        ),
        const SizedBox(height: 12),

        // ── Content ───────────────────────────────────────────────────────
        Expanded(
          child: settlementAsync.when(
            loading: () => const Center(child: CircularProgressIndicator(color: _indigo)),
            error:   (e, _) => Center(child: Text('خطأ: $e')),
            data:    (payouts) {
              final active    = payouts.where((p) => p.totalWageEarned > 0 || p.totalAdvances > 0 || p.previousDebt > 0).toList();
              final totalNet  = active.fold(0.0, (s, p) => s + p.netPayout);
              final totalAdv  = active.fold(0.0, (s, p) => s + p.totalAdvances);
              final totalWages = active.fold(0.0, (s, p) => s + p.totalWageEarned);

              return Column(children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                      // ── KPI Banner ─────────────────────────────────────
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1E1B4B), Color(0xFF312E81)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [BoxShadow(
                              color: const Color(0xFF1E1B4B).withValues(alpha: 0.25),
                              blurRadius: 16, offset: const Offset(0, 8))],
                        ),
                        child: Column(children: [
                          Row(children: [
                            Expanded(child: _BannerStat(
                                label: 'إجمالي الأجور',
                                value: '${totalWages.toStringAsFixed(0)} د',
                                icon: Icons.groups_rounded,
                                color: _white)),
                            Container(width: 1, height: 50, color: _white.withValues(alpha: 0.15)),
                            Expanded(child: _BannerStat(
                                label: 'التسبيقات',
                                value: '${totalAdv.toStringAsFixed(0)} د',
                                icon: Icons.payments_rounded,
                                color: const Color(0xFFFCA5A5))),
                          ]),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                            decoration: BoxDecoration(
                                color: _white.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(14)),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('صافي المستحقات للصرف',
                                    style: GoogleFonts.tajawal(
                                        fontSize: 13, fontWeight: FontWeight.w700,
                                        color: _white.withValues(alpha: 0.75))),
                                Text('${totalNet.toStringAsFixed(0)} د',
                                    style: GoogleFonts.tajawal(
                                        fontSize: 22, fontWeight: FontWeight.w900,
                                        color: _white)),
                              ],
                            ),
                          ),
                        ]),
                      ),

                      const SizedBox(height: 24),

                      // ── Workers list header ────────────────────────────
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(children: [
                          Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                                color: _indigo.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.groups_rounded, color: _indigo, size: 16),
                          ),
                          const SizedBox(width: 10),
                          Text('تفاصيل مستحقات العمال',
                              style: GoogleFonts.tajawal(
                                  fontSize: 16, fontWeight: FontWeight.w900, color: _ink)),
                        ]),
                      ),

                      // ── Worker cards ───────────────────────────────────
                      if (active.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(40),
                          decoration: BoxDecoration(
                              color: _white, borderRadius: BorderRadius.circular(20)),
                          child: Center(child: Text(
                            'لا توجد مستحقات مسجلة لهذا الأسبوع',
                            style: GoogleFonts.tajawal(
                                fontSize: 14, color: _sub, fontWeight: FontWeight.w600),
                          )),
                        )
                      else
                        ...active.asMap().entries.map((e) =>
                          _WorkerCard(payout: e.value, index: e.key)),

                      // ── Success banner ─────────────────────────────────
                      if (_settled) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _emerald.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _emerald.withValues(alpha: 0.25)),
                          ),
                          child: Row(children: [
                            const Icon(Icons.check_circle_rounded, color: _emerald, size: 22),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('تمت التصفية بنجاح ✅',
                                  style: GoogleFonts.tajawal(
                                      fontSize: 14, fontWeight: FontWeight.w900, color: _emerald)),
                              Text('تم حفظ أسبوع جديد — تابع التسجيل بحرية',
                                  style: GoogleFonts.tajawal(
                                      fontSize: 11, color: _emerald, fontWeight: FontWeight.w600)),
                            ])),
                          ]),
                        ),
                      ],
                    ]),
                  ),
                ),

                // ── Bottom: settle OR close ────────────────────────────────
                if (!_settled)
                  _SettleAllButton(
                    isWeekend:  isWeekend,
                    isSettling: _isSettling,
                    onTap: (!isWeekend || active.isEmpty)
                        ? null
                        : () => _performSettlement(active),
                  ),

                if (_settled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _emerald,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: Text('ممتاز، إغلاق',
                            style: GoogleFonts.tajawal(
                                fontSize: 16, fontWeight: FontWeight.w900, color: _white)),
                      ),
                    ),
                  ),
              ]);
            },
          ),
        ),
      ]),
        ),
      ),
    );
  }

  // ── Settlement logic ───────────────────────────────────────────────────────
  Future<void> _performSettlement(List<PayoutSummary> payouts) async {
    final confirmed = await _showConfirmDialog();
    if (confirmed != true) return;

    setState(() => _isSettling = true);
    HapticFeedback.mediumImpact();

    try {
      final dao = ref.read(trackingDaoProvider);
      for (final p in payouts) {
        if (p.totalDaysWorked > 0 || p.totalAdvances > 0 || p.previousDebt > 0) {
          await dao.upsertSettlement(Settlement(
            workerId:       p.workerId,
            workshopId:     widget.workshopId,
            settlementDate: DateTime.now(),
            totalWage:      p.totalWageEarned,
            totalAdvances:  p.totalAdvances,
            netAmount:      p.netPayout,
          ));
        }
      }
      
      ref.read(recentActivityProvider.notifier).addLog(
        message: 'تم تخليص العمال وصرف المستحقات (الخلاص الأسبوعي)',
        icon: Icons.payments_rounded,
        color: const Color(0xFF10B981),
      );

      HapticFeedback.heavyImpact();
      if (mounted) setState(() { _isSettling = false; _settled = true; });
    } catch (e) {
      if (mounted) {
        setState(() => _isSettling = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في التصفية: $e'), backgroundColor: _rose));
      }
    }
  }

  Future<bool?> _showConfirmDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Text('تأكيد تصفية الأسبوع',
            style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: _ink),
            textAlign: TextAlign.center),
        content: Text(
          'سيتم تسجيل تصفية الحسابات لجميع العمال وحفظها بشكل دائم.\n\nيمكنك الاطلاع على التصفيات السابقة في أي وقت.',
          style: GoogleFonts.tajawal(fontSize: 13, color: _sub, height: 1.6),
          textAlign: TextAlign.center,
        ),
        actions: [
          Row(children: [
            Expanded(child: TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: _line)),
              ),
              child: Text('إلغاء', style: GoogleFonts.tajawal(color: _sub, fontWeight: FontWeight.w700)),
            )),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _emerald,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: Text('تصفية الآن',
                  style: GoogleFonts.tajawal(color: _white, fontWeight: FontWeight.w900)),
            )),
          ]),
        ],
      ),
    );
  }
}

// ─── Worker payout card ───────────────────────────────────────────────────────
class _WorkerCard extends StatelessWidget {
  final PayoutSummary payout;
  final int index;
  const _WorkerCard({required this.payout, required this.index});

  @override
  Widget build(BuildContext context) {
    final isPos = payout.netPayout >= 0;
    const avatarColors = [
      Color(0xFF4361EE), Color(0xFFEC4899), Color(0xFFF59E0B),
      Color(0xFF10B981), Color(0xFF8B5CF6), Color(0xFF0891B2),
    ];
    final color = avatarColors[index % avatarColors.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [BoxShadow(
            color: _ink.withValues(alpha: 0.03),
            blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(children: [
        // ── Top row ────────────────────────────────────────────────────────
        Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Center(child: Text(
              payout.workerName.isNotEmpty ? payout.workerName[0] : '؟',
              style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: _white),
            )),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(payout.workerName,
                style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: _ink)),
            const SizedBox(height: 2),
            Text('${payout.totalDaysWorked.toStringAsFixed(1)} يوم عمل',
                style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: _sub)),
          ])),
          // Net badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isPos ? _emerald.withValues(alpha: 0.09) : _rose.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(children: [
              Text('${payout.netPayout.abs().toStringAsFixed(0)} د',
                  style: GoogleFonts.tajawal(
                      fontSize: 16, fontWeight: FontWeight.w900,
                      color: isPos ? _emerald : _rose)),
              Text(isPos ? 'مستحق' : 'تجاوز',
                  style: GoogleFonts.tajawal(
                      fontSize: 9, fontWeight: FontWeight.w700,
                      color: isPos ? _emerald : _rose)),
            ]),
          ),
        ]),

        const SizedBox(height: 12),

        // ── Stats row ──────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F7FB),
            borderRadius: BorderRadius.circular(12),
          ),
          child: IntrinsicHeight(child: Row(children: [
            _Stat(label: 'الأجرة المستحقة',
                  value: '${payout.totalWageEarned.toStringAsFixed(0)} د',
                  color: _indigo),
            VerticalDivider(color: _line, width: 1, thickness: 1, indent: 6, endIndent: 6),
            _Stat(label: 'التسبيقات',
                  value: '${payout.totalAdvances.toStringAsFixed(0)} د',
                  color: _rose),
            VerticalDivider(color: _line, width: 1, thickness: 1, indent: 6, endIndent: 6),
            _Stat(label: 'أيام العمل',
                  value: payout.totalDaysWorked.toStringAsFixed(1),
                  color: _emerald),
          ])),
        ),

        // ── Equation ───────────────────────────────────────────────────────
        if (payout.totalAdvances > 0 || payout.previousDebt > 0) ...[
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(payout.totalWageEarned.toStringAsFixed(0),
                style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: _ink)),
            if (payout.previousDebt > 0) ...[
              Text('  −  ', style: GoogleFonts.tajawal(fontSize: 12, color: _sub)),
              Text('${payout.previousDebt.toStringAsFixed(0)} (سلف قديم)',
                  style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w800, color: _rose)),
            ],
            if (payout.totalAdvances > 0) ...[
              Text('  −  ', style: GoogleFonts.tajawal(fontSize: 12, color: _sub)),
              Text(payout.totalAdvances.toStringAsFixed(0),
                  style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: _rose)),
            ],
            Text('  =  ', style: GoogleFonts.tajawal(fontSize: 12, color: _sub)),
            Text('${payout.netPayout.toStringAsFixed(0)} د',
                style: GoogleFonts.tajawal(
                    fontSize: 13, fontWeight: FontWeight.w900,
                    color: isPos ? _emerald : _rose)),
          ]),
        ],
      ]),
    );
  }
}

// ─── Stat mini widget ─────────────────────────────────────────────────────────
class _Stat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Stat({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Text(value, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w900, color: color)),
    const SizedBox(height: 2),
    Text(label, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w600, color: _sub),
        textAlign: TextAlign.center),
  ]));
}

// ─── Banner stat ──────────────────────────────────────────────────────────────
class _BannerStat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _BannerStat({required this.label, required this.value, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => Column(children: [
    Icon(icon, color: color.withValues(alpha: 0.8), size: 20),
    const SizedBox(height: 6),
    Text(value, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: _white)),
    const SizedBox(height: 2),
    Text(label, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w600,
        color: _white.withValues(alpha: 0.60))),
  ]);
}

// ─── Bottom settle button ─────────────────────────────────────────────────────
class _SettleAllButton extends StatelessWidget {
  final bool isWeekend, isSettling;
  final VoidCallback? onTap;
  const _SettleAllButton({required this.isWeekend, required this.isSettling, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Opacity(
        opacity: (!isWeekend && !isSettling) ? 0.45 : 1.0,
        child: GestureDetector(
          onTap: isSettling ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 56,
            decoration: BoxDecoration(
              color: isWeekend ? _emerald : const Color(0xFF475569),
              borderRadius: BorderRadius.circular(18),
              boxShadow: isWeekend
                  ? [BoxShadow(color: _emerald.withValues(alpha: 0.30), blurRadius: 14, offset: const Offset(0, 6))]
                  : [],
            ),
            child: Center(
              child: isSettling
                ? const SizedBox(width: 22, height: 22,
                    child: CircularProgressIndicator(color: _white, strokeWidth: 2.5))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(isWeekend ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                        color: _white, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      isWeekend
                          ? 'تصفية الأسبوع وبدء أسبوع جديد'
                          : 'مغلق — متاح السبت والأحد فقط',
                      style: GoogleFonts.tajawal(
                          color: _white, fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}
