import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';
import 'package:maalem/features/tracking/presentation/widgets/weekly_attendance_modal.dart';

// Design tokens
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
  final String _globalWsId = 'none';

  final List<Color> _avatarColors = [
    const Color(0xFF6366F1), const Color(0xFFEC4899), const Color(0xFFF59E0B), 
    const Color(0xFF10B981), const Color(0xFF3B82F6), const Color(0xFF8B5CF6), const Color(0xFFEF4444),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) { ref.read(trackingDaoProvider).cleanupFutureData(); });
  }

  @override
  Widget build(BuildContext context) {
    final workersAsync = ref.watch(workersListProvider);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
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
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('كشف الحضور', style: GoogleFonts.tajawal(fontSize: 26, fontWeight: FontWeight.w900, color: _ink)),
                                const SizedBox(height: 2),
                                Text('سجل حضور وتسبيقات العمال يومياً', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w500, color: _sub)),
                              ],
                            ),
                          ),
                          _HeaderActionBtn(icon: Icons.account_balance_wallet_rounded, label: '', onTap: () => _showWeeklyLedger(workersAsync.value ?? [])),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _DateSelector(selectedDate: _selectedDate, onDatePicked: (date) => setState(() => _selectedDate = date)),
                      const SizedBox(height: 16),
                      _StatsRow(
                        present: attendance.where((a) => a.status == 1.0).length,
                        half: attendance.where((a) => a.status == 0.5).length,
                        absent: attendance.where((a) => a.status == 0.0).length,
                        isSunday: _selectedDate.weekday == DateTime.sunday,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(child: _buildQuickActions(workersAsync.value ?? [])),
              workersAsync.when(
                data: (workers) => workers.isEmpty
                    ? SliverFillRemaining(child: _buildEmptyState())
                    : SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (ctx, idx) => _AttendanceWorkerCard(
                              worker: workers[idx], date: dateStr, workshopId: _globalWsId,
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
          Container(width: 80, height: 80, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.people_outline_rounded, size: 32, color: _sub)),
          const SizedBox(height: 20),
          Text('لا يوجد عمال مسجلون', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.bold, color: _ink)),
          const SizedBox(height: 8),
          Text('أضف عمالاً للبدء في تتبع الحضور', style: GoogleFonts.tajawal(fontSize: 14, color: _sub)),
        ],
      ),
    );
  }

  Widget _buildQuickActions(List<Worker> workers) {
    if (workers.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
      child: Material(
        color: const Color(0xFF1E1B4B), borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: _isProcessing ? null : () => _confirmAction(context, 'هل أنت متأكد من تسجيل حضور جميع العمال لهذا اليوم؟', () => _markAllPresent(workers)),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 52, padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _isProcessing
                ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)))
                : Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text('تسجيل حضور سريع للجميع', style: GoogleFonts.tajawal(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)), const SizedBox(width: 10), const Icon(Icons.done_all_rounded, color: Colors.white, size: 20)]),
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
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally { if (mounted) setState(() => _isProcessing = false); }
  }

  void _confirmAction(BuildContext context, String message, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تأكيد الإجراء', style: GoogleFonts.tajawal(fontWeight: FontWeight.bold)),
        content: Text(message, style: GoogleFonts.tajawal()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إلغاء', style: GoogleFonts.tajawal(color: _sub))),
          TextButton(onPressed: () { Navigator.pop(ctx); onConfirm(); }, child: Text('تأكيد الآن', style: GoogleFonts.tajawal(color: const Color(0xFF4361EE), fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  void _showWeeklyLedger(List<Worker> workers) {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, useRootNavigator: true, builder: (_) => WeeklyAttendanceModal(workshopId: _globalWsId, date: dateStr, workers: workers));
  }
}

// ──────────────────────────── WIDGETS ────────────────────────────

class _HeaderActionBtn extends StatelessWidget {
  final IconData icon; final String label; final VoidCallback onTap;
  const _HeaderActionBtn({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white, borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(16),
        child: Container(width: 48, height: 48, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _line)), child: Icon(icon, color: _ink, size: 22)),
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
      height: 64, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _line)),
      child: Row(
        children: [
          IconButton(onPressed: () => onDatePicked(selectedDate.subtract(const Duration(days: 1))), icon: const Icon(Icons.chevron_right_rounded, color: _sub)),
          Expanded(
            child: InkWell(
              onTap: () async {
                final date = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime(2023), lastDate: DateTime.now());
                if (date != null) onDatePicked(date);
              },
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(DateFormat('EEEE', 'ar').format(selectedDate), style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.bold, color: _ink)), Text(DateFormat('d MMMM yyyy', 'ar').format(selectedDate), style: GoogleFonts.tajawal(fontSize: 11, color: _sub))]),
            ),
          ),
          IconButton(onPressed: selectedDate.day == DateTime.now().day && selectedDate.month == DateTime.now().month ? null : () => onDatePicked(selectedDate.add(const Duration(days: 1))), icon: const Icon(Icons.chevron_left_rounded, color: _sub)),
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _line)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _StatItem(value: '$present', label: 'حاضر', color: const Color(0xFF10B981), icon: Icons.check_circle_outline_rounded),
          Container(width: 1, height: 40, color: _line),
          _StatItem(value: '$half', label: 'نصف يوم', color: const Color(0xFFF59E0B), icon: Icons.timelapse_rounded),
          Container(width: 1, height: 40, color: _line),
          _StatItem(value: '$absent', label: isSunday ? 'عطلة' : 'غائب', color: const Color(0xFFEF4444), icon: Icons.cancel_outlined),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value; final String label; final Color color; final IconData icon;
  const _StatItem({required this.value, required this.label, required this.color, required this.icon});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [Icon(icon, color: color, size: 22), const SizedBox(height: 6), Text(value, style: GoogleFonts.tajawal(fontSize: 22, fontWeight: FontWeight.w900, color: _ink, height: 1.0)), Text(label, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: _sub))]),
    );
  }
}

class _AttendanceWorkerCard extends ConsumerWidget {
  final Worker worker; final String date; final String workshopId; final Color avatarColor;
  const _AttendanceWorkerCard({required this.worker, required this.date, required this.workshopId, required this.avatarColor, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendanceForDate = ref.watch(attendanceForDateProvider((workshopId: workshopId, date: date)));
    final attendanceList = attendanceForDate.value ?? [];
    final attendance = attendanceList.where((a) => a.workerId == worker.id).firstOrNull;
    
    final advancesForDate = ref.watch(advancesForDateProvider((workshopId: workshopId, date: date)));
    final advancesList = advancesForDate.value ?? [];
    final advance = advancesList.where((a) => a.workerId == worker.id).firstOrNull;

    final type = attendance?.workType ?? WorkType.daily;
    final isPieces = type == WorkType.piecework;

    return Container(
      margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)]),
      child: Column(
        children: [
          _buildInfoRow(context, ref, attendance, type),
          const SizedBox(height: 16),
          _buildStatusRow(context, ref, attendance),
          const SizedBox(height: 12),
          _buildFinancialInputs(context, ref, attendance, advance, isPieces),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, WidgetRef ref, Attendance? attendance, WorkType type) {
    final isSarbis = type == WorkType.daily;
    final label = isSarbis ? 'سربيس' : 'عطش';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: avatarColor.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(16)), child: Center(child: Text(worker.name[0], style: GoogleFonts.tajawal(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(worker.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: _ink)),
              const SizedBox(height: 4),
              Row(children: [Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(6)), child: Text(worker.rankLabel, style: GoogleFonts.tajawal(fontSize: 10, color: _sub, fontWeight: FontWeight.bold))), const SizedBox(width: 8), Text('${worker.defaultWage.toStringAsFixed(0)} درهم/يوم', style: GoogleFonts.tajawal(fontSize: 10, color: _sub, fontWeight: FontWeight.bold))])
            ],
          ),
        ),
        InkWell(
          onTap: () async {
            final targetLabel = isSarbis ? 'عطش' : 'سربيس';
            final confirm = await _showConfirmDialog(context, 'تغيير نظام العمل', 'هل أنت متأكد من تغيير نظام العمل إلى "$targetLabel"؟');
            if (confirm == true) { _updateWorkType(ref, isSarbis ? WorkType.piecework : WorkType.daily, attendance); }
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: isSarbis ? AppColors.primaryIndigo : const Color(0xFFF59E0B), borderRadius: BorderRadius.circular(8)),
            child: Row(children: [Icon(isSarbis ? Icons.flash_on_rounded : Icons.handyman_rounded, size: 14, color: Colors.white), const SizedBox(width: 4), Text(label, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white))]),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusRow(BuildContext context, WidgetRef ref, Attendance? attendance) {
    return Row(
      children: [
        _StatusToggle(label: 'حاضر', icon: Icons.check_circle_rounded, isSelected: attendance != null && attendance.status == 1.0, color: const Color(0xFF10B981), onTap: () => _confirmAndStatus(context, ref, 1.0, attendance)),
        const SizedBox(width: 8),
        _StatusToggle(label: 'نصف يوم', icon: Icons.timelapse_rounded, isSelected: attendance != null && attendance.status == 0.5, color: const Color(0xFFF59E0B), onTap: () => _confirmAndStatus(context, ref, 0.5, attendance)),
        const SizedBox(width: 8),
        _StatusToggle(label: 'غائب', icon: Icons.cancel_rounded, isSelected: attendance != null && attendance.status == 0.0, color: const Color(0xFFEF4444), onTap: () => _confirmAndStatus(context, ref, 0.0, attendance)),
      ],
    );
  }

  Widget _buildFinancialInputs(BuildContext context, WidgetRef ref, Attendance? attendance, Advance? advance, bool isPieces) {
    return Row(
      children: [
        Expanded(child: _SmallInput(label: 'تسبيق (درهم)', currentValue: advance?.amount ?? 0.0, icon: Icons.money_off_csred_outlined, isAdvance: true, onConfirmed: (val) => _updateAdvance(ref, val))),
        const SizedBox(width: 12),
        Expanded(child: _SmallInput(label: isPieces ? 'ثمن الخدمة' : 'ثمن اليوم', currentValue: attendance?.customWage ?? worker.defaultWage, icon: Icons.payments_outlined, onConfirmed: (val) => _updateWage(ref, val, attendance))),
      ],
    );
  }

  void _confirmAndStatus(BuildContext context, WidgetRef ref, double status, Attendance? current) async {
    if (current != null && current.status == status) return;
    if (current == null) { await ref.read(attendanceForDateProvider((workshopId: workshopId, date: date)).notifier).upsertAttendance(Attendance(workerId: worker.id, workshopId: workshopId, date: date, status: status, workType: WorkType.daily)); return; }
    final labels = {1.0: 'حاضر', 0.5: 'نصف يوم', 0.0: 'غائب'};
    final confirm = await _showConfirmDialog(context, 'تأكيد تعديل الحالة', 'هل أنت متأكد من تغيير حالة العامل إلى "${labels[status]}"؟');
    if (confirm == true) { await ref.read(attendanceForDateProvider((workshopId: workshopId, date: date)).notifier).upsertAttendance(current.copyWith(status: status)); }
  }

  Future<bool?> _showConfirmDialog(BuildContext context, String title, String msg) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, textAlign: TextAlign.right, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
        content: Text(msg, textAlign: TextAlign.right),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأكيد الآن')),
        ],
      ),
    );
  }

  Future<void> _updateWorkType(WidgetRef ref, WorkType type, Attendance? current) async { await ref.read(attendanceForDateProvider((workshopId: workshopId, date: date)).notifier).upsertAttendance((current ?? Attendance(workerId: worker.id, workshopId: workshopId, date: date)).copyWith(workType: type)); }
  Future<void> _updateWage(WidgetRef ref, double wage, Attendance? current) async { await ref.read(attendanceForDateProvider((workshopId: workshopId, date: date)).notifier).upsertAttendance((current ?? Attendance(workerId: worker.id, workshopId: workshopId, date: date)).copyWith(customWage: wage)); }
  Future<void> _updateAdvance(WidgetRef ref, double amount) async { await ref.read(advancesForDateProvider((workshopId: workshopId, date: date)).notifier).upsertAdvance(Advance(workerId: worker.id, workshopId: workshopId, date: date, amount: amount)); }
}

class _SmallInput extends StatefulWidget {
  final String label; final double currentValue; final IconData icon; final Function(double) onConfirmed; final bool isAdvance;
  const _SmallInput({required this.label, required this.currentValue, required this.icon, required this.onConfirmed, this.isAdvance = false});
  @override
  State<_SmallInput> createState() => _SmallInputState();
}

class _SmallInputState extends State<_SmallInput> {
  late TextEditingController _controller;
  @override
  void initState() { super.initState(); _controller = TextEditingController(text: widget.currentValue > 0 ? widget.currentValue.toStringAsFixed(0) : ''); }
  @override
  void didUpdateWidget(_SmallInput oldWidget) { super.didUpdateWidget(oldWidget); if (!FocusScope.of(context).hasFocus && widget.currentValue != oldWidget.currentValue) { _controller.text = widget.currentValue > 0 ? widget.currentValue.toStringAsFixed(0) : ''; } }

  void _handleSubmission(String val) async {
    final amount = double.tryParse(val) ?? 0.0;
    if (amount == widget.currentValue) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('تأكيد ${widget.isAdvance ? "التسبيق" : "الثمن"}', textAlign: TextAlign.right, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
        content: Text('هل أنت متأكد من تسجيل مبلغ $amount درهم؟', textAlign: TextAlign.right),
        actions: [
          TextButton(onPressed: () { _controller.text = widget.currentValue > 0 ? widget.currentValue.toStringAsFixed(0) : ''; Navigator.pop(ctx, false); }, child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأكيد وحفظ')),
        ],
      ),
    );

    if (confirm == true) { widget.onConfirmed(amount); }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(widget.label, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.bold, color: _sub)),
        const SizedBox(height: 6),
        Container(
          height: 48, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller, keyboardType: TextInputType.number, textAlign: TextAlign.center,
                  maxLength: 6, inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w900, color: _ink),
                  decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero, counterText: ''),
                  onSubmitted: _handleSubmission,
                  onTapOutside: (e) { FocusScope.of(context).unfocus(); _handleSubmission(_controller.text); },
                ),
              ),
              Padding(padding: const EdgeInsets.only(left: 14), child: Icon(widget.icon, size: 18, color: _sub)),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusToggle extends StatelessWidget {
  final String label; final IconData icon; final bool isSelected; final Color color; final VoidCallback onTap;
  const _StatusToggle({required this.label, required this.icon, required this.isSelected, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(color: isSelected ? color.withValues(alpha: 0.08) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: isSelected ? color : _line)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 16, color: color), const SizedBox(width: 6), Text(label, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w800, color: color))]),
        ),
      ),
    );
  }
}
