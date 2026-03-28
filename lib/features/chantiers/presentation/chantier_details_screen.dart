import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/chantiers/domain/chantier.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/workers/presentation/workers_screen.dart';

class ChantierDetailsScreen extends ConsumerStatefulWidget {
  final String workshopId;
  const ChantierDetailsScreen({super.key, required this.workshopId});

  @override
  ConsumerState<ChantierDetailsScreen> createState() => _ChantierDetailsScreenState();
}

class _ChantierDetailsScreenState extends ConsumerState<ChantierDetailsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  
  Color getStatusColor(WorkshopStatus status) {
    switch (status) {
      case WorkshopStatus.active: return AppColors.success;
      case WorkshopStatus.finished: return AppColors.textSecondary;
      case WorkshopStatus.paused: return AppColors.paused;
    }
  }

  String getStatusText(WorkshopStatus status) {
    switch (status) {
      case WorkshopStatus.active: return 'نشطة';
      case WorkshopStatus.finished: return 'منتهية';
      case WorkshopStatus.paused: return 'متوقفة';
    }
  }

  @override
  Widget build(BuildContext context) {
    final workshopsAsync = ref.watch(workshopsListProvider);
    final workshop = workshopsAsync.value?.firstWhere(
      (w) => w.id == widget.workshopId, 
      orElse: () => Workshop(title: 'جاري التحميل...')
    );

    if (workshop == null || workshop.id.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.accentAmber)));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          _buildSliverAppBar(workshop, innerBoxIsScrolled),
          _buildSliverTabBar(),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _OverviewTab(workshopId: widget.workshopId),
            _WorkersTab(workshopId: widget.workshopId),
            _FinanceTab(workshopId: widget.workshopId),
            _TasksTab(workshopId: widget.workshopId),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(Workshop workshop, bool innerBoxIsScrolled) {
    final statusColor = getStatusColor(workshop.status);
    return SliverAppBar(
      expandedHeight: 180,
      pinned: true,
      backgroundColor: AppColors.primaryIndigo,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.delete_outline_rounded, color: Colors.white),
          onPressed: () => _confirmDeleteWorkshop(context, ref, workshop),
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: true,
        title: innerBoxIsScrolled 
          ? Text(workshop.title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 16))
          : null,
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [const Color(0xFF1E1B7C), const Color(0xFF4F46E5).withValues(alpha: 0.9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                Text(
                  workshop.title,
                  style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 24),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    getStatusText(workshop.status),
                    style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSliverTabBar() {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _SliverAppBarDelegate(
        Container(
          color: AppColors.primaryIndigo,
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: AppColors.primaryIndigo,
              unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              labelStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 13),
              unselectedLabelStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w700, fontSize: 13),
              tabs: const [
                Tab(text: 'إحصائيات'),
                Tab(text: 'العمال'),
                Tab(text: 'المالية'),
                Tab(text: 'المهام'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteWorkshop(BuildContext context, WidgetRef ref, Workshop workshop) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('حذف الورشة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
        content: Text('هل أنت متأكد من حذف ورشة "${workshop.title}" نهائياً؟', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () async {
              await ref.read(workshopsListProvider.notifier).deleteWorkshop(workshop.id);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                Navigator.pop(context);
              }
            },
            child: Text('حذف نهائي', style: GoogleFonts.tajawal(color: AppColors.danger, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  _SliverAppBarDelegate(this.child);

  @override
  double get minExtent => 70;
  @override
  double get maxExtent => 70;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}

// ===== TABS IMPLEMENTATIONS =====

class _OverviewTab extends ConsumerWidget {
  final String workshopId;
  const _OverviewTab({required this.workshopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(workshopExpensesProvider(workshopId));
    final paymentsAsync = ref.watch(workshopPaymentsProvider(workshopId));
    final workersAsync = ref.watch(workshopWorkersProvider(workshopId));

    final totalExpenses = expensesAsync.value?.fold<double>(0, (s, e) => s + e.total) ?? 0;
    final totalIncome = paymentsAsync.value?.fold<double>(0, (s, p) => s + p.amountReceived) ?? 0;
    final balance = totalIncome - totalExpenses;
    final workerCount = workersAsync.value?.length ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildBalanceCard(balance),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _buildSummaryBox('المداخيل', totalIncome, Icons.trending_up, AppColors.success)),
              const SizedBox(width: 16),
              Expanded(child: _buildSummaryBox('المصاريف', totalExpenses, Icons.trending_down, AppColors.danger)),
            ],
          ),
          const SizedBox(height: 20),
          _buildDetailCard('إحصائيات سريعة', [
            _buildDetailRow('عدد العمال النشطين', '$workerCount عمال', Icons.people_rounded),
            _buildDetailRow('المواد والمستلزمات', '${totalExpenses.toStringAsFixed(0)} د.م', Icons.shopping_bag_rounded),
          ]),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(double balance) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        children: [
          Text('صافي أرباح الورشة', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text(
            '${balance.toStringAsFixed(0)} درهم',
            style: GoogleFonts.tajawal(fontSize: 32, fontWeight: FontWeight.w900, color: balance >= 0 ? AppColors.success : AppColors.danger),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryBox(String label, double value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 12),
          Text(label, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textSecondary)),
          Text('${value.toStringAsFixed(0)} د.م', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildDetailCard(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Text(label, style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
          const Spacer(),
          Text(value, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _WorkersTab extends ConsumerWidget {
  final String workshopId;
  const _WorkersTab({required this.workshopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workersAsync = ref.watch(workshopWorkersProvider(workshopId));
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: workersAsync.when(
        data: (workers) => workers.isEmpty
          ? _buildEmptyState('لا يوجد عمال مضافون')
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: workers.length,
              itemBuilder: (ctx, i) {
                final w = workers[i];
                return _buildWorkerTile(ctx, ref, w);
              },
            ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Text('Error: $e'),
      ),
      floatingActionButton: _buildAddFAB(() => _showAddWorkerOptions(context, ref, workshopId)),
    );
  }

  Widget _buildWorkerTile(BuildContext context, WidgetRef ref, Worker w) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primaryIndigo.withValues(alpha: 0.1),
            child: Text(w.name[0], style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: AppColors.primaryIndigo)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(w.name, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 16)),
                Text(w.rankLabel, style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.textSecondary, size: 20),
            onSelected: (val) {
              if (val == 'remove') _confirmRemoveWorker(context, ref, workshopId, w);
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'remove',
                child: Row(
                  children: [
                    const Icon(Icons.person_remove_rounded, color: AppColors.danger, size: 18),
                    const SizedBox(width: 8),
                    Text('إبعاد من الورشة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, color: AppColors.danger, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmRemoveWorker(BuildContext context, WidgetRef ref, String workshopId, Worker worker) {
     showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('إبعاد عامل', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
        content: Text('هل تريد إبعاد ${worker.name} من هذه الورشة؟', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () async {
              await ref.read(workersDaoProvider).removeWorkerFromWorkshop(worker.id, workshopId);
              ref.invalidate(workshopWorkersProvider(workshopId));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text('تأكيد الإبعاد', style: GoogleFonts.tajawal(color: AppColors.danger, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _showAddWorkerOptions(BuildContext context, WidgetRef ref, String workshopId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)), margin: const EdgeInsets.only(bottom: 24)),
            _OptionCard(
              title: 'عامل جديد',
              subtitle: 'تسجيل عامل جديد وضمه لهذه الورشة',
              icon: Icons.person_add_alt_1_rounded,
              color: AppColors.primaryIndigo,
              onTap: () {
                Navigator.pop(ctx);
                _showAddNewWorkerSheet(context, ref, workshopId);
              },
            ),
            const SizedBox(height: 12),
            _OptionCard(
              title: 'اختيار من الموجودين',
              subtitle: 'إضافة عمال مسجلين مسبقاً',
              icon: Icons.people_outline_rounded,
              color: AppColors.accentAmber,
              onTap: () {
                Navigator.pop(ctx);
                _showAssignExistingSheet(context, ref, workshopId);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showAddNewWorkerSheet(BuildContext context, WidgetRef ref, String workshopId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddWorkerSheet(
        onSuccess: (worker) async {
          await ref.read(workersDaoProvider).assignWorkerToWorkshop(worker.id, workshopId);
          ref.invalidate(workshopWorkersProvider(workshopId));
        },
      ),
    );
  }

  void _showAssignExistingSheet(BuildContext context, WidgetRef ref, String workshopId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AssignWorkerSheet(workshopId: workshopId),
    );
  }
}

class _FinanceTab extends ConsumerWidget {
  final String workshopId;
  const _FinanceTab({required this.workshopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(workshopExpensesProvider(workshopId));
    final paymentsAsync = ref.watch(workshopPaymentsProvider(workshopId));

    final expenses = expensesAsync.value ?? [];
    final payments = paymentsAsync.value ?? [];
    final items = [
      ...expenses.map((e) => _FinanceItem(title: e.itemName, amount: e.total, date: e.date, isExpense: true, id: e.id)),
      ...payments.map((p) => _FinanceItem(title: 'دفعة مستلمة', amount: p.amountReceived, date: p.date, isExpense: false, id: p.id)),
    ];
    items.sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(child: _buildActionBtn('مصروف', Icons.remove_circle_outline_rounded, AppColors.danger, () => _showAddExpenseSheet(context, ref))),
                const SizedBox(width: 12),
                Expanded(child: _buildActionBtn('دفعة', Icons.add_circle_outline_rounded, AppColors.success, () => _showAddPaymentSheet(context, ref))),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
              ? _buildEmptyState('لا توجد سجلات مالية')
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: items.length,
                  itemBuilder: (ctx, i) => _buildFinanceTile(context, ref, items[i]),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(String label, IconData icon, Color color, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
        side: BorderSide(color: color.withValues(alpha: 0.1)),
      ),
    );
  }

  Widget _buildFinanceTile(BuildContext context, WidgetRef ref, _FinanceItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: (item.isExpense ? AppColors.danger : AppColors.success).withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(item.isExpense ? Icons.inventory_2_rounded : Icons.account_balance_wallet_rounded, color: item.isExpense ? AppColors.danger : AppColors.success, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 14)),
                Text(DateFormat('dd/MM/yyyy').format(item.date), style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          Text(
            '${item.isExpense ? "-" : "+"}${item.amount.toStringAsFixed(0)} د.م',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: item.isExpense ? AppColors.danger : AppColors.success, fontSize: 16),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.textSecondary),
            onPressed: () => _confirmDeleteFinance(context, ref, item),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteFinance(BuildContext context, WidgetRef ref, _FinanceItem item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('حذف سجل مالي', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
        content: Text('هل تريد حذف هذا السجل بقيمة ${item.amount} د.م؟', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () async {
              if (item.isExpense) {
                await ref.read(workshopsDaoProvider).deleteExpense(item.id);
                ref.invalidate(workshopExpensesProvider(workshopId));
              } else {
                await ref.read(workshopsDaoProvider).deletePayment(item.id);
                ref.invalidate(workshopPaymentsProvider(workshopId));
              }
              ref.invalidate(financialSummaryProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text('حذف', style: GoogleFonts.tajawal(color: AppColors.danger, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _showAddExpenseSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => _AddExpenseSheet(workshopId: workshopId));
  }

  void _showAddPaymentSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => _AddPaymentSheet(workshopId: workshopId));
  }
}

class _TasksTab extends ConsumerWidget {
  final String workshopId;
  const _TasksTab({required this.workshopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(workshopTasksProvider(workshopId));
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: tasksAsync.when(
        data: (tasks) => tasks.isEmpty
          ? _buildEmptyState('لا توجد مهام مضافة')
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: tasks.length,
              itemBuilder: (ctx, i) => _buildTaskTile(context, ref, tasks[i]),
            ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Text('Error: $e'),
      ),
      floatingActionButton: _buildAddFAB(() => _showAddTaskSheet(context, ref)),
    );
  }

  Widget _buildTaskTile(BuildContext context, WidgetRef ref, WorkshopTask t) {
    final overdue = t.isOverdue && !t.isCompleted;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.isCompleted ? Colors.white.withValues(alpha: 0.6) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: overdue ? AppColors.danger.withValues(alpha: 0.2) : Colors.transparent),
      ),
      child: Row(
        children: [
          Checkbox(
            value: t.isCompleted,
            activeColor: AppColors.success,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            onChanged: (v) async {
              await ref.read(workshopsDaoProvider).toggleTaskComplete(t.id, v ?? false);
              ref.invalidate(workshopTasksProvider(workshopId));
              ref.invalidate(overdueTasksProvider);
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.description,
                  style: GoogleFonts.tajawal(
                    fontWeight: FontWeight.w900, 
                    fontSize: 14,
                    decoration: t.isCompleted ? TextDecoration.lineThrough : null,
                    color: t.isCompleted ? AppColors.textSecondary : AppColors.textPrimary,
                  ),
                ),
                Text('الموعد: ${DateFormat('dd/MM').format(t.dueDate)}', style: GoogleFonts.tajawal(fontSize: 10, color: overdue ? AppColors.danger : AppColors.textSecondary, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.textSecondary),
            onPressed: () => _confirmDeleteTask(context, ref, t),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteTask(BuildContext context, WidgetRef ref, WorkshopTask t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('حذف مهمة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
        content: const Text('هل أنت متأكد من حذف هذه المهمة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () async {
              await ref.read(workshopsDaoProvider).deleteTask(t.id);
              ref.invalidate(workshopTasksProvider(workshopId));
              ref.invalidate(overdueTasksProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text('حذف', style: GoogleFonts.tajawal(color: AppColors.danger, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _showAddTaskSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => _AddTaskSheet(workshopId: workshopId));
  }
}

// ===== COMMON WIDGETS =====

Widget _buildEmptyState(String msg) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.hourglass_empty_rounded, color: AppColors.textSecondary.withValues(alpha: 0.2), size: 64),
        const SizedBox(height: 16),
        Text(msg, style: GoogleFonts.tajawal(color: AppColors.textSecondary, fontWeight: FontWeight.w800)),
      ],
    ),
  );
}

Widget _buildAddFAB(VoidCallback onPressed) {
  return FloatingActionButton(
    onPressed: onPressed,
    backgroundColor: AppColors.accentAmber,
    foregroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: const Icon(Icons.add_rounded, size: 32),
  );
}

class _FinanceItem {
  final String title;
  final double amount;
  final DateTime date;
  final bool isExpense;
  final String id;
  _FinanceItem({required this.title, required this.amount, required this.date, required this.isExpense, required this.id});
}

class _OptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _OptionCard({required this.title, required this.subtitle, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 16)),
                  Text(subtitle, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignWorkerSheet extends ConsumerStatefulWidget {
  final String workshopId;
  const _AssignWorkerSheet({required this.workshopId});

  @override
  ConsumerState<_AssignWorkerSheet> createState() => _AssignWorkerSheetState();
}

class _AssignWorkerSheetState extends ConsumerState<_AssignWorkerSheet> {
  final Set<String> _selectedIds = {};

  @override
  Widget build(BuildContext context) {
    final availableAsync = ref.watch(availableWorkersProvider(widget.workshopId));
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)), margin: const EdgeInsets.only(bottom: 24)),
          Text('إضافة عمال للورشة', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 20),
          availableAsync.when(
            data: (workers) => workers.isEmpty
              ? Padding(padding: const EdgeInsets.all(32), child: Text('لا يوجد عمال متاحون', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700)))
              : Column(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: workers.length,
                        itemBuilder: (context, index) {
                          final w = workers[index];
                          final isSelected = _selectedIds.contains(w.id);
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isSelected ? AppColors.primaryIndigo : AppColors.background,
                              child: isSelected ? const Icon(Icons.check_rounded, color: Colors.white) : Text(w.name[0]),
                            ),
                            title: Text(w.name, style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)),
                            trailing: Checkbox(
                              value: isSelected,
                              activeColor: AppColors.primaryIndigo,
                              onChanged: (v) => setState(() => v! ? _selectedIds.add(w.id) : _selectedIds.remove(w.id)),
                            ),
                            onTap: () => setState(() => isSelected ? _selectedIds.remove(w.id) : _selectedIds.add(w.id)),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _selectedIds.isEmpty ? null : () async {
                          for (final id in _selectedIds) {
                            await ref.read(workersDaoProvider).assignWorkerToWorkshop(id, widget.workshopId);
                          }
                          ref.invalidate(workshopWorkersProvider(widget.workshopId));
                          ref.invalidate(availableWorkersProvider(widget.workshopId));
                          if (context.mounted) Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, padding: const EdgeInsets.symmetric(vertical: 16)),
                        child: Text('إضافة ${_selectedIds.length} عمال', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => Text('Error: $e'),
          ),
        ],
      ),
    );
  }
}

class _AddExpenseSheet extends ConsumerStatefulWidget {
  final String workshopId;
  const _AddExpenseSheet({required this.workshopId});
  @override
  ConsumerState<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends ConsumerState<_AddExpenseSheet> {
  final nameC = TextEditingController();
  final qtyC = TextEditingController(text: '1');
  final priceC = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)), margin: const EdgeInsets.only(bottom: 24), alignment: Alignment.center),
          Text('إضافة مصروف', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          _buildField(nameC, 'اسم المادة', Icons.category_rounded),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildField(qtyC, 'الكمية', Icons.numbers_rounded, keyboardType: TextInputType.number)),
              const SizedBox(width: 16),
              Expanded(child: _buildField(priceC, 'الثمن', Icons.payments_rounded, keyboardType: TextInputType.number)),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () async {
              if (nameC.text.isEmpty || priceC.text.isEmpty) return;
              final ex = Expense(workshopId: widget.workshopId, itemName: nameC.text, quantity: double.tryParse(qtyC.text) ?? 1, price: double.tryParse(priceC.text) ?? 0);
              await ref.read(workshopsDaoProvider).insertExpense(ex);
              ref.invalidate(workshopExpensesProvider(widget.workshopId));
              ref.invalidate(financialSummaryProvider);
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, padding: const EdgeInsets.symmetric(vertical: 18)),
            child: Text('حفظ المصروف', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, {TextInputType? keyboardType}) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.danger, size: 20),
        filled: true, fillColor: AppColors.background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }
}

class _AddPaymentSheet extends ConsumerStatefulWidget {
  final String workshopId;
  const _AddPaymentSheet({required this.workshopId});
  @override
  ConsumerState<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}

class _AddPaymentSheetState extends ConsumerState<_AddPaymentSheet> {
  final amountC = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)), margin: const EdgeInsets.only(bottom: 24), alignment: Alignment.center),
          Text('دفعة من العميل', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          TextField(
            controller: amountC,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'المبلغ (درهم)',
              prefixIcon: const Icon(Icons.savings_rounded, color: AppColors.success),
              filled: true, fillColor: AppColors.background,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () async {
              if (amountC.text.isEmpty) return;
              final p = ClientPayment(workshopId: widget.workshopId, amountReceived: double.tryParse(amountC.text) ?? 0);
              await ref.read(workshopsDaoProvider).insertPayment(p);
              ref.invalidate(workshopPaymentsProvider(widget.workshopId));
              ref.invalidate(financialSummaryProvider);
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, padding: const EdgeInsets.symmetric(vertical: 18)),
            child: Text('تأكيد الاستلام', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

class _AddTaskSheet extends ConsumerStatefulWidget {
  final String workshopId;
  const _AddTaskSheet({required this.workshopId});
  @override
  ConsumerState<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends ConsumerState<_AddTaskSheet> {
  final descC = TextEditingController();
  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)), margin: const EdgeInsets.only(bottom: 24), alignment: Alignment.center),
          Text('مهمة جديدة', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          TextField(
            controller: descC,
            decoration: InputDecoration(
              labelText: 'وصف المهمة',
              prefixIcon: const Icon(Icons.assignment_rounded, color: AppColors.primaryIndigo),
              filled: true, fillColor: AppColors.background,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: () async {
              final p = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
              if (p != null) setState(() => selectedDate = p);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_rounded, size: 20, color: AppColors.primaryIndigo),
                  const SizedBox(width: 12),
                  Text('الموعد: ${DateFormat('dd/MM/yyyy').format(selectedDate)}', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () async {
              if (descC.text.isEmpty) return;
              final task = WorkshopTask(workshopId: widget.workshopId, description: descC.text, dueDate: selectedDate);
              await ref.read(workshopsDaoProvider).insertTask(task);
              ref.invalidate(workshopTasksProvider(widget.workshopId));
              ref.invalidate(overdueTasksProvider);
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryIndigo, padding: const EdgeInsets.symmetric(vertical: 18)),
            child: Text('حفظ المهمة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
