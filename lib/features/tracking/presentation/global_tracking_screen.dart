import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:maalem/core/widgets/main_scaffold.dart';
import 'package:maalem/core/tutorial/tutorial_tooltip.dart';

// Design tokens (consistent with dashboard)
const _bg = Color(0xFFF6F7FB);
const _ink = Color(0xFF14142B);
const _sub = Color(0xFF6E7191);
const _line = Color(0xFFEFF0F6);

class GlobalTrackingScreen extends ConsumerStatefulWidget {
  const GlobalTrackingScreen({super.key});

  @override
  ConsumerState<GlobalTrackingScreen> createState() => _GlobalTrackingScreenState();
}

class _GlobalTrackingScreenState extends ConsumerState<GlobalTrackingScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _isProcessing = false;
  final String _globalWsId = 'global'; // Placeholder for global tracking

  final List<Color> _avatarColors = [
    const Color(0xFF6366F1), // Indigo
    const Color(0xFFEC4899), // Pink
    const Color(0xFFF59E0B), // Amber
    const Color(0xFF10B981), // Emerald
    const Color(0xFF3B82F6), // Blue
    const Color(0xFF8B5CF6), // Violet
    const Color(0xFFEF4444), // Red
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(trackingDaoProvider).cleanupFutureData();
      _triggerTrackingTutorial();
    });
  }

  Future<void> _triggerTrackingTutorial() async {
    final prefs = ref.read(prefsProvider);
    final done = prefs.getBool('tracking_tutorial_done_v3') ?? false;
    if (!done) {
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) {
        ShowCaseWidget.of(context).startShowCase([
          TutorialKeys.trackWallet,
          TutorialKeys.trackDate,
          TutorialKeys.trackStatsRow,
          TutorialKeys.trackBulkAction,
        ]);
        await prefs.setBool('tracking_tutorial_done_v3', true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final workersAsync = ref.watch(workersListProvider);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    
    // Watch attendance using the correct Family provider
    final attendanceAsync = ref.watch(attendanceForDateProvider((workshopId: _globalWsId, date: dateStr)));
    final attendance = attendanceAsync.value ?? [];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
                // ── Fixed header ──
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title row
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('كشف الحضور', style: GoogleFonts.tajawal(fontSize: 26, fontWeight: FontWeight.w900, color: _ink)),
                                  const SizedBox(height: 2),
                                  Text('سجّل حضور وتسبيقات العمال يومياً', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w500, color: _sub)),
                                ],
                              ),
                            ),
                            Showcase.withWidget(
                              key: TutorialKeys.trackWallet,
                              width: 310, height: 200,
                              container: buildTutorialTooltip(context,
                                'كشف الأجور الأسبوعي',
                                'اضغط هنا لفتح جدول الأجور الأسبوعي.\nيعرض لك تفاصيل حضور كل عامل وصافي مستحقاته.',
                              ),
                              child: _HeaderActionBtn(
                                icon: Icons.account_balance_wallet_rounded,
                                label: '',
                                onTap: () => _showWeeklyLedger(workersAsync.value ?? []),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Date selector
                        Showcase.withWidget(
                          key: TutorialKeys.trackDate,
                          width: 310, height: 200,
                          container: buildTutorialTooltip(context,
                            'اختيار التاريخ',
                            'مرّر ليسار أو لليمين لتغيير اليوم.\nأو اضغط على التاريخ لاختيار يوم محدد من التقويم.',
                          ),
                          child: _DateSelector(
                            selectedDate: _selectedDate,
                            onDatePicked: (date) => setState(() => _selectedDate = date),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Stats row
                        Showcase.withWidget(
                          key: TutorialKeys.trackStatsRow,
                          width: 310, height: 200,
                          container: buildTutorialTooltip(context,
                            'إحصائيات اليوم',
                            'عدد الحاضرين، نصف اليوم، والغائبين.\nتُحدَّث فوراً عند تغيير حالة أي عامل.',
                          ),
                          child: _StatsRow(
                            present: attendance.where((a) => a.status == 1.0).length,
                            half: attendance.where((a) => a.status == 0.5).length,
                            absent: attendance.where((a) => a.status == 0.0).length,
                            isSunday: _selectedDate.weekday == DateTime.sunday,
                          ),
                        ),

                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

                // ── Quick bulk action ──
                SliverToBoxAdapter(
                  child: Showcase.withWidget(
                    key: TutorialKeys.trackBulkAction,
                    width: 310, height: 200,
                    container: buildTutorialTooltip(context,
                      'تسجيل حضور سريع',
                      'اضغط هنا لتسجيل جميع العمال كحاضرين دفعة واحدة.\nمفيد لتوفير الوقت إذا حضر الجميع.',
                      isLast: true,
                    ),
                    child: _buildQuickActions(workersAsync.value ?? []),
                  ),
                ),

                // ── Worker cards ──
                workersAsync.when(
                  data: (workers) => workers.isEmpty
                      ? SliverFillRemaining(child: _buildEmptyState())
                      : SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (ctx, idx) => _AttendanceWorkerCard(
                                worker: workers[idx],
                                date: dateStr,
                                workshopId: _globalWsId,
                                avatarColor: _avatarColors[idx % _avatarColors.length],
                                key: ValueKey('${workers[idx].id}_$dateStr'),
                              ),
                              childCount: workers.length,
                            ),
                          ),
                        ),
                  loading: () => const SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: _sub))),
                  error: (e, s) => SliverFillRemaining(child: Center(child: Text('Error: $e'))),
                ),
              ],
            ),
          ),
        ),
      );
    }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: const Icon(Icons.people_outline_rounded, size: 32, color: _sub),
          ),
          const SizedBox(height: 20),
          Text('لا يوجد عمال مسجلون', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.bold, color: _ink)),
          const SizedBox(height: 8),
          Text('أضف بعض العمال لتبدأ في تسجيل حضورهم', style: GoogleFonts.tajawal(fontSize: 14, color: _sub)),
        ],
      ),
    );
  }

  Widget _buildQuickActions(List<Worker> workers) {
    if (workers.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
      child: Material(
        color: const Color(0xFF4361EE),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: _isProcessing ? null : () => _confirmAction(context, 'هل تريد تسجيل الجميع كحضور؟', () => _markAllPresent(workers)),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _isProcessing
                ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.done_all_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 10),
                      Text('تسجيل حضور سريع لجميع العمال', style: GoogleFonts.tajawal(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _markAllPresent(List<Worker> workers) async {
    setState(() => _isProcessing = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      await ref.read(attendanceForDateProvider((workshopId: _globalWsId, date: dateStr)).notifier).markAllPresent(workers);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تسجيل حضور جميع العمال')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _confirmAction(BuildContext context, String message, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تأكيد', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        content: Text(message, style: GoogleFonts.tajawal()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إلغاء', style: GoogleFonts.tajawal(color: _sub))),
          TextButton(onPressed: () { Navigator.pop(ctx); onConfirm(); }, child: Text('تأكيد', style: GoogleFonts.tajawal(color: const Color(0xFF4361EE), fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  void _showWeeklyLedger(List<Worker> workers) {
    context.push('/tracking/ledger');
  }
}

// ──────────────────────────── WIDGETS ────────────────────────────

class _HeaderActionBtn extends StatelessWidget {
  final IconData icon; final String label; final VoidCallback onTap;
  const _HeaderActionBtn({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 48, height: 48,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _line)),
          child: Icon(icon, color: _ink, size: 22),
        ),
      ),
    );
  }
}

class _DateSelector extends StatelessWidget {
  final DateTime selectedDate; final Function(DateTime) onDatePicked;
  const _DateSelector({required this.selectedDate, required this.onDatePicked});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _line)),
      child: Row(
        children: [
          IconButton(onPressed: () => onDatePicked(selectedDate.subtract(const Duration(days: 1))), icon: const Icon(Icons.chevron_right_rounded, color: _sub)),
          Expanded(
            child: InkWell(
              onTap: () async {
                final date = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime(2023), lastDate: DateTime.now());
                if (date != null) onDatePicked(date);
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(DateFormat('EEEE', 'ar_MA').format(selectedDate), style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold, color: _ink)),
                  Text(DateFormat('d MMMM yyyy', 'ar_MA').format(selectedDate), style: GoogleFonts.tajawal(fontSize: 11, color: _sub)),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: selectedDate.day == DateTime.now().day && selectedDate.month == DateTime.now().month ? null : () => onDatePicked(selectedDate.add(const Duration(days: 1))),
            icon: const Icon(Icons.chevron_left_rounded, color: _sub),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final int present; final int half; final int absent; final bool isSunday;
  const _StatsRow({required this.present, required this.half, required this.absent, required this.isSunday});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatItem(value: '$present', label: 'حاضر', color: const Color(0xFF10B981)),
        const SizedBox(width: 12),
        _StatItem(value: '$half', label: 'نصف يوم', color: const Color(0xFFF59E0B)),
        const SizedBox(width: 12),
        _StatItem(value: '$absent', label: 'غائب', color: const Color(0xFFEF4444)),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value; final String label; final Color color;
  const _StatItem({required this.value, required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(value, style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
            Text(label, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}

class _AttendanceWorkerCard extends ConsumerWidget {
  final Worker worker; final String date; final String workshopId; final Color avatarColor;
  const _AttendanceWorkerCard({required this.worker, required this.date, required this.workshopId, required this.avatarColor, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendanceAsync = ref.watch(attendanceForDateProvider((workshopId: workshopId, date: date)));
    final advancesAsync = ref.watch(advancesForDateProvider((workshopId: workshopId, date: date)));
    
    final attendance = attendanceAsync.value?.where((a) => a.workerId == worker.id).firstOrNull;
    final advance = advancesAsync.value?.where((a) => a.workerId == worker.id).firstOrNull;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _line)),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: avatarColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Center(child: Text(worker.name[0], style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.bold, color: avatarColor))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(worker.name, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: _ink)),
                    Text(worker.rankLabel, style: GoogleFonts.tajawal(fontSize: 12, color: _sub)),
                  ],
                ),
              ),
              Text('${worker.defaultWage.toStringAsFixed(0)} درهم', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF4361EE))),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _line),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatusToggle(
                label: 'حاضر',
                isSelected: (attendance?.status ?? 0.0) == 1.0,
                color: const Color(0xFF10B981),
                onTap: () => _updateStatus(ref, 1.0),
              ),
              const SizedBox(width: 8),
              _StatusToggle(
                label: 'نصف يوم',
                isSelected: (attendance?.status ?? 0.0) == 0.5,
                color: const Color(0xFFF59E0B),
                onTap: () => _updateStatus(ref, 0.5),
              ),
              const SizedBox(width: 8),
              _StatusToggle(
                label: 'غائب',
                isSelected: attendance != null && attendance.status == 0.0,
                color: const Color(0xFFEF4444),
                onTap: () => _updateStatus(ref, 0.0),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _AdvanceInput(
            currentValue: advance?.amount ?? 0.0,
            onChanged: (val) => _updateAdvance(ref, val),
          ),
        ],
      ),
    );
  }

  Future<void> _updateStatus(WidgetRef ref, double status) async {
     await ref.read(attendanceForDateProvider((workshopId: workshopId, date: date)).notifier).upsertAttendance(
       Attendance(workerId: worker.id, workshopId: workshopId, date: date, status: status, workType: WorkType.daily)
     );
  }

  Future<void> _updateAdvance(WidgetRef ref, double amount) async {
     await ref.read(advancesForDateProvider((workshopId: workshopId, date: date)).notifier).upsertAdvance(
       Advance(workerId: worker.id, workshopId: workshopId, date: date, amount: amount)
     );
  }
}

class _StatusToggle extends StatelessWidget {
  final String label; final bool isSelected; final Color color; final VoidCallback onTap;
  const _StatusToggle({required this.label, required this.isSelected, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isSelected ? color : _line),
          ),
          child: Center(
            child: Text(label, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : _sub)),
          ),
        ),
      ),
    );
  }
}

class _AdvanceInput extends StatefulWidget {
  final double currentValue; final Function(double) onChanged;
  const _AdvanceInput({required this.currentValue, required this.onChanged});
  @override
  State<_AdvanceInput> createState() => _AdvanceInputState();
}

class _AdvanceInputState extends State<_AdvanceInput> {
  late TextEditingController _controller;
  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentValue > 0 ? widget.currentValue.toStringAsFixed(0) : '');
  }
  @override
  void didUpdateWidget(_AdvanceInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentValue != oldWidget.currentValue && !FocusScope.of(context).hasFocus) {
       _controller.text = widget.currentValue > 0 ? widget.currentValue.toStringAsFixed(0) : '';
    }
  }
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Text('تسبيق مالي:', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: _ink)),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold, color: _ink),
              decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 12), hintText: '0.00'),
              onTap: () {
                if (_controller.text == '0') _controller.clear();
              },
              onSubmitted: (val) {
                final amount = double.tryParse(val) ?? 0.0;
                widget.onChanged(amount);
              },
              onChanged: (val) {
                // We update on every change for reactive feel, but might want to debounce
                final amount = double.tryParse(val) ?? 0.0;
                widget.onChanged(amount);
              },
            ),
          ),
          Text('درهم', style: GoogleFonts.tajawal(fontSize: 11, color: _sub)),
        ],
      ),
    );
  }
}
