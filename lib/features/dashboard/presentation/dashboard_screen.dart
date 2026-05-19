import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/chantiers/presentation/chantiers_screen.dart';
import 'package:maalem/core/widgets/main_scaffold.dart';
import 'package:maalem/features/workers/presentation/workers_screen.dart';
import 'package:maalem/features/tracking/presentation/widgets/weekly_attendance_modal.dart';
import 'package:maalem/features/tracking/presentation/widgets/weekly_settlement_modal.dart';
import 'package:maalem/features/recent_activity/presentation/recent_activity_widget.dart';
import 'package:intl/intl.dart';
import 'package:maalem/features/chantiers/domain/chantier.dart';
import 'package:maalem/features/recent_activity/data/recent_activity_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  static const _bg = Color(0xFFF6F7FB);
  static const _ink = Color(0xFF14142B);
  static const _sub = Color(0xFF6E7191);
  static const _line = Color(0xFFEFF0F6);

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
  }

  void _showPayrollReport() {
    final workers = ref.read(workersListProvider).value ?? [];
    final dateStr = DateTime.now().toIso8601String().split('T')[0];
    
    ref.read(bottomNavVisibleProvider.notifier).state = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => WeeklySettlementModal(
        workshopId: 'none',
        date: dateStr,
        workers: workers,
      ),
    ).then((_) {
      ref.read(bottomNavVisibleProvider.notifier).state = true;
    });
  }


  @override
  Widget build(BuildContext context) {
    final countdown = ref.watch(countdownToPaydayProvider);
    final activeWorkshopsCount = ref.watch(activeWorkshopCountProvider);
    final totalWorkersCount = ref.watch(totalWorkersCountProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: DashboardScreen._bg,
        body: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 120),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _Header(),
                      const SizedBox(height: 32),
                      _PaydayBanner(
                        daysLeft: countdown, 
                        onTap: _showPayrollReport,
                      ),
                      const SizedBox(height: 32),
                      Text('النشاط الحالي', style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w900, color: DashboardScreen._ink)),
                      const SizedBox(height: 14),
                      _KPIRow(activeCount: activeWorkshopsCount, workersCount: totalWorkersCount),
                      const SizedBox(height: 32),
                      Text('وصول سريع', style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w900, color: DashboardScreen._ink)),
                      const SizedBox(height: 14),
                      Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _ShortcutTile(
                                  icon: Icons.person_add_alt_1_rounded, label: 'إضافة عامل', color: const Color(0xFF4361EE),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, useRootNavigator: true, builder: (_) => const AddWorkerSheet());
                                  },
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _ShortcutTile(
                                  icon: Icons.domain_add_rounded, label: 'إضافة ورشة', color: const Color(0xFF7C3AED),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, useRootNavigator: true, builder: (_) => const AddWorkshopSheet());
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _ShortcutTile(
                                  icon: Icons.table_chart_rounded, 
                                  label: 'الجدول الأسبوعي', 
                                  color: const Color(0xFF10B981), 
                                  onTap: () { 
                                    HapticFeedback.selectionClick(); 
                                    final workers = ref.read(workersListProvider).value ?? [];
                                    final dateStr = DateTime.now().toIso8601String().split('T')[0];
                                    showModalBottomSheet(
                                      context: context, 
                                      isScrollControlled: true, 
                                      backgroundColor: Colors.transparent, 
                                      useRootNavigator: true, 
                                      builder: (_) => WeeklyAttendanceModal(
                                        workshopId: 'none', 
                                        date: dateStr, 
                                        workers: workers,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _ShortcutTile(
                                  icon: Icons.calendar_month_rounded, 
                                  label: 'تسجيل الحضور', 
                                  color: const Color(0xFFF59E0B), 
                                  onTap: () { 
                                    HapticFeedback.selectionClick(); 
                                    context.go('/tracking'); 
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      const RecentActivityWidget(),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        InkWell(
          onTap: () => mainScaffoldKey.currentState?.openDrawer(),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 48, height: 48, 
            decoration: BoxDecoration(color: AppColors.primaryIndigo, borderRadius: BorderRadius.circular(16)),
            child: const Center(child: Icon(Icons.menu_rounded, color: Colors.white, size: 26)),
          ),
        ),
        // Logo or title could go here if needed in the future
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEFF0F6)),
          ),
          child: Text(
            'مُعلّم', 
            style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.primaryIndigo),
          ),
        ),
      ],
    );
  }
}

class _PaydayBanner extends ConsumerWidget {
  final int daysLeft;
  final VoidCallback onTap;
  const _PaydayBanner({required this.daysLeft, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final financesAsync = ref.watch(dashboardWeeklyFinancesProvider);
    final isPayday = daysLeft == 0;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPayday 
            ? [const Color(0xFF00B4D8), const Color(0xFF0077B6)] 
            : [AppColors.primaryIndigo, const Color(0xFF1E1B4B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: (isPayday ? const Color(0xFF0077B6) : AppColors.primaryIndigo).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildProgressRing(daysLeft, isPayday),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPayday ? 'جاء يوم السداد! 🎉' : 'موعد صرف الأجور',
                      style: GoogleFonts.tajawal(
                        fontSize: isPayday ? 20 : 14, 
                        fontWeight: FontWeight.w900, 
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isPayday 
                        ? 'كل شيء جاهز، اضغط للمعاينة' 
                        : 'باقي $daysLeft أيام على تصفية الحسابات',
                      style: GoogleFonts.tajawal(
                        fontSize: 12, 
                        fontWeight: FontWeight.w500, 
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              if (isPayday)
                const Icon(Icons.arrow_circle_left_rounded, color: Colors.white, size: 28),
            ],
          ),
          const SizedBox(height: 16),
          financesAsync.when(
            data: (finances) => isPayday 
              ? _buildPaydaySummary(context, finances)
              : _buildFinancialGrid(finances),
            loading: () => const Center(child: CircularProgressIndicator(color: Colors.white24)),
            error: (e, s) => Text('خطأ في البيانات', style: TextStyle(color: Colors.white.withValues(alpha: 0.5))),
          ),
        ],
      ),
    ),
   );
  }

  Widget _buildProgressRing(int days, bool isPayday) {
    // 7 days = 1.0, 0 days = 0.0 (or full for payday?)
    // User wants the ring to decrease.
    final progress = isPayday ? 1.0 : (days / 7.0);
    
    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: 1.0,
            strokeWidth: 3.5,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white.withValues(alpha: 0.1)),
          ),
          CircularProgressIndicator(
            value: progress,
            strokeWidth: 3.5,
            strokeCap: StrokeCap.round,
            valueColor: AlwaysStoppedAnimation<Color>(isPayday ? const Color(0xFF00F5D4) : Colors.white),
          ),
          Text(
            isPayday ? 'OK' : '$days',
            style: GoogleFonts.tajawal(
              fontSize: 16, 
              fontWeight: FontWeight.w900, 
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialGrid(dynamic finances) {
    return Row(
      children: [
        Expanded(
          child: _FinancialBox(
            label: 'أجور مستحقة',
            value: '${finances.wages.toStringAsFixed(0)}',
            color: const Color(0xFF00F5D4),
            icon: Icons.account_balance_wallet_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _FinancialBox(
            label: 'تسبيقات مسبقة',
            value: '${finances.advances.toStringAsFixed(0)}',
            color: const Color(0xFFFF007F),
            icon: Icons.remove_circle_outline_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildPaydaySummary(BuildContext context, dynamic finances) {
    final net = finances.wages - finances.advances;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'صافي المستحقات الحالية:',
                style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.9)),
              ),
              const SizedBox(height: 4),
              Text(
                '${net.toStringAsFixed(0)} درهم',
                style: GoogleFonts.tajawal(fontSize: 28, fontWeight: FontWeight.w900, color: const Color(0xFF00F5D4)),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'كشف الأجور',
              style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _FinancialBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _FinancialBox({required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color.withValues(alpha: 0.7)),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.5)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: color),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'د.م',
                  style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w800, color: color.withValues(alpha: 0.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KPIRow extends ConsumerWidget {
  final int activeCount;
  final int workersCount;
  const _KPIRow({required this.activeCount, required this.workersCount});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(pendingTasksProvider);
    final tasks = tasksAsync.value ?? [];
    final hasOverdue = tasks.any((t) => t.isOverdue);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: DashboardScreen._line)),
      child: IntrinsicHeight(child: Row(children: [
        _KPIItem(value: '$activeCount', label: 'ورشات نشطة', icon: Icons.handyman_rounded, color: const Color(0xFF4361EE)),
         VerticalDivider(color: DashboardScreen._line, width: 1, thickness: 1, indent: 4, endIndent: 4),
        _KPIItem(value: '$workersCount', label: 'عمال مسجلون', icon: Icons.groups_rounded, color: const Color(0xFF10B981)),
         VerticalDivider(color: DashboardScreen._line, width: 1, thickness: 1, indent: 4, endIndent: 4),
        _KPIItem(
          value: '${tasks.length}', 
          label: 'مهام معلقة', 
          icon: Icons.checklist_rounded, 
          color: const Color(0xFFEF4444),
          isPulsing: hasOverdue,
          onTap: () => _showTaskOptions(context, ref),
        ),
      ])),
    );
  }

  void _showTaskOptions(BuildContext context, WidgetRef ref) {
    ref.read(bottomNavVisibleProvider.notifier).state = false;
    showModalBottomSheet(
      context: context, 
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24), 
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2)), margin: const EdgeInsets.only(bottom: 24)),
            _TaskOptionTile(title: 'معلومات المهام', subtitle: 'عرض وتسيير كاع المهام المعلقة', icon: Icons.list_alt_rounded, color: const Color(0xFF4361EE), onTap: () { Navigator.pop(ctx); _showGlobalTasksList(context, ref); }),
            const SizedBox(height: 12),
            _TaskOptionTile(title: 'إضافة مهمة', subtitle: 'تسجيل مهمة جديدة بسرعة', icon: Icons.add_task_rounded, color: const Color(0xFFEF4444), onTap: () { Navigator.pop(ctx); _showQuickAddTask(context, ref); }),
            const SizedBox(height: 20),
          ],
        ),
      ),
    ).then((_) {
      ref.read(bottomNavVisibleProvider.notifier).state = true;
    });
  }

  void _showGlobalTasksList(BuildContext context, WidgetRef ref) {
    ref.read(bottomNavVisibleProvider.notifier).state = false;
    showModalBottomSheet(
      context: context, 
      isScrollControlled: true, 
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => _GlobalTasksListSheet(),
    ).then((_) {
      ref.read(bottomNavVisibleProvider.notifier).state = true;
    });
  }

  void _showQuickAddTask(BuildContext context, WidgetRef ref) {
    ref.read(bottomNavVisibleProvider.notifier).state = false;
    showModalBottomSheet(
      context: context, 
      isScrollControlled: true, 
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) => _QuickAddTaskSheet(),
    ).then((_) {
      ref.read(bottomNavVisibleProvider.notifier).state = true;
    });
  }
}

class _TaskOptionTile extends StatelessWidget {
  final String title; final String subtitle; final IconData icon; final Color color; final VoidCallback onTap;
  const _TaskOptionTile({required this.title, required this.subtitle, required this.icon, required this.color, required this.onTap});
  @override Widget build(BuildContext context) { return InkWell( onTap: onTap, borderRadius: BorderRadius.circular(20), child: Container( padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: 0.1))), child: Row( children: [ Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: color, size: 28)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 16)), Text(subtitle, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF64748B)))])) ] ) ) ); }
}

class _KPIItem extends StatefulWidget {
  final String value; final String label; final IconData icon; final Color color; final bool isPulsing; final VoidCallback? onTap;
  const _KPIItem({required this.value, required this.label, required this.icon, required this.color, this.isPulsing = false, this.onTap});

  @override
  State<_KPIItem> createState() => _KPIItemState();
}

class _KPIItemState extends State<_KPIItem> with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.isPulsing) {
      _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_KPIItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPulsing && _controller == null) {
      _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    } else if (!widget.isPulsing && _controller != null) {
      _controller!.dispose();
      _controller = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: widget.color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)), child: Icon(widget.icon, color: widget.color, size: 18)),
        const SizedBox(height: 10),
        Text(widget.value, style: GoogleFonts.tajawal(fontSize: 24, fontWeight: FontWeight.w900, color: DashboardScreen._ink, height: 1)),
        const SizedBox(height: 2),
        Text(widget.label, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: DashboardScreen._sub)),
      ]),
    );

    if (_controller != null) {
      return Expanded(
        child: AnimatedBuilder(
          animation: _controller!,
          builder: (context, child) {
            return Transform.scale(
              scale: 1.0 + (_controller!.value * 0.05),
              child: Opacity(
                opacity: 0.8 + (_controller!.value * 0.2),
                child: child,
              ),
            );
          },
          child: content,
        ),
      );
    }

    return Expanded(child: content);
  }
}

class _GlobalTasksListSheet extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(pendingTasksProvider);
    final workshopsAsync = ref.watch(workshopsListProvider);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(color: Color(0xFFF6F7FB), borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('كافة المهام المعلقة', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: tasksAsync.when(
              data: (tasks) {
                if (tasks.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.assignment_turned_in_rounded, size: 64, color: Color(0xFFCBD5E1)),
                        const SizedBox(height: 16),
                        Text('لا توجد مهام حالياً، تبارك الله!', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, color: const Color(0xFF64748B))),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: tasks.length,
                  itemBuilder: (ctx, i) {
                    final t = tasks[i];
                    final ws = workshopsAsync.value?.firstWhere((w) => w.id == t.workshopId, orElse: () => Workshop(title: 'بدون ورشة'));
                    final overdue = t.isOverdue;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: overdue ? const Color(0xFFEF4444).withValues(alpha: 0.1) : Colors.transparent)),
                      child: Row(
                        children: [
                          Checkbox(
                            value: t.isCompleted, 
                            activeColor: const Color(0xFF10B981),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            onChanged: (v) async {
                              await ref.read(workshopsDaoProvider).toggleTaskComplete(t.id, v ?? false);
                              ref.read(dataRevisionProvider.notifier).state++;
                            },
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.description, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 15, color: const Color(0xFF1E293B))),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(ws?.title ?? '', style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFF4361EE))),
                                    const SizedBox(width: 8),
                                    Text('•', style: TextStyle(color: Colors.grey.shade400)),
                                    const SizedBox(width: 8),
                                    Text(DateFormat('dd/MM HH:mm').format(t.dueDate), style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: overdue ? const Color(0xFFEF4444) : const Color(0xFF64748B))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFF94A3B8), size: 20),
                            onPressed: () async {
                              await ref.read(workshopsDaoProvider).deleteTask(t.id);
                              ref.read(dataRevisionProvider.notifier).state++;
                            },
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAddTaskSheet extends ConsumerStatefulWidget {
  @override
  ConsumerState<_QuickAddTaskSheet> createState() => _QuickAddTaskSheetState();
}

class _QuickAddTaskSheetState extends ConsumerState<_QuickAddTaskSheet> {
  final descC = TextEditingController();
  String? selectedWorkshopId;
  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay selectedTime = const TimeOfDay(hour: 08, minute: 00);

  @override
  Widget build(BuildContext context) {
    final workshopsAsync = ref.watch(workshopsListProvider);
    final workshops = workshopsAsync.value ?? [];

    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 24),
          Text('مهمة سريعة جديدة', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          // Workshop Selector
          DropdownButtonFormField<String>(
            initialValue: selectedWorkshopId,
            hint: Text('اختر الورشة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700)),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.handyman_rounded, color: Color(0xFF4361EE)),
              filled: true, fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
            items: workshops.map((w) => DropdownMenuItem(value: w.id, child: Text(w.title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)))).toList(),
            onChanged: (v) => setState(() => selectedWorkshopId = v),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: descC,
            decoration: InputDecoration(
              labelText: 'وصف المهمة',
              prefixIcon: const Icon(Icons.assignment_rounded, color: Color(0xFF4361EE)),
              filled: true, fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final p = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
                    if (p != null) setState(() => selectedDate = p);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFF4361EE)), const SizedBox(width: 8), Text(DateFormat('dd/MM').format(selectedDate), style: GoogleFonts.tajawal(fontWeight: FontWeight.w800))]),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final t = await showTimePicker(context: context, initialTime: selectedTime);
                    if (t != null) setState(() => selectedTime = t);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [const Icon(Icons.access_time_rounded, size: 18, color: Color(0xFF4361EE)), const SizedBox(width: 8), Text(selectedTime.format(context), style: GoogleFonts.tajawal(fontWeight: FontWeight.w800))]),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () async {
              if (descC.text.isEmpty || selectedWorkshopId == null) return;
              final fullDate = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, selectedTime.hour, selectedTime.minute);
              final task = WorkshopTask(workshopId: selectedWorkshopId!, description: descC.text, dueDate: fullDate);
              await ref.read(workshopsDaoProvider).insertTask(task);
              ref.read(dataRevisionProvider.notifier).state++;
              
              ref.read(recentActivityProvider.notifier).addLog(
                message: 'تمت إضافة مهمة جديدة: ${task.description}',
                icon: Icons.task_alt_rounded,
                color: const Color(0xFF8B5CF6),
              );

              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4361EE), padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            child: Text('حفظ المهمة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final IconData icon; final String label; final Color color; final VoidCallback onTap;
  const _ShortcutTile({required this.icon, required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(color: Colors.white, borderRadius: BorderRadius.circular(18),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(18), splashColor: color.withValues(alpha: 0.08),
        child: Container(padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: DashboardScreen._line)),
          child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 20)),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800, color: DashboardScreen._ink))),
            Icon(Icons.chevron_left_rounded, color: DashboardScreen._sub.withValues(alpha: 0.4), size: 20),
          ]),
        ),
      ),
    );
  }
}
