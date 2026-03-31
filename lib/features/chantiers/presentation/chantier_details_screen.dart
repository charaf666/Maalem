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
  void initState() { super.initState(); _tabController = TabController(length: 4, vsync: this); }
  @override
  void dispose() { _tabController.dispose(); super.dispose(); }
  Color getStatusColor(WorkshopStatus status) { switch (status) { case WorkshopStatus.active: return AppColors.success; case WorkshopStatus.finished: return AppColors.textSecondary; case WorkshopStatus.paused: return AppColors.paused; } }
  String getStatusText(WorkshopStatus status) { switch (status) { case WorkshopStatus.active: return 'نشطة'; case WorkshopStatus.finished: return 'منتهية'; case WorkshopStatus.paused: return 'متوقفة'; } }

  @override
  Widget build(BuildContext context) {
    final workshopsAsync = ref.watch(workshopsListProvider);
    final workshop = workshopsAsync.value?.firstWhere( (w) => w.id == widget.workshopId, orElse: () => Workshop(title: 'جاري التحميل...') );
    if (workshop == null || workshop.id.isEmpty) return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.accentAmber)));

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [ _buildSliverAppBar(workshop, innerBoxIsScrolled), _buildSliverTabBar() ],
        body: TabBarView(
          controller: _tabController,
          children: [ _FinanceTab(workshopId: widget.workshopId), _TasksTab(workshopId: widget.workshopId), _WorkersTab(workshopId: widget.workshopId), _OverviewTab(workshopId: widget.workshopId) ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(Workshop workshop, bool innerBoxIsScrolled) {
    final statusColor = getStatusColor(workshop.status);
    return SliverAppBar(
      expandedHeight: 180, pinned: true, backgroundColor: const Color(0xFF1E1B4B), elevation: 0,
      leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20), onPressed: () => Navigator.pop(context)),
      centerTitle: true,
      actions: const [SizedBox(width: 48)],
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: true, title: innerBoxIsScrolled ? Text(workshop.title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 16)) : null,
        background: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1E1B4B), Color(0xFF312E81)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                Text(workshop.title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 24)),
                const SizedBox(height: 8),
                Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10), border: Border.all(color: statusColor.withValues(alpha: 0.4))), child: Text(getStatusText(workshop.status), style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white))),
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
          color: const Color(0xFF1E1B4B),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 12), padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
            child: TabBar(
              controller: _tabController, labelColor: const Color(0xFF1E1B4B), unselectedLabelColor: Colors.white.withValues(alpha: 0.7), indicatorSize: TabBarIndicatorSize.tab, dividerColor: Colors.transparent,
              indicator: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              labelStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 13), unselectedLabelStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w700, fontSize: 13),
              tabs: const [ Tab(text: 'المالية'), Tab(text: 'المهام'), Tab(text: 'العمال'), Tab(text: 'إحصائيات') ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._container);
  final Widget _container;
  @override double get minExtent => 64; @override double get maxExtent => 64;
  @override Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => _container;
  @override bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}

// ──────────────────────────── FINANCIAL TAB (PERFECT ALIGNMENT) ────────────────────────────

class _FinanceTab extends ConsumerWidget {
  final String workshopId;
  const _FinanceTab({required this.workshopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(workshopExpensesProvider(workshopId));
    final paymentsAsync = ref.watch(workshopPaymentsProvider(workshopId));
    final expenses = expensesAsync.value ?? [];
    final payments = paymentsAsync.value ?? [];

    const double pagePadding = 16.0;
    const double betweenGap = 16.0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          // ── Action Buttons Row ──
          Padding(
            padding: const EdgeInsets.fromLTRB(pagePadding, 20, pagePadding, 12),
            child: Row(
              children: [
                // Expenses Button (LEFT)
                Expanded(child: _buildActionBtn('تسجيل مصروف', Icons.remove_circle_outline_rounded, AppColors.danger, () => _showAddExpenseSheet(context, ref))),
                const SizedBox(width: betweenGap),
                // Payments Button (RIGHT)
                Expanded(child: _buildActionBtn('تسجيل دفعة', Icons.add_circle_outline_rounded, AppColors.success, () => _showAddPaymentSheet(context, ref))),
              ],
            ),
          ),
          
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: pagePadding),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Left Column: EXPENSES (Red) ──
                  Expanded(
                    child: _buildFinanceColumn(
                      context, ref, 'المصاريف', Icons.inventory_2_rounded, AppColors.danger,
                      expenses.map((e) => _FinanceItem(title: e.itemName, amount: e.price, date: e.date, isExpense: true, id: e.id)).toList(),
                      padding: const EdgeInsets.only(top: 8, bottom: 80),
                    ),
                  ),
                  
                  const SizedBox(width: betweenGap), // Exact same gap as buttons

                  // ── Right Column: PAYMENTS (Green) ──
                  Expanded(
                    child: _buildFinanceColumn(
                      context, ref, 'الدفعات المستلمة', Icons.account_balance_wallet_rounded, AppColors.success,
                      payments.map((p) => _FinanceItem(title: 'دفعة مستلمة', amount: p.amountReceived, date: p.date, isExpense: false, id: p.id)).toList(),
                      padding: const EdgeInsets.only(top: 8, bottom: 80),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinanceColumn(BuildContext context, WidgetRef ref, String title, IconData icon, Color color, List<_FinanceItem> items, {required EdgeInsets padding}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 13, color: const Color(0xFF1E1B4B))),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: padding,
            itemCount: items.isEmpty ? 1 : items.length,
            itemBuilder: (ctx, i) {
              if (items.isEmpty) return _buildEmptyColumn();
              return _buildNarrowFinanceTile(context, ref, items[i]);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNarrowFinanceTile(BuildContext context, WidgetRef ref, _FinanceItem item) {
    final color = item.isExpense ? AppColors.danger : AppColors.success;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.05)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          // Top row: Amount + Delete
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${item.isExpense ? "-" : "+"}${item.amount.toStringAsFixed(0)}',
                style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: color, fontSize: 13),
              ),
              InkWell(
                onTap: () => _confirmDeleteFinance(context, ref, item),
                child: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFF6E7191)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Center: Title
          Text(item.title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 12, color: const Color(0xFF14142B)), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          // Bottom: Date
          Text(DateFormat('dd/MM/yy').format(item.date), style: GoogleFonts.tajawal(fontSize: 9, color: const Color(0xFF6E7191), fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildActionBtn(String label, IconData icon, Color color, VoidCallback onTap) {
    return Container(
      height: 56,
      child: ElevatedButton.icon(
        onPressed: onTap, icon: Icon(icon, size: 18), label: Text(label, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 13)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white, foregroundColor: color, 
          padding: EdgeInsets.zero, 
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), 
          elevation: 0, shadowColor: Colors.transparent,
          side: BorderSide(color: color.withValues(alpha: 0.1)),
        ),
      ),
    );
  }

  Widget _buildEmptyColumn() {
    return const Center(child: Padding(
      padding: EdgeInsets.only(top: 40),
      child: Icon(Icons.history_rounded, color: Colors.black12, size: 32),
    ));
  }

  void _confirmDeleteFinance(BuildContext context, WidgetRef ref, _FinanceItem item) {
    showDialog( context: context, builder: (ctx) => AlertDialog( shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: Text('حذف سجل مالي', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)), content: Text('هل تريد حذف هذا السجل بقيمة ${item.amount} د.م؟', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700)), actions: [ TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), TextButton(onPressed: () async { if (item.isExpense) { await ref.read(workshopsDaoProvider).deleteExpense(item.id); ref.invalidate(workshopExpensesProvider(workshopId)); } else { await ref.read(workshopsDaoProvider).deletePayment(item.id); ref.invalidate(workshopPaymentsProvider(workshopId)); } if (ctx.mounted) Navigator.pop(ctx); }, child: Text('حذف', style: GoogleFonts.tajawal(color: AppColors.danger, fontWeight: FontWeight.w900))) ] ) );
  }

  void _showAddExpenseSheet(BuildContext context, WidgetRef ref) { showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => _AddExpenseSheet(workshopId: workshopId)); }
  void _showAddPaymentSheet(BuildContext context, WidgetRef ref) { showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => _AddPaymentSheet(workshopId: workshopId)); }
}

// ──────────────────────────── OTHER TABS ────────────────────────────

class _OverviewTab extends ConsumerWidget {
  final String workshopId;
  const _OverviewTab({required this.workshopId});
  @override Widget build(BuildContext context, WidgetRef ref) => const Center(child: Text('جاري تطوير الإحصائيات...'));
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
        data: (workers) => workers.isEmpty ? _buildEmptyState('لا يوجد عمال مضافون لهذه الورشة') : ListView.builder(padding: const EdgeInsets.all(16), itemCount: workers.length, itemBuilder: (ctx, i) => _buildWorkerItem(context, ref, workers[i])),
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo)),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: _buildAddFAB(() => _showAddWorkerOptions(context, ref, workshopId)),
    );
  }

  Widget _buildWorkerItem(BuildContext context, WidgetRef ref, Worker worker) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: AppColors.primaryIndigo.withValues(alpha: 0.1), child: Text(worker.name[0], style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, color: AppColors.primaryIndigo))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(worker.name, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 15)), Text(worker.rankLabel, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w700))])),
          IconButton(icon: const Icon(Icons.remove_circle_outline_rounded, color: AppColors.danger), onPressed: () => _confirmRemoveWorker(context, ref, workshopId, worker)),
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
          TextButton(onPressed: () async { await ref.read(workersDaoProvider).removeWorkerFromWorkshop(worker.id, workshopId); ref.invalidate(workshopWorkersProvider(workshopId)); if (ctx.mounted) Navigator.pop(ctx); }, child: Text('تأكيد الإبعاد', style: GoogleFonts.tajawal(color: AppColors.danger, fontWeight: FontWeight.w900))),
        ],
      ),
    );
  }

  void _showAddWorkerOptions(BuildContext context, WidgetRef ref, String workshopId) {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)), margin: const EdgeInsets.only(bottom: 24)),
            _OptionCard(title: 'عامل جديد', subtitle: 'تسجيل عامل جديد وضمه لهذه الورشة', icon: Icons.person_add_alt_1_rounded, color: AppColors.primaryIndigo, onTap: () { Navigator.pop(ctx); _showAddNewWorkerSheet(context, ref, workshopId); }),
            const SizedBox(height: 12),
            _OptionCard(title: 'اختيار من الموجودين', subtitle: 'إضافة عمال مسجلين مسبقاً', icon: Icons.people_outline_rounded, color: AppColors.accentAmber, onTap: () { Navigator.pop(ctx); _showAssignExistingSheet(context, ref, workshopId); }),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showAddNewWorkerSheet(BuildContext context, WidgetRef ref, String workshopId) {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => AddWorkerSheet(onSuccess: (worker) async { await ref.read(workersDaoProvider).assignWorkerToWorkshop(worker.id, workshopId); ref.invalidate(workshopWorkersProvider(workshopId)); }));
  }

  void _showAssignExistingSheet(BuildContext context, WidgetRef ref, String workshopId) {
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => _AssignWorkerSheet(workshopId: workshopId));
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
        data: (tasks) => tasks.isEmpty ? _buildEmptyState('لا توجد مهام حالية') : ListView.builder(padding: const EdgeInsets.all(16), itemCount: tasks.length, itemBuilder: (ctx, i) => _buildTaskItem(context, ref, tasks[i])),
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo)),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: _buildAddFAB(() => _showAddTaskSheet(context, ref)),
    );
  }

  Widget _buildTaskItem(BuildContext context, WidgetRef ref, WorkshopTask t) {
    final overdue = t.dueDate.isBefore(DateTime.now().subtract(const Duration(days: 1))) && !t.isCompleted;
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: t.isCompleted ? Colors.white.withValues(alpha: 0.6) : Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: overdue ? AppColors.danger.withValues(alpha: 0.2) : Colors.transparent)),
      child: Row(
        children: [
          Checkbox(value: t.isCompleted, activeColor: AppColors.success, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)), onChanged: (v) async { await ref.read(workshopsDaoProvider).toggleTaskComplete(t.id, v ?? false); ref.invalidate(workshopTasksProvider(workshopId)); }),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t.description, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 14, decoration: t.isCompleted ? TextDecoration.lineThrough : null, color: t.isCompleted ? AppColors.textSecondary : AppColors.textPrimary)), Text('الموعد: ${DateFormat('dd/MM').format(t.dueDate)}', style: GoogleFonts.tajawal(fontSize: 10, color: overdue ? AppColors.danger : AppColors.textSecondary, fontWeight: FontWeight.w800))])),
          IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.textSecondary), onPressed: () => _confirmDeleteTask(context, ref, t)),
        ],
      ),
    );
  }

  void _confirmDeleteTask(BuildContext context, WidgetRef ref, WorkshopTask t) {
    showDialog( context: context, builder: (ctx) => AlertDialog( shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: Text('حذف مهمة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)), content: const Text('هل أنت متأكد من حذف هذه المهمة؟'), actions: [ TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), TextButton(onPressed: () async { await ref.read(workshopsDaoProvider).deleteTask(t.id); ref.invalidate(workshopTasksProvider(workshopId)); if (ctx.mounted) Navigator.pop(ctx); }, child: Text('حذف', style: GoogleFonts.tajawal(color: AppColors.danger, fontWeight: FontWeight.w900))) ] ) );
  }
  void _showAddTaskSheet(BuildContext context, WidgetRef ref) { showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => _AddTaskSheet(workshopId: workshopId)); }
}

// ──────────────────────────── SHEETS & WIDGETS ────────────────────────────

class _OptionCard extends StatelessWidget {
  final String title; final String subtitle; final IconData icon; final Color color; final VoidCallback onTap;
  const _OptionCard({required this.title, required this.subtitle, required this.icon, required this.color, required this.onTap});
  @override Widget build(BuildContext context) { return InkWell( onTap: onTap, borderRadius: BorderRadius.circular(20), child: Container( padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: 0.1))), child: Row( children: [ Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: color, size: 28)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 16)), Text(subtitle, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary))])) ] ) ) ); }
}

class _AssignWorkerSheet extends ConsumerStatefulWidget {
  final String workshopId; const _AssignWorkerSheet({required this.workshopId});
  @override ConsumerState<_AssignWorkerSheet> createState() => _AssignWorkerSheetState();
}
class _AssignWorkerSheetState extends ConsumerState<_AssignWorkerSheet> {
  final Set<String> _selectedIds = {};
  @override Widget build(BuildContext context) { final availableAsync = ref.watch(availableWorkersProvider(widget.workshopId)); return Container( padding: const EdgeInsets.all(24), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))), child: Column( mainAxisSize: MainAxisSize.min, children: [ Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)), margin: const EdgeInsets.only(bottom: 24)), Text('إضافة عمال للورشة', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900)), const SizedBox(height: 20), availableAsync.when( data: (workers) => workers.isEmpty ? Padding(padding: const EdgeInsets.all(32), child: Text('لا يوجد عمال متاحون', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700))) : Column( children: [ ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4), child: ListView.builder( shrinkWrap: true, itemCount: workers.length, itemBuilder: (context, index) { final w = workers[index]; final isSelected = _selectedIds.contains(w.id); return ListTile( leading: CircleAvatar(backgroundColor: isSelected ? AppColors.primaryIndigo : AppColors.background, child: isSelected ? const Icon(Icons.check_rounded, color: Colors.white) : Text(w.name[0])), title: Text(w.name, style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)), trailing: Checkbox(value: isSelected, activeColor: AppColors.primaryIndigo, onChanged: (v) => setState(() => v! ? _selectedIds.add(w.id) : _selectedIds.remove(w.id))), onTap: () => setState(() => isSelected ? _selectedIds.remove(w.id) : _selectedIds.add(w.id))); })), const SizedBox(height: 24), SizedBox(width: double.infinity, child: ElevatedButton( onPressed: _selectedIds.isEmpty ? null : () async { for (final id in _selectedIds) { await ref.read(workersDaoProvider).assignWorkerToWorkshop(id, widget.workshopId); } ref.invalidate(workshopWorkersProvider(widget.workshopId)); if (context.mounted) Navigator.pop(context); }, style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryIndigo, padding: const EdgeInsets.symmetric(vertical: 16)), child: Text('إضافة العمال المحددين', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: Colors.white)))) ] ), loading: () => const Center(child: CircularProgressIndicator()), error: (e, s) => Text('Error: $e') ) ] ) ); }
}

class _FinanceItem { final String title; final double amount; final DateTime date; final bool isExpense; final String id; _FinanceItem({required this.title, required this.amount, required this.date, required this.isExpense, required this.id}); }

class _AddTaskSheet extends ConsumerStatefulWidget {
  final String workshopId; const _AddTaskSheet({required this.workshopId});
  @override ConsumerState<_AddTaskSheet> createState() => _AddTaskSheetState();
}
class _AddTaskSheetState extends ConsumerState<_AddTaskSheet> {
  final descC = TextEditingController(); DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
  @override Widget build(BuildContext context) { return Container( padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))), child: Column( mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [ Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)), margin: const EdgeInsets.only(bottom: 24), alignment: Alignment.center), Text('مهمة جديدة', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900), textAlign: TextAlign.center), const SizedBox(height: 24), TextField(controller: descC, decoration: InputDecoration(labelText: 'وصف المهمة', prefixIcon: const Icon(Icons.assignment_rounded, color: AppColors.primaryIndigo), filled: true, fillColor: AppColors.background, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))), const SizedBox(height: 16), InkWell(onTap: () async { final p = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365))); if (p != null) setState(() => selectedDate = p); }, child: Container(padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16), decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(16)), child: Row(children: [const Icon(Icons.calendar_today_rounded, size: 20, color: AppColors.primaryIndigo), const SizedBox(width: 12), Text('الموعد: ${DateFormat('dd/MM/yyyy').format(selectedDate)}', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800))]))), const SizedBox(height: 24), ElevatedButton(onPressed: () async { if (descC.text.isEmpty) return; final task = WorkshopTask(workshopId: widget.workshopId, description: descC.text, dueDate: selectedDate); await ref.read(workshopsDaoProvider).insertTask(task); ref.invalidate(workshopTasksProvider(widget.workshopId)); if (context.mounted) Navigator.pop(context); }, style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryIndigo, padding: const EdgeInsets.symmetric(vertical: 18)), child: Text('حفظ المهمة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: Colors.white))) ] ) ); }
}

class _AddExpenseSheet extends ConsumerStatefulWidget {
  final String workshopId; const _AddExpenseSheet({required this.workshopId});
  @override ConsumerState<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}
class _AddExpenseSheetState extends ConsumerState<_AddExpenseSheet> {
  final nameC = TextEditingController(); final amountC = TextEditingController(); DateTime date = DateTime.now();
  @override Widget build(BuildContext context) { return Container( padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))), child: Column( mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [ Text('تسجيل مصروف جديد', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900), textAlign: TextAlign.center), const SizedBox(height: 20), TextField(controller: nameC, decoration: const InputDecoration(labelText: 'وصف المصروف (سلعة، كراء...)', prefixIcon: Icon(Icons.shopping_bag_outlined))), const SizedBox(height: 12), TextField(controller: amountC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ (درهم)', prefixIcon: Icon(Icons.money))), const SizedBox(height: 20), ElevatedButton(onPressed: () async { final amount = double.tryParse(amountC.text) ?? 0; if (nameC.text.isEmpty || amount <= 0) return; await ref.read(workshopsDaoProvider).insertExpense(Expense(workshopId: widget.workshopId, itemName: nameC.text, price: amount, date: date)); ref.invalidate(workshopExpensesProvider(widget.workshopId)); if (context.mounted) Navigator.pop(context); }, style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger), child: const Text('حفظ المصروف', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))) ] ) ); }
}

class _AddPaymentSheet extends ConsumerStatefulWidget {
  final String workshopId; const _AddPaymentSheet({required this.workshopId});
  @override ConsumerState<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}
class _AddPaymentSheetState extends ConsumerState<_AddPaymentSheet> {
  final amountC = TextEditingController(); DateTime date = DateTime.now();
  @override Widget build(BuildContext context) { return Container( padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))), child: Column( mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [ Text('تسجيل دفعة مستلمة', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900), textAlign: TextAlign.center), const SizedBox(height: 20), TextField(controller: amountC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مبلغ الدفعة (درهم)', prefixIcon: Icon(Icons.add_card_rounded))), const SizedBox(height: 20), ElevatedButton(onPressed: () async { final amount = double.tryParse(amountC.text) ?? 0; if (amount <= 0) return; await ref.read(workshopsDaoProvider).insertPayment(ClientPayment(workshopId: widget.workshopId, amountReceived: amount, date: date)); ref.invalidate(workshopPaymentsProvider(widget.workshopId)); if (context.mounted) Navigator.pop(context); }, style: ElevatedButton.styleFrom(backgroundColor: AppColors.success), child: const Text('حفظ الدفعة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))) ] ) ); }
}

Widget _buildEmptyState(String msg) { return Center( child: Column( mainAxisAlignment: MainAxisAlignment.center, children: [ Icon(Icons.hourglass_empty_rounded, color: AppColors.textSecondary.withValues(alpha: 0.2), size: 64), const SizedBox(height: 16), Text(msg, style: GoogleFonts.tajawal(color: AppColors.textSecondary, fontWeight: FontWeight.w800)) ] ) ); }
Widget _buildAddFAB(VoidCallback onPressed) { return FloatingActionButton( onPressed: onPressed, backgroundColor: AppColors.accentAmber, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.add_rounded, size: 32) ); }
