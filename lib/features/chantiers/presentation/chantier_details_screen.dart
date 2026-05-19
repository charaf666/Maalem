import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/recent_activity/data/recent_activity_provider.dart';
import 'package:maalem/features/chantiers/domain/chantier.dart';

// Design tokens — matches the rest of the app
const _bg   = Color(0xFFF6F7FB);
const _ink  = Color(0xFF14142B);
const _sub  = Color(0xFF6E7191);
const _line = Color(0xFFEFF0F6);

class ChantierDetailsScreen extends ConsumerWidget {
  final String workshopId;
  const ChantierDetailsScreen({super.key, required this.workshopId});

  Color _statusColor(WorkshopStatus s) {
    switch (s) {
      case WorkshopStatus.active: return AppColors.success;
      case WorkshopStatus.paused: return AppColors.paused;
      case WorkshopStatus.finished: return _sub;
    }
  }
  String _statusText(WorkshopStatus s) {
    switch (s) {
      case WorkshopStatus.active: return 'نشطة';
      case WorkshopStatus.paused: return 'متوقفة';
      case WorkshopStatus.finished: return 'منتهية';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workshopsAsync = ref.watch(workshopsListProvider);
    final workshop = workshopsAsync.value?.firstWhere(
      (w) => w.id == workshopId,
      orElse: () => Workshop(title: 'جاري التحميل...'),
    );
    if (workshop == null || workshop.id.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo)));
    }

    final statusColor = _statusColor(workshop.status);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _bg,
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            // ── Ultra-Compact Elegant App Bar ──
            SliverAppBar(
              pinned: true,
              expandedHeight: 100,
              backgroundColor: _bg,
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: Padding(
                padding: const EdgeInsets.all(8),
                child: Material(
                  color: _line,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _ink),
                  ),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              workshop.title,
                              style: GoogleFonts.tajawal(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: _ink,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: statusColor),
                              ),
                              child: Text(
                                _statusText(workshop.status),
                                style: GoogleFonts.tajawal(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (workshop.location != null && workshop.location!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.location_on_rounded, size: 11, color: _sub),
                              const SizedBox(width: 3),
                              Text(
                                workshop.location!,
                                style: GoogleFonts.tajawal(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: _sub,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          body: _FinanceTab(workshopId: workshopId),
        ),
      ),
    );
  }
}


// ──────────────────────────── FINANCIAL TAB (CURVED HEADER DESIGN) ────────────────────────────

class _FinanceTab extends ConsumerWidget {
  final String workshopId;
  const _FinanceTab({required this.workshopId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expenses = ref.watch(workshopExpensesProvider(workshopId)).value ?? [];
    final payments = ref.watch(workshopPaymentsProvider(workshopId)).value ?? [];

    final double totalExpenses = expenses.fold(0, (s, e) => s + e.price);
    final double totalPayments = payments.fold(0, (s, p) => s + p.amountReceived);
    final double net = totalPayments - totalExpenses;

    final List<_FinanceItem> items = [
      ...expenses.map((e) => _FinanceItem(title: e.itemName, amount: e.price, date: e.date, isExpense: true, id: e.id)),
      ...payments.map((p) => _FinanceItem(title: 'دفعة مستلمة', amount: p.amountReceived, date: p.date, isExpense: false, id: p.id)),
    ]..sort((a, b) => b.date.compareTo(a.date));

    final fmt = NumberFormat('#,##0', 'en_US');
    final netColor = net >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          // ── Curved Header Banner ──
          _FinanceHeader(net: net, fmt: fmt, netColor: netColor, totalPayments: totalPayments, totalExpenses: totalExpenses),

          // ── Section Title ──
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
            child: Row(
              children: [
                const Icon(Icons.receipt_long_rounded, size: 16, color: _sub),
                const SizedBox(width: 8),
                Text('سجل المعاملات', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800, color: _sub)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(8)),
                  child: Text('${items.length} سجل', style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: _sub)),
                ),
              ],
            ),
          ),

          // ── Transaction List ──
          Expanded(
            child: items.isEmpty
                ? _buildEmptyState('لم يتم تسجيل أي معاملة بعد')
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    itemCount: items.length,
                    itemBuilder: (ctx, i) => _LedgerTile(item: items[i], ref: ref, workshopId: workshopId),
                  ),
          ),

          // ── Sticky Bottom Action Bar ──
          _StickyActionBar(
            onAddPayment: () => _showSheet(context, ref, isExpense: false),
            onAddExpense: () => _showSheet(context, ref, isExpense: true),
          ),
        ],
      ),
    );
  }

  void _showSheet(BuildContext context, WidgetRef ref, {required bool isExpense}) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => isExpense ? _AddExpenseSheet(workshopId: workshopId) : _AddPaymentSheet(workshopId: workshopId),
    );
  }
}

// ── Curved Header ──
class _FinanceHeader extends StatelessWidget {
  final double net, totalPayments, totalExpenses;
  final NumberFormat fmt;
  final Color netColor;
  const _FinanceHeader({required this.net, required this.fmt, required this.netColor, required this.totalPayments, required this.totalExpenses});

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _BottomCurveClipper(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 52),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E1B4B), Color(0xFF4338CA)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Label
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                  child: Text('الرصيد الصافي', style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white70)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Big Balance
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${net >= 0 ? "+" : ""}${fmt.format(net)}',
                      style: GoogleFonts.tajawal(fontSize: 38, fontWeight: FontWeight.w900, color: Colors.white, height: 1),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text('د.م', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white60)),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Mini stats row
            Row(
              children: [
                _MiniStat(label: 'الدفعات', value: '+${fmt.format(totalPayments)} د.م', icon: Icons.south_west_rounded, color: const Color(0xFF34D399)),
                const SizedBox(width: 1),
                Container(width: 1, height: 32, color: Colors.white.withValues(alpha: 0.2)),
                const SizedBox(width: 1),
                _MiniStat(label: 'المصاريف', value: '-${fmt.format(totalExpenses)} د.م', icon: Icons.north_east_rounded, color: const Color(0xFFF87171)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _MiniStat({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 14),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white54)),
              Text(value, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white)),
            ],
          ),
        ],
      ),
    );
  }
}

class _BottomCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 30);
    path.quadraticBezierTo(size.width / 2, size.height + 20, size.width, size.height - 30);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }
  @override bool shouldReclip(_) => false;
}

// ── Ledger Tile ──
class _LedgerTile extends StatelessWidget {
  final _FinanceItem item;
  final WidgetRef ref;
  final String workshopId;
  const _LedgerTile({required this.item, required this.ref, required this.workshopId});

  @override
  Widget build(BuildContext context) {
    final isExpense = item.isExpense;
    final color = isExpense ? const Color(0xFFEF4444) : const Color(0xFF10B981);
    final fmt = NumberFormat('#,##0', 'en_US');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Colored left indicator
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
              ),
            ),
            // Icon
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                child: Icon(isExpense ? Icons.receipt_rounded : Icons.savings_rounded, color: color, size: 18),
              ),
            ),
            // Text
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(item.title, style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 14, color: _ink)),
                    const SizedBox(height: 3),
                    Text(DateFormat('dd MMM yyyy', 'ar').format(item.date), style: GoogleFonts.tajawal(fontSize: 11, color: _sub, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
            // Amount
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${isExpense ? "-" : "+"}${fmt.format(item.amount)}',
                    style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w900, color: color),
                  ),
                  Text('د.م', style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w600, color: _sub)),
                ],
              ),
            ),
            // Delete
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                onTap: () => _confirmDelete(context, ref),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(Icons.delete_outline_rounded, size: 18, color: _sub.withValues(alpha: 0.5)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('حذف سجل', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: _ink)),
        content: Text('هل تريد حذف "${item.title}" بقيمة ${item.amount.toStringAsFixed(0)} د.م؟', style: GoogleFonts.tajawal(fontWeight: FontWeight.w600, color: _sub)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إلغاء', style: GoogleFonts.tajawal(color: _sub))),
          TextButton(
            onPressed: () async {
              if (item.isExpense) {
                await ref.read(workshopsDaoProvider).deleteExpense(item.id);
                ref.invalidate(workshopExpensesProvider(workshopId));
                ref.read(recentActivityProvider.notifier).addLog(
                  message: 'تم حذف مصروف "${item.title}" بقيمة ${item.amount.toStringAsFixed(0)} درهم',
                  icon: Icons.delete_sweep_rounded,
                  color: const Color(0xFFEF4444),
                );
              } else {
                await ref.read(workshopsDaoProvider).deletePayment(item.id);
                ref.invalidate(workshopPaymentsProvider(workshopId));
                ref.read(recentActivityProvider.notifier).addLog(
                  message: 'تم حذف دفعة مستلمة بقيمة ${item.amount.toStringAsFixed(0)} درهم',
                  icon: Icons.delete_sweep_rounded,
                  color: const Color(0xFFEF4444),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text('حذف', style: GoogleFonts.tajawal(color: AppColors.danger, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

// ── Sticky Bottom Action Bar ──
class _StickyActionBar extends StatelessWidget {
  final VoidCallback onAddPayment, onAddExpense;
  const _StickyActionBar({required this.onAddPayment, required this.onAddExpense});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _line, width: 1)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: Row(
        children: [
          // Payment Button (Solid)
          Expanded(
            flex: 3,
            child: Material(
              color: const Color(0xFF4338CA),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: onAddPayment,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 50,
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text('دفعة جديدة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Expense Button (Outlined)
          Expanded(
            flex: 2,
            child: Material(
              color: const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: onAddExpense,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 50,
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.remove_rounded, color: Color(0xFFEF4444), size: 20),
                      const SizedBox(width: 6),
                      Text('مصروف', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFFEF4444))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _FinanceItem { final String title; final double amount; final DateTime date; final bool isExpense; final String id; _FinanceItem({required this.title, required this.amount, required this.date, required this.isExpense, required this.id}); }

class _AddExpenseSheet extends ConsumerStatefulWidget {
  final String workshopId; const _AddExpenseSheet({required this.workshopId});
  @override ConsumerState<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}
class _AddExpenseSheetState extends ConsumerState<_AddExpenseSheet> {
  final nameC = TextEditingController(); final amountC = TextEditingController(); DateTime date = DateTime.now();
  @override Widget build(BuildContext context) { return Container( padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))), child: Column( mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [ Text('تسجيل مصروف جديد', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900), textAlign: TextAlign.center), const SizedBox(height: 20), TextField(controller: nameC, decoration: const InputDecoration(labelText: 'وصف المصروف (سلعة، كراء...)', prefixIcon: Icon(Icons.shopping_bag_outlined))), const SizedBox(height: 12), TextField(controller: amountC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ (درهم)', prefixIcon: Icon(Icons.money))), const SizedBox(height: 20), ElevatedButton(
    onPressed: () async { 
      final amount = double.tryParse(amountC.text) ?? 0; 
      if (nameC.text.isEmpty || amount <= 0) return; 
      await ref.read(workshopsDaoProvider).insertExpense(Expense(workshopId: widget.workshopId, itemName: nameC.text, price: amount, date: date)); 
      ref.invalidate(workshopExpensesProvider(widget.workshopId)); 
      ref.read(recentActivityProvider.notifier).addLog(
        message: 'تم تسجيل مصروف "${nameC.text}" بقيمة $amount درهم',
        icon: Icons.money_off_rounded,
        color: const Color(0xFFEF4444),
      );
      if (context.mounted) Navigator.pop(context); 
    }, 
    style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger), child: const Text('حفظ المصروف', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))) ] ) ); }
}

class _AddPaymentSheet extends ConsumerStatefulWidget {
  final String workshopId; const _AddPaymentSheet({required this.workshopId});
  @override ConsumerState<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}
class _AddPaymentSheetState extends ConsumerState<_AddPaymentSheet> {
  final amountC = TextEditingController(); DateTime date = DateTime.now();
  @override Widget build(BuildContext context) { return Container( padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))), child: Column( mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [ Text('تسجيل دفعة مستلمة', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900), textAlign: TextAlign.center), const SizedBox(height: 20), TextField(controller: amountC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مبلغ الدفعة (درهم)', prefixIcon: Icon(Icons.add_card_rounded))), const SizedBox(height: 20), ElevatedButton(
    onPressed: () async { 
      final amount = double.tryParse(amountC.text) ?? 0; 
      if (amount <= 0) return; 
      await ref.read(workshopsDaoProvider).insertPayment(ClientPayment(workshopId: widget.workshopId, amountReceived: amount, date: date)); 
      ref.invalidate(workshopPaymentsProvider(widget.workshopId)); 
      ref.read(recentActivityProvider.notifier).addLog(
        message: 'تم استلام دفعة بقيمة $amount درهم',
        icon: Icons.savings_rounded,
        color: const Color(0xFF10B981),
      );
      if (context.mounted) Navigator.pop(context); 
    }, 
    style: ElevatedButton.styleFrom(backgroundColor: AppColors.success), child: const Text('حفظ الدفعة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))) ] ) ); }
}

Widget _buildEmptyState(String msg) { return Center( child: Column( mainAxisAlignment: MainAxisAlignment.center, children: [ Icon(Icons.hourglass_empty_rounded, color: AppColors.textSecondary.withValues(alpha: 0.2), size: 64), const SizedBox(height: 16), Text(msg, style: GoogleFonts.tajawal(color: AppColors.textSecondary, fontWeight: FontWeight.w800)) ] ) ); }
