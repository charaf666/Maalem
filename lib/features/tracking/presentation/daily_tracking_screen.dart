import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/chantiers/domain/chantier.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/tracking/domain/tracking_models.dart';
import 'package:intl/intl.dart';

class DailyTrackingScreen extends ConsumerWidget {
  final String workshopId;
  final String date;

  const DailyTrackingScreen({super.key, required this.workshopId, required this.date});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workersAsync = ref.watch(workshopWorkersProvider(workshopId));
    final attendanceAsync = ref.watch(attendanceForDateProvider((workshopId: workshopId, date: date)));
    final advancesAsync = ref.watch(advancesForDateProvider((workshopId: workshopId, date: date)));
    final workshopsAsync = ref.watch(workshopsListProvider);
    
    final workshop = workshopsAsync.value?.firstWhere((w) => w.id == workshopId, orElse: () => Workshop(title: 'الورشة'));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          _buildHeader(context, workshop, date),
          _buildStats(workersAsync, attendanceAsync),
          _buildFilters(),
          _buildWorkersList(workersAsync, attendanceAsync, advancesAsync),
        ],
      ),
      floatingActionButton: _buildQuickActions(context, ref, workersAsync.value ?? []),
    );
  }

  Widget _buildHeader(BuildContext context, Workshop? workshop, String date) {
    return SliverAppBar(
      expandedHeight: 180,
      pinned: true,
      backgroundColor: AppColors.primaryIndigo,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primaryIndigo, Color(0xFF1E1B4B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            Positioned(
              right: -50, top: -50,
              child: Container(width: 200, height: 200, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), shape: BoxShape.circle)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(workshop?.title ?? 'ورشة العمل', style: GoogleFonts.tajawal(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, size: 14, color: Colors.white70),
                      const SizedBox(width: 8),
                      Text(DateFormat('EEEE, d MMMM yyyy', 'ar').format(DateTime.parse(date)), 
                           style: GoogleFonts.tajawal(fontSize: 14, color: Colors.white70, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStats(AsyncValue<List<Worker>> workers, AsyncValue<List<dynamic>> attendance) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: Row(
          children: [
            _StatCard(
              label: 'إجمالي العمال',
              value: workers.when(data: (w) => w.length.toString(), loading: () => '...', error: (_, _) => '0'),
              icon: Icons.people_alt_rounded,
              color: AppColors.primaryIndigo,
            ),
            const SizedBox(width: 16),
            _StatCard(
              label: 'حاضرون اليوم',
              value: attendance.when(data: (a) => a.where((at) => at.status > 0).length.toString(), loading: () => '...', error: (_, _) => '0'),
              icon: Icons.check_circle_rounded,
              color: AppColors.success,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _FilterHeaderDelegate(),
    );
  }

  Widget _buildWorkersList(AsyncValue<List<Worker>> workers, AsyncValue<List<Attendance>> attendance, AsyncValue<List<Advance>> advances) {
    return workers.when(
      data: (workerList) => SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final worker = workerList[index];
              final att = attendance.value?.firstWhere((a) => a.workerId == worker.id, orElse: () => Attendance(workerId: worker.id, workshopId: workshopId, date: date, status: 0.0));
              final adv = advances.value?.firstWhere((a) => a.workerId == worker.id, orElse: () => Advance(workerId: worker.id, workshopId: workshopId, date: date, amount: 0.0));
              return _WorkerAttendanceTile(worker: worker, attendance: att, advance: adv, date: date, workshopId: workshopId);
            },
            childCount: workerList.length,
          ),
        ),
      ),
      loading: () => const SliverFillRemaining(child: Center(child: CircularProgressIndicator())),
      error: (e, s) => SliverFillRemaining(child: Center(child: Text('خطأ: $e'))),
    );
  }

  Widget _buildQuickActions(BuildContext context, WidgetRef ref, List<Worker> workers) {
    final bool isEmpty = workers.isEmpty;
    return FloatingActionButton.extended(
      onPressed: isEmpty
          ? null
          : () async {
              await ref.read(attendanceForDateProvider((workshopId: workshopId, date: date)).notifier).markAllPresent(workers);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تسجيل حضور جميع العمال')));
              }
            },
      icon: Icon(Icons.done_all_rounded, color: Colors.white.withValues(alpha: isEmpty ? 0.4 : 1.0)),
      label: Text(
        'تحضير الكل',
        style: GoogleFonts.tajawal(
          fontWeight: FontWeight.w800,
          color: Colors.white.withValues(alpha: isEmpty ? 0.4 : 1.0),
        ),
      ),
      backgroundColor: AppColors.accentAmber.withValues(alpha: isEmpty ? 0.3 : 1.0),
      elevation: isEmpty ? 0 : 4,
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(value, style: GoogleFonts.tajawal(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
            Text(label, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _FilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          _FilterChip(label: 'الكل', isSelected: true, onTap: () {}),
          const SizedBox(width: 8),
          _FilterChip(label: 'حاضر', isSelected: false, onTap: () {}),
          const SizedBox(width: 8),
          _FilterChip(label: 'غائب', isSelected: false, onTap: () {}),
        ],
      ),
    );
  }

  @override
  double get maxExtent => 64;
  @override
  double get minExtent => 64;
  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => false;
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryIndigo : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? AppColors.primaryIndigo : AppColors.border),
        ),
        child: Text(label, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w700, color: isSelected ? Colors.white : AppColors.textSecondary)),
      ),
    );
  }
}

class _WorkerAttendanceTile extends ConsumerWidget {
  final Worker worker;
  final Attendance? attendance;
  final Advance? advance;
  final String date;
  final String workshopId;

  const _WorkerAttendanceTile({required this.worker, required this.attendance, required this.advance, required this.date, required this.workshopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPresent = (attendance?.status ?? 0) > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isPresent ? AppColors.success.withValues(alpha: 0.3) : AppColors.border),
      ),
      child: Row(
        children: [
          _buildAvatar(worker),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(worker.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                Text(worker.rankLabel, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              ],
            ),
          ),
          _buildAttendanceToggle(context, ref, isPresent),
          const SizedBox(width: 8),
          _buildAdvanceButton(context, ref),
        ],
      ),
    );
  }

  Widget _buildAvatar(Worker worker) {
    return Container(
      width: 48, height: 48,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryIndigo, AppColors.primaryIndigo.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(child: Text(worker.name[0], style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white))),
    );
  }

  Widget _buildAttendanceToggle(BuildContext context, WidgetRef ref, bool isPresent) {
    return InkWell(
      onTap: () {
        final att = attendance ?? Attendance(workerId: worker.id, workshopId: workshopId, date: date);
        final newAttendance = att.copyWith(
          status: isPresent ? 0.0 : 1.0,
        );
        ref.read(attendanceForDateProvider((workshopId: workshopId, date: date)).notifier).upsertAttendance(newAttendance);
        HapticFeedback.lightImpact();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isPresent ? AppColors.success : AppColors.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(isPresent ? 'حاضر' : 'غائب', 
                   style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: isPresent ? Colors.white : AppColors.textSecondary)),
      ),
    );
  }

  Widget _buildAdvanceButton(BuildContext context, WidgetRef ref) {
    final amount = advance?.amount ?? 0.0;
    return InkWell(
      onTap: () => _showAdvancePicker(context, ref),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: amount > 0 ? AppColors.danger.withValues(alpha: 0.1) : AppColors.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(Icons.payments_rounded, size: 18, color: amount > 0 ? AppColors.danger : AppColors.textSecondary),
            if (amount > 0) Text(amount.toStringAsFixed(0), style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.danger)),
          ],
        ),
      ),
    );
  }

  void _showAdvancePicker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _AdvanceInputSheet(
        initialValue: advance?.amount ?? 0.0,
        onSubmitted: (val) {
          final adv = advance ?? Advance(workerId: worker.id, workshopId: workshopId, date: date, amount: val);
          final newAdvance = Advance(
            id: adv.id,
            workerId: worker.id,
            workshopId: workshopId,
            date: date,
            amount: val,
          );
          ref.read(advancesForDateProvider((workshopId: workshopId, date: date)).notifier).upsertAdvance(newAdvance);
        },
      ),
    );
  }
}

class _AdvanceInputSheet extends StatefulWidget {
  final double initialValue;
  final Function(double) onSubmitted;
  const _AdvanceInputSheet({required this.initialValue, required this.onSubmitted});

  @override
  State<_AdvanceInputSheet> createState() => _AdvanceInputSheetState();
}

class _AdvanceInputSheetState extends State<_AdvanceInputSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue > 0 ? widget.initialValue.toStringAsFixed(0) : '');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('تسجيل تسبيق مالي', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
          const SizedBox(height: 20),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                hintText: 'أدخل المبلغ بالدرهم',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                prefixIcon: const Icon(Icons.payments_rounded, color: AppColors.primaryIndigo),
              ),
            ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              widget.onSubmitted(double.tryParse(_controller.text) ?? 0);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryIndigo,
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text('تحديث المبلغ', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
