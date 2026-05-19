import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/chantiers/domain/chantier.dart';

// Design tokens
const _bg = Color(0xFFF6F7FB);
const _ink = Color(0xFF14142B);
const _sub = Color(0xFF6E7191);
const _line = Color(0xFFEFF0F6);

class ChantiersScreen extends ConsumerStatefulWidget {
  const ChantiersScreen({super.key});

  @override
  ConsumerState<ChantiersScreen> createState() => _ChantiersScreenState();
}

class _ChantierFilter {
  final String label;
  final WorkshopStatus? status;
  _ChantierFilter(this.label, this.status);
}

class _ChantiersScreenState extends ConsumerState<ChantiersScreen> {
  WorkshopStatus? _selectedStatus = WorkshopStatus.active;

  final List<_ChantierFilter> _filters = [
    _ChantierFilter('نشطة', WorkshopStatus.active),
    _ChantierFilter('معلقة', WorkshopStatus.paused),
    _ChantierFilter('منتهية', WorkshopStatus.finished),
    _ChantierFilter('الكل', null),
  ];

  @override
  Widget build(BuildContext context) {
    final workshopsAsync = ref.watch(workshopsListProvider);

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ورشات العمل', style: GoogleFonts.tajawal(fontSize: 26, fontWeight: FontWeight.w900, color: _ink)),
                        const SizedBox(height: 2),
                        Text('إدارة ومتابعة مشاريعك الحالية', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w500, color: _sub)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Status Filter Bar ──
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: _filters.map((f) {
                  final isSelected = _selectedStatus == f.status;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(f.label),
                      selected: isSelected,
                      onSelected: (val) => setState(() => _selectedStatus = f.status),
                      labelStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w800, fontSize: 12, color: isSelected ? Colors.white : _sub),
                      selectedColor: AppColors.primaryIndigo,
                      backgroundColor: Colors.white,
                      checkmarkColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: isSelected ? AppColors.primaryIndigo : _line)),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // ── Workshops List ──
            Expanded(
              child: workshopsAsync.when(
                data: (workshops) {
                  if (workshops.isEmpty) {
                    return _buildInitialEmptyState(context, ref);
                  }

                  final filtered = _selectedStatus == null 
                      ? workshops 
                      : workshops.where((w) => w.status == _selectedStatus).toList();

                  if (filtered.isEmpty) {
                    return _buildFilteredEmptyState();
                  }
                  
                  return ListView.builder(
                    padding: EdgeInsets.fromLTRB(24, 0, 24, MediaQuery.of(context).padding.bottom + 90),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => _WorkshopCard(workshop: filtered[index]),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo)),
                error: (e, s) => Center(child: Text('خطأ: $e')),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: (workshopsAsync.value?.isNotEmpty ?? false)
        ? Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).padding.bottom + 82,
            ),
            child: FloatingActionButton(
              onPressed: () => _showAddWorkshopSheet(context, ref),
              backgroundColor: AppColors.primaryIndigo,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.add_rounded, size: 28),
            ),
          )
        : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildInitialEmptyState(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.business_center_rounded, size: 36, color: _sub),
            ),
            const SizedBox(height: 20),
            Text('لا توجد ورشات عمل بعد', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: _ink)),
            const SizedBox(height: 6),
            Text('ابدأ بإضافة أول ورشة عمل لتتبع مصاريفها ومداخيلها وعمالها', style: GoogleFonts.tajawal(fontSize: 13, color: _sub), textAlign: TextAlign.center),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => _showAddWorkshopSheet(context, ref),
                icon: const Icon(Icons.add_rounded, size: 22),
                label: Text(
                  'إضافة أول ورشة عمل',
                  style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryIndigo,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilteredEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.business_center_rounded, size: 36, color: _sub),
          ),
          const SizedBox(height: 20),
          Text('لا توجد ورشات بهذا النوع', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: _ink)),
          const SizedBox(height: 6),
          Text('جرب تغيير نوع الفلترة فـ الأعلى', style: GoogleFonts.tajawal(fontSize: 13, color: _sub)),
        ],
      ),
    );
  }

  void _showAddWorkshopSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const AddWorkshopSheet(),
    );
  }
}

// ── WORKSHOP CARD ──
class _WorkshopCard extends ConsumerWidget {
  final Workshop workshop;
  const _WorkshopCard({required this.workshop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(workshopExpensesProvider(workshop.id));
    final paymentsAsync = ref.watch(workshopPaymentsProvider(workshop.id));

    final double totalExpenses = expensesAsync.value?.fold<double>(0.0, (s, e) => s + e.price) ?? 0.0;
    final double totalPayments = paymentsAsync.value?.fold<double>(0.0, (s, p) => s + p.amountReceived) ?? 0.0;
    final double net = totalPayments - totalExpenses;
    final isPos = net >= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          context.push('/chantier/${workshop.id}');
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: title + status + menu
              Row(
                children: [
                  // Icon
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryIndigo.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.business_rounded, color: AppColors.primaryIndigo, size: 20),
                  ),
                  const SizedBox(width: 14),
                  // Title + location
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          workshop.title,
                          style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: _ink),
                        ),
                        if (workshop.location != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              workshop.location!,
                              style: GoogleFonts.tajawal(fontSize: 12, color: _sub, fontWeight: FontWeight.w500),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _StatusBadge(status: workshop.status),
                  _buildActionMenu(context, ref),
                ],
              ),

              // Separator
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, color: _line),
              ),

              // Bottom row: stats + arrow
              Row(
                children: [
                  // 1. Total Income
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE6F4EA), // Light Green
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.arrow_downward_rounded, size: 14, color: Color(0xFF137333)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${totalPayments.toStringAsFixed(0)} د',
                                style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w900, color: const Color(0xFF137333)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text('مقبوض', style: GoogleFonts.tajawal(fontSize: 9, fontWeight: FontWeight.w600, color: _sub)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. Total Expenses
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCE8E6), // Light Red
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.arrow_upward_rounded, size: 14, color: Color(0xFFC5221F)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${totalExpenses.toStringAsFixed(0)} د',
                                style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w900, color: const Color(0xFFC5221F)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text('مصاريف', style: GoogleFonts.tajawal(fontSize: 9, fontWeight: FontWeight.w600, color: _sub)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 3. Net Balance
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: isPos ? const Color(0xFFE6F4EA) : const Color(0xFFFCE8E6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            isPos ? Icons.account_balance_wallet_rounded : Icons.warning_amber_rounded,
                            size: 14,
                            color: isPos ? const Color(0xFF137333) : const Color(0xFFC5221F),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${net.abs().toStringAsFixed(0)} د',
                                style: GoogleFonts.tajawal(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: isPos ? const Color(0xFF137333) : const Color(0xFFC5221F),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text('الصافي', style: GoogleFonts.tajawal(fontSize: 9, fontWeight: FontWeight.w600, color: _sub)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 4),

                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.arrow_forward_ios_rounded, size: 12, color: _sub.withValues(alpha: 0.5)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionMenu(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert_rounded, color: _sub.withValues(alpha: 0.5), size: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (value) async {
        final notifier = ref.read(workshopsListProvider.notifier);
        switch (value) {
          case 'edit':
            _showEditWorkshopSheet(context, ref);
            break;
          case 'pause':
            await notifier.updateStatus(workshop.id, WorkshopStatus.paused);
            break;
          case 'finish':
            await notifier.updateStatus(workshop.id, WorkshopStatus.finished);
            break;
          case 'resume':
            await notifier.updateStatus(workshop.id, WorkshopStatus.active);
            break;
          case 'delete':
            _showDeleteDialog(context, ref);
            break;
        }
      },
      itemBuilder: (ctx) => [
        PopupMenuItem(value: 'edit', child: _PopupItem(icon: Icons.edit_rounded, text: 'تعديل', color: AppColors.primaryIndigo)),
        if (workshop.status == WorkshopStatus.active)
          PopupMenuItem(value: 'pause', child: _PopupItem(icon: Icons.pause_circle_outline_rounded, text: 'تعليق', color: AppColors.paused)),
        if (workshop.status != WorkshopStatus.finished)
          PopupMenuItem(value: 'finish', child: _PopupItem(icon: Icons.check_circle_outline_rounded, text: 'إنهاء', color: AppColors.success)),
        if (workshop.status != WorkshopStatus.active)
          PopupMenuItem(value: 'resume', child: _PopupItem(icon: Icons.play_circle_outline_rounded, text: 'استئناف', color: AppColors.success)),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'delete', child: _PopupItem(icon: Icons.delete_rounded, text: 'حذف', color: AppColors.danger)),
      ],
    );
  }

  void _showEditWorkshopSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true, // Cover the floating dock
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddWorkshopSheet(workshop: workshop),
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('حذف ورشة', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: _ink)),
        content: Text('هل أنت متأكد من حذف ورشة ${workshop.title}؟ لا يمكن التراجع عن هذا الإجراء.', style: GoogleFonts.tajawal(fontWeight: FontWeight.w600, color: _sub)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إلغاء', style: GoogleFonts.tajawal(color: _sub))),
          TextButton(
            onPressed: () async {
              await ref.read(workshopsListProvider.notifier).deleteWorkshop(workshop.id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text('حذف', style: GoogleFonts.tajawal(color: AppColors.danger, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

// ── STATUS BADGE ──
class _StatusBadge extends StatelessWidget {
  final WorkshopStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String text;
    switch (status) {
      case WorkshopStatus.active:
        color = AppColors.success;
        text = 'نشطة';
        break;
      case WorkshopStatus.paused:
        color = AppColors.paused;
        text = 'متوقفة';
        break;
      case WorkshopStatus.finished:
        color = _sub;
        text = 'منتهية';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

// ── POPUP ITEM ──
class _PopupItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _PopupItem({required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 12),
        Text(text, style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, fontSize: 14, color: _ink)),
      ],
    );
  }
}

// ── ADD/EDIT WORKSHOP SHEET ──
class AddWorkshopSheet extends ConsumerStatefulWidget {
  final Workshop? workshop;
  const AddWorkshopSheet({super.key, this.workshop});

  @override
  ConsumerState<AddWorkshopSheet> createState() => _AddWorkshopSheetState();
}

class _AddWorkshopSheetState extends ConsumerState<AddWorkshopSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _locationController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.workshop?.title);
    _locationController = TextEditingController(text: widget.workshop?.location);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: const Color(0xFFD9DBE9), borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Text(
              widget.workshop != null ? 'تعديل ورشة العمل' : 'إضافة ورشة جديدة',
              style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: _ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            _buildTextField(controller: _titleController, label: 'اسم الورشة', icon: Icons.business_rounded),
            const SizedBox(height: 12),
            _buildTextField(controller: _locationController, label: 'الموقع (اختياري)', icon: Icons.location_on_rounded),
            const SizedBox(height: 28),

            Material(
              color: AppColors.primaryIndigo,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () async {
                  if (_titleController.text.isNotEmpty) {
                    if (widget.workshop != null) {
                      final updated = widget.workshop!.copyWith(
                        title: _titleController.text,
                        location: _locationController.text.isEmpty ? null : _locationController.text,
                      );
                      await ref.read(workshopsListProvider.notifier).updateWorkshop(updated);
                    } else {
                      final workshop = Workshop(
                        title: _titleController.text,
                        location: _locationController.text.isEmpty ? null : _locationController.text,
                      );
                      await ref.read(workshopsListProvider.notifier).addWorkshop(workshop);
                    }
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 52,
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text('حفظ الورشة', style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({required TextEditingController controller, required String label, required IconData icon}) {
    return TextField(
      controller: controller,
      style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, color: _ink),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.tajawal(color: _sub, fontWeight: FontWeight.w500),
        prefixIcon: Icon(icon, color: AppColors.primaryIndigo.withValues(alpha: 0.5), size: 20),
        filled: true,
        fillColor: _bg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primaryIndigo, width: 1)),
      ),
    );
  }
}
