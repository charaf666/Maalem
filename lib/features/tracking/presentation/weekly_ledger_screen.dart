import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/workers/domain/worker.dart';

class WeeklyLedgerScreen extends ConsumerStatefulWidget {
  const WeeklyLedgerScreen({super.key});

  @override
  ConsumerState<WeeklyLedgerScreen> createState() => _WeeklyLedgerScreenState();
}

class _WeeklyLedgerScreenState extends ConsumerState<WeeklyLedgerScreen> {
  DateTime _startDate = DateTime.now().subtract(Duration(days: DateTime.now().weekday % 7));

  @override
  Widget build(BuildContext context) {
    final workersAsync = ref.watch(workersListProvider);
    final dates = List.generate(7, (i) => _startDate.add(Duration(days: i)));

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF14142B), size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text('كشف الأجور الأسبوعي', style: GoogleFonts.tajawal(color: const Color(0xFF14142B), fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: Column(
        children: [
          // Week Selector
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded, color: AppColors.primaryIndigo),
                  onPressed: () => setState(() => _startDate = _startDate.subtract(const Duration(days: 7))),
                ),
                Text(
                  '${DateFormat('d MMM', 'ar').format(dates.first)} - ${DateFormat('d MMM yyyy', 'ar').format(dates.last)}',
                  style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 15, color: const Color(0xFF14142B)),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded, color: AppColors.primaryIndigo),
                  onPressed: () => setState(() => _startDate = _startDate.add(const Duration(days: 7))),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: workersAsync.when(
              data: (workers) {
                if (workers.isEmpty) {
                  return const Center(child: Text('لا يوجد عمال'));
                }
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
                          ]
                        ),
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(const Color(0xFFF6F7FB)),
                          columnSpacing: 20,
                          dataRowMinHeight: 60,
                          dataRowMaxHeight: 60,
                          columns: [
                            DataColumn(label: Text('العامل', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, color: const Color(0xFF6E7191)))),
                            ...dates.map((d) => DataColumn(
                              label: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(DateFormat('E', 'ar').format(d), style: GoogleFonts.tajawal(fontSize: 12, color: const Color(0xFF6E7191))),
                                  Text(DateFormat('d').format(d), style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, color: const Color(0xFF14142B))),
                                ],
                              )
                            )),
                            DataColumn(label: Text('الإجمالي', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, color: AppColors.primaryIndigo))),
                          ],
                          rows: workers.map((w) => _buildWorkerRow(w, dates)).toList(),
                        ),
                      ),
                    ),
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  DataRow _buildWorkerRow(Worker worker, List<DateTime> dates) {
    double totalEarned = 0;
    final cells = dates.map((date) {
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      // Fallback workshopId since global isn't correctly aggregated over all in this simple snapshot
      // but 'global' is what we saved in global_tracking_screen updates.
      final attAsync = ref.watch(attendanceForDateProvider((workshopId: 'global', date: dateStr)));
      final att = attAsync.value?.where((a) => a.workerId == worker.id).firstOrNull;
      
      Widget content = const Text('-');
      if (att != null) {
        if (att.status == 1.0) {
          content = const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20);
          totalEarned += worker.defaultWage;
        } else if (att.status == 0.5) {
          content = const Icon(Icons.timelapse_rounded, color: AppColors.accentAmber, size: 20);
          totalEarned += worker.defaultWage * 0.5;
        } else {
          content = const Icon(Icons.cancel_rounded, color: AppColors.danger, size: 20);
        }
      }
      return DataCell(Center(child: content));
    }).toList();

    return DataRow(
      cells: [
        DataCell(Text(worker.name, style: GoogleFonts.tajawal(fontWeight: FontWeight.bold))),
        ...cells,
        DataCell(Text('${totalEarned.toStringAsFixed(0)} درهم', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, color: AppColors.primaryIndigo))),
      ]
    );
  }
}
