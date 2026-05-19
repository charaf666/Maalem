import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/tracking/presentation/widgets/weekly_settlement_modal.dart';

// ─── Tokens ──────────────────────────────────────────────────────────────────
const _bg     = Color(0xFFF6F7FB);
const _ink    = Color(0xFF0D0F1A);
const _sub    = Color(0xFF8890A6);
const _line   = Color(0xFFE8EAF0);
const _white  = Colors.white;
const _indigo = Color(0xFF4361EE);

// ─── Layout constants ────────────────────────────────────────────────────────
const double _dayColW    = 80.0;   // fixed left column
const double _workerColW = 100.0;  // each worker column (names + cells share same width)
const double _headerH    = 72.0;
const double _rowH       = 76.0;

class WeeklyAttendanceModal extends ConsumerStatefulWidget {
  final String workshopId;
  final String date;
  final List<Worker> workers;

  const WeeklyAttendanceModal({
    super.key,
    required this.workshopId,
    required this.date,
    required this.workers,
  });

  @override
  ConsumerState<WeeklyAttendanceModal> createState() =>
      _WeeklyAttendanceModalState();
}

class _WeeklyAttendanceModalState
    extends ConsumerState<WeeklyAttendanceModal> {
  bool _isCalculating = false;

  @override
  Widget build(BuildContext context) {
    final dateObj    = DateTime.parse(widget.date);
    final monday     = dateObj.subtract(Duration(days: dateObj.weekday - 1));
    final weekDates  = List.generate(
        7, (i) => monday.add(Duration(days: i)).toIso8601String().substring(0, 10));

    final startDate = weekDates.first;
    final endDate   = weekDates.last;

    final fmtStart = DateFormat('d MMMM', 'ar').format(monday);
    final fmtEnd   = DateFormat('d MMMM', 'ar').format(monday.add(const Duration(days: 6)));

    final attAsync = ref.watch(weeklyAttendanceProvider((
      workshopId: widget.workshopId,
      startDate:  startDate,
      endDate:    endDate,
    )));
    final advAsync = ref.watch(weeklyAdvancesProvider((
      workshopId: widget.workshopId,
      startDate:  startDate,
      endDate:    endDate,
    )));

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.90,
          decoration: const BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(children: [
        // ── Drag handle ────────────────────────────────────────────────────
        Center(
          child: Container(
            width: 40, height: 5,
            margin: const EdgeInsets.only(top: 12, bottom: 6),
            decoration: BoxDecoration(
                color: Colors.black12, borderRadius: BorderRadius.circular(3)),
          ),
        ),

        // ── Title row ──────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                    color: _bg, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.close_rounded, color: _sub, size: 18),
              ),
            ),
            Expanded(
              child: Column(children: [
                Text('كشف الأجور الأسبوعي',
                    style: GoogleFonts.tajawal(
                        fontSize: 17, fontWeight: FontWeight.w900, color: _ink)),
                Text('$fmtStart — $fmtEnd',
                    style: GoogleFonts.tajawal(
                        fontSize: 12, fontWeight: FontWeight.w600, color: _sub)),
              ]),
            ),
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: _indigo.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.table_chart_rounded, color: _indigo, size: 17),
            ),
          ]),
        ),

        // ── Table ──────────────────────────────────────────────────────────
        Expanded(
          child: attAsync.when(
            loading: () => const Center(child: CircularProgressIndicator(color: _indigo)),
            error:   (e, _) => Center(child: Text('خطأ: $e')),
            data:    (attData) => advAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: _indigo)),
              error:   (e, _) => Center(child: Text('خطأ: $e')),
              data:    (advData) => _SyncTable(
                workers:    widget.workers,
                weekDates:  weekDates,
                attData:    attData,
                advData:    advData,
                workshopId: widget.workshopId,
              ),
            ),
          ),
        ),

        // ── Bottom button ──────────────────────────────────────────────────
        _DetailsButton(
          isCalculating: _isCalculating,
          onTap: () async {
            setState(() => _isCalculating = true);
            await Future.delayed(const Duration(milliseconds: 400));
            if (!context.mounted) return;
            setState(() => _isCalculating = false);
            
            Navigator.pop(context);
            
            // We use the same context to show the next modal, but we must check mounted again
            if (!context.mounted) return;
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              useRootNavigator: true,
              builder: (_) => WeeklySettlementModal(
                workshopId: widget.workshopId,
                date:       widget.date,
                workers:    widget.workers,
              ),
            );
          },
        ),
      ]),
        ),
      ),
    );
  }
}

// ─── _SyncTable ───────────────────────────────────────────────────────────────
// Fixed left column (day names) + one horizontal scroll for ALL worker columns.
// Names header and all day rows live inside the SAME SingleChildScrollView,
// so scrolling left/right moves names AND data together — always in sync.
// ─────────────────────────────────────────────────────────────────────────────
class _SyncTable extends StatelessWidget {
  final List<Worker>               workers;
  final List<String>               weekDates;
  final Map<String, List<Attendance>> attData;
  final Map<String, List<Advance>>    advData;
  final String workshopId;

  const _SyncTable({
    required this.workers,
    required this.weekDates,
    required this.attData,
    required this.advData,
    required this.workshopId,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final remainingWidth = availableWidth - _dayColW;
        final numWorkers = workers.length;

        // Calculate dynamic worker column width
        // If columns don't fill the screen, we expand them.
        double colW = _workerColW;
        if (numWorkers > 0) {
          double idealW = remainingWidth / numWorkers;
          if (idealW > _workerColW) {
            colW = idealW;
          }
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Fixed left: day column ─────────────────────────────────────────
            Column(
              children: [
                // Corner header cell
                _DayHeaderCell(),
                // Day label cells
                ...weekDates.map((d) => _DayCell(dateStr: d)),
              ],
            ),

            // ── Scrollable right: worker names + data (one scroll) ─────────────
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Worker names header row
                    _WorkerNamesRow(workers: workers, workerColW: colW),
                    // Data rows — one per day
                    ...weekDates.map((dateStr) => _WorkerDataRow(
                      workers:    workers,
                      dateStr:    dateStr,
                      attData:    attData,
                      advData:    advData,
                      workshopId: workshopId,
                      workerColW: colW,
                    )),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ─── Corner header cell ───────────────────────────────────────────────────────
class _DayHeaderCell extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: _dayColW,
      height: _headerH,
      decoration: BoxDecoration(
        color: _bg,
        border: Border(
          bottom: BorderSide(color: _line, width: 1.5),
          left:   BorderSide(color: _line, width: 1.5),
        ),
      ),
      child: Center(
        child: Text('النهار',
            style: GoogleFonts.tajawal(
                fontSize: 12, fontWeight: FontWeight.w800, color: _sub)),
      ),
    );
  }
}

// ─── Day cell (fixed left column) ────────────────────────────────────────────
class _DayCell extends StatelessWidget {
  final String dateStr;
  const _DayCell({required this.dateStr});

  @override
  Widget build(BuildContext context) {
    final date      = DateTime.parse(dateStr);
    final dayName   = DateFormat('EEEE', 'ar').format(date);
    final dayNum    = DateFormat('d', 'ar').format(date);
    final isToday   = dateStr == DateTime.now().toIso8601String().substring(0, 10);
    final isWeekend = date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

    return Container(
      width: _dayColW,
      height: _rowH,
      decoration: BoxDecoration(
        color: isWeekend
            ? const Color(0xFFF0F2FF)
            : isToday
                ? _indigo.withValues(alpha: 0.05)
                : _white,
        border: Border(
          bottom: BorderSide(color: _line, width: 1),
          left:   BorderSide(color: _line, width: 1.5),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isToday)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              margin: const EdgeInsets.only(bottom: 3),
              decoration: BoxDecoration(
                color: _indigo,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text('اليوم',
                  style: GoogleFonts.tajawal(
                      fontSize: 9, color: _white, fontWeight: FontWeight.w800)),
            ),
          Text(dayName,
              style: GoogleFonts.tajawal(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isToday ? _indigo : _ink)),
          Text(dayNum,
              style: GoogleFonts.tajawal(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isToday ? _indigo : _sub)),
        ],
      ),
    );
  }
}

// ─── Worker names header row ──────────────────────────────────────────────────
class _WorkerNamesRow extends StatelessWidget {
  final List<Worker> workers;
  final double workerColW;
  const _WorkerNamesRow({required this.workers, required this.workerColW});

  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xFF4361EE), Color(0xFFEC4899), Color(0xFFF59E0B),
      Color(0xFF10B981), Color(0xFF8B5CF6), Color(0xFF0891B2),
      Color(0xFFEF4444),
    ];

    return Container(
      height: _headerH,
      decoration: BoxDecoration(
        color: _bg,
        border: Border(bottom: BorderSide(color: _line, width: 1.5)),
      ),
      child: Row(
        children: workers.asMap().entries.map((e) {
          final w     = e.value;
          final color = colors[e.key % colors.length];
          return Container(
            width: workerColW,
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: _line, width: 1)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: Center(
                    child: Text(
                      w.name.isNotEmpty ? w.name[0] : '؟',
                      style: GoogleFonts.tajawal(
                          fontSize: 14, fontWeight: FontWeight.w900, color: _white),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  w.name.length > 7 ? '${w.name.substring(0, 6)}…' : w.name,
                  style: GoogleFonts.tajawal(
                      fontSize: 11, fontWeight: FontWeight.w700, color: _ink),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── One day row (all worker cells for that day) ──────────────────────────────
class _WorkerDataRow extends StatelessWidget {
  final List<Worker>               workers;
  final String                     dateStr;
  final Map<String, List<Attendance>> attData;
  final Map<String, List<Advance>>    advData;
  final String                     workshopId;
  final double                     workerColW;

  const _WorkerDataRow({
    required this.workers,
    required this.dateStr,
    required this.attData,
    required this.advData,
    required this.workshopId,
    required this.workerColW,
  });

  @override
  Widget build(BuildContext context) {
    final date      = DateTime.parse(dateStr);
    final isWeekend = date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

    return Container(
      height: _rowH,
      decoration: BoxDecoration(
        color: isWeekend ? const Color(0xFFF0F2FF) : _white,
        border: Border(bottom: BorderSide(color: _line, width: 1)),
      ),
      child: Row(
        children: workers.map((w) {
          final att = (attData[w.id] ?? []).firstWhere(
            (a) => a.date == dateStr,
            orElse: () => Attendance(
                workerId: w.id,
                workshopId: workshopId,
                date: dateStr,
                status: 0),
          );
          final adv = (advData[w.id] ?? [])
              .where((a) => a.date == dateStr)
              .fold(0.0, (s, a) => s + a.amount);

          final wage   = att.customWage ?? w.defaultWage;
          final earned = att.status * wage;

          return Container(
            width: workerColW,
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: _line, width: 1)),
            ),
            child: _Cell(earned: earned, advance: adv),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Cell content ────────────────────────────────────────────────────────────
class _Cell extends StatelessWidget {
  final double earned, advance;
  const _Cell({required this.earned, required this.advance});

  @override
  Widget build(BuildContext context) {
    if (earned == 0 && advance == 0) {
      return Center(
        child: Text('—',
            style: GoogleFonts.tajawal(
                color: Colors.black26, fontSize: 14, fontWeight: FontWeight.w600)),
      );
    }
    return SizedBox.expand(
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (earned > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(earned.toStringAsFixed(0),
                  style: GoogleFonts.tajawal(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF10B981))),
            ),
          if (advance > 0)
            Positioned(
              bottom: 4,
              child: Text('- ${advance.toStringAsFixed(0)}',
                  style: GoogleFonts.tajawal(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFEF4444))),
            ),
        ],
      ),
    );
  }
}

// ─── Button to open settlement details ───────────────────────────────────────
class _DetailsButton extends StatelessWidget {
  final bool isCalculating;
  final VoidCallback onTap;
  const _DetailsButton({required this.isCalculating, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      child: GestureDetector(
        onTap: isCalculating ? null : onTap,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: const Color(0xFF1E1B4B),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1E1B4B).withValues(alpha: 0.22),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: isCalculating
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: _white, strokeWidth: 2.5))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.assignment_turned_in_rounded,
                        color: _white, size: 20),
                    const SizedBox(width: 10),
                    Text('تفاصيل كشف الأجور',
                        style: GoogleFonts.tajawal(
                            color: _white,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            letterSpacing: 0.3)),
                  ]),
          ),
        ),
      ),
    );
  }
}
