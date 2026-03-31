import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/tracking/presentation/widgets/weekly_settlement_modal.dart';

class WeeklyAttendanceModal extends ConsumerStatefulWidget {
  final String workshopId;
  final String date;
  final List<Worker> workers;

  const WeeklyAttendanceModal({super.key, required this.workshopId, required this.date, required this.workers});

  @override
  ConsumerState<WeeklyAttendanceModal> createState() => _WeeklyAttendanceModalState();
}

class _WeeklyAttendanceModalState extends ConsumerState<WeeklyAttendanceModal> {
  bool _isCalculating = false;
  final ScrollController _headerScrollController = ScrollController();
  final ScrollController _bodyScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _headerScrollController.addListener(() {
      if (_headerScrollController.offset != _bodyScrollController.offset) {
        _bodyScrollController.jumpTo(_headerScrollController.offset);
      }
    });
    _bodyScrollController.addListener(() {
      if (_bodyScrollController.offset != _headerScrollController.offset) {
        _headerScrollController.jumpTo(_bodyScrollController.offset);
      }
    });
  }

  @override
  void dispose() {
    _headerScrollController.dispose();
    _bodyScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dateObj = DateTime.parse(widget.date);
    final monday = dateObj.subtract(Duration(days: dateObj.weekday - 1));
    final weekDates = List.generate(7, (i) => monday.add(Duration(days: i)).toIso8601String().substring(0, 10));
    
    final formattedStart = DateFormat('dd MMMM', 'ar').format(monday);
    final formattedEnd = DateFormat('dd MMMM', 'ar').format(monday.add(const Duration(days: 6)));
    final dateRangeStr = '$formattedStart - $formattedEnd';
    final startDate = monday.toIso8601String().substring(0, 10);
    final endDate = monday.add(const Duration(days: 6)).toIso8601String().substring(0, 10);
    
    final weeklyDataAsync = ref.watch(weeklyAttendanceProvider((
      workshopId: widget.workshopId, 
      startDate: startDate, 
      endDate: endDate
    )));

    final weeklyAdvancesAsync = ref.watch(weeklyAdvancesProvider((
      workshopId: widget.workshopId,
      startDate: startDate,
      endDate: endDate
    )));

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          _buildDragHandle(),
          _buildHeader(context, dateRangeStr),
          Expanded(
            child: weeklyDataAsync.when(
              data: (attData) => weeklyAdvancesAsync.when(
                data: (advData) => _buildStickyTable(context, widget.workers, weekDates, attData, advData),
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo)),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo)),
              error: (e, _) => Center(child: Text('خطأ في تحميل البيانات: $e')),
            ),
          ),
          _buildSettlementButton(context),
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
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.close_rounded, color: Color(0xFF6E7191), size: 20),
            ),
          ),
          Column(
            children: [
              Text('كشف الأجور الأسبوعي', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
              Text(dateRangeStr, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.view_column_rounded, color: AppColors.primaryIndigo, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyTable(BuildContext context, List<Worker> workers, List<String> dates, Map<String, List<Attendance>> attData, Map<String, List<Advance>> advData) {
    const double dayColWidth = 100;
    const double workerColWidth = 120;
    const double rowHeight = 85;

    return Column(
      children: [
        Container(
          color: Colors.white,
          child: Row(
            children: [
              Container(
                width: dayColWidth, height: 60,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.2), left: BorderSide(color: Color(0xFFF1F5F9), width: 1.2))),
                child: Center(child: Text('النهار', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.textSecondary))),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _headerScrollController,
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: workers.asMap().entries.map((entry) {
                      return Container(
                        width: workerColWidth, height: 60,
                        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.2))),
                        child: _buildWorkerHeader(entry.value, entry.key),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            itemCount: dates.length,
            itemBuilder: (ctx, idx) {
              final dateStr = dates[idx];
              return Container(
                color: Colors.white,
                child: Row(
                  children: [
                    Container(
                      width: dayColWidth, height: rowHeight,
                      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.2), left: BorderSide(color: Color(0xFFF1F5F9), width: 1.2))),
                      child: Padding(padding: const EdgeInsets.only(right: 16), child: _buildDayCell(dateStr)),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: idx == 0 ? _bodyScrollController : null,
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: workers.map((worker) {
                            final workerAtts = attData[worker.id] ?? [];
                            final att = workerAtts.isEmpty 
                                ? Attendance(workerId: worker.id, workshopId: widget.workshopId, date: dateStr, status: 0)
                                : workerAtts.firstWhere((a) => a.date == dateStr, orElse: () => Attendance(workerId: worker.id, workshopId: widget.workshopId, date: dateStr, status: 0));
                            
                            final workerAdvs = advData[worker.id] ?? [];
                            final dayAdv = workerAdvs.where((a) => a.date == dateStr).fold(0.0, (sum, a) => sum + a.amount);

                            return Container(
                              width: workerColWidth, height: rowHeight,
                              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.2))),
                              child: _buildValueCell(att, worker, dayAdv),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWorkerHeader(Worker worker, int index) {
    final colors = [AppColors.info, AppColors.danger, AppColors.accentAmber, AppColors.success, AppColors.primaryIndigo];
    final color = colors[index % colors.length];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 30, height: 30,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Center(child: Text(worker.name[0], style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w900, color: color))),
        ),
        const SizedBox(width: 8),
        Text(worker.name, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _buildDayCell(String dateStr) {
    final date = DateTime.parse(dateStr);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(DateFormat('EEEE', 'ar').format(date), style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
        Text(DateFormat('dd').format(date), style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildValueCell(Attendance att, Worker worker, double dayAdv) {
    if (att.status == 0 && dayAdv == 0) return Center(child: Text('--', style: GoogleFonts.tajawal(color: Colors.black26, fontSize: 13, fontWeight: FontWeight.bold)));
    
    final wage = att.customWage ?? worker.defaultWage;
    final total = att.status * wage;
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (total > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
              child: Text('${total.toStringAsFixed(0)}', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.success)),
            ),
          if (dayAdv > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('- ${dayAdv.toStringAsFixed(0)}', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.danger)),
            ),
        ],
      ),
    );
  }

  Widget _buildSettlementButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Material(
        color: const Color(0xFF1E1B4B),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: _isCalculating ? null : () async {
            setState(() => _isCalculating = true);
            await Future.delayed(const Duration(seconds: 3));
            if (!mounted) return;
            setState(() => _isCalculating = false);
            Navigator.pop(context);
            showModalBottomSheet(
              context: context, isScrollControlled: true, backgroundColor: Colors.transparent, useRootNavigator: true, 
              builder: (_) => WeeklySettlementModal(workshopId: widget.workshopId, date: widget.date, workers: widget.workers),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 58, alignment: Alignment.center,
            child: _isCalculating 
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.assignment_turned_in_rounded, color: Colors.white, size: 22),
                    const SizedBox(width: 10),
                    Text('تفاصيل تقارير كشف الأجور', style: GoogleFonts.tajawal(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
          ),
        ),
      ),
    );
  }
}
