import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/features/workers/domain/worker.dart';
import 'package:maalem/features/workers/presentation/worker_profile_screen.dart';

// Design tokens
const _bg = Color(0xFFF6F7FB);
const _ink = Color(0xFF14142B);
const _sub = Color(0xFF6E7191);
const _line = Color(0xFFEFF0F6);

// Filter state
enum WorkerFilter { all, active, inactive }

final workerFilterProvider = StateProvider<WorkerFilter>((ref) => WorkerFilter.all);

class WorkersScreen extends ConsumerWidget {
  const WorkersScreen({super.key});

  static const List<Color> _avatarColors = [
    Color(0xFF6366F1),
    Color(0xFFEC4899),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workersAsync = ref.watch(workersListProvider);
    final currentFilter = ref.watch(workerFilterProvider);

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
                        Text('قائمة العمال', style: GoogleFonts.tajawal(fontSize: 26, fontWeight: FontWeight.w900, color: _ink)),
                        const SizedBox(height: 2),
                        Text('إدارة شؤون ومعلومات العمال', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w500, color: _sub)),
                      ],
                    ),
                  ),
                  // Add button (replaces FAB)
                  Material(
                    color: AppColors.primaryIndigo,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () => _showAddWorkerSheet(context, ref),
                      borderRadius: BorderRadius.circular(14),
                      child: const SizedBox(
                        width: 48, height: 48,
                        child: Icon(Icons.person_add_rounded, color: Colors.white, size: 22),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Filter Chips ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _line),
                ),
                child: Row(
                  children: [
                    _FilterChip(label: 'الكل', isSelected: currentFilter == WorkerFilter.all, onTap: () => ref.read(workerFilterProvider.notifier).state = WorkerFilter.all),
                    _FilterChip(label: 'نشط', isSelected: currentFilter == WorkerFilter.active, onTap: () => ref.read(workerFilterProvider.notifier).state = WorkerFilter.active),
                    _FilterChip(label: 'معلّق', isSelected: currentFilter == WorkerFilter.inactive, onTap: () => ref.read(workerFilterProvider.notifier).state = WorkerFilter.inactive),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Workers List ──
            Expanded(
              child: workersAsync.when(
                data: (workers) {
                  final filtered = _applyFilter(workers, currentFilter);
                  if (filtered.isEmpty) {
                    return workers.isEmpty ? _buildEmptyState(context, ref) : _buildNoResultsState();
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => _WorkerCard(worker: filtered[index], index: index, avatarColor: _avatarColors[index % _avatarColors.length]),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo)),
                error: (e, s) => Center(child: Text('Error: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Worker> _applyFilter(List<Worker> workers, WorkerFilter filter) {
    switch (filter) {
      case WorkerFilter.all: return workers;
      case WorkerFilter.active: return workers.where((w) => w.isActive).toList();
      case WorkerFilter.inactive: return workers.where((w) => !w.isActive).toList();
    }
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.filter_list_off_rounded, size: 24, color: _sub),
          ),
          const SizedBox(height: 16),
          Text('لا يوجد عمال في هذه الفئة', style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: _sub)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.groups_rounded, size: 36, color: _sub),
          ),
          const SizedBox(height: 20),
          Text('لا يوجد عمال مضافون', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: _ink)),
          const SizedBox(height: 6),
          Text('أضف أول عامل لتبدأ في تتبع حضوره', style: GoogleFonts.tajawal(fontSize: 13, color: _sub)),
          const SizedBox(height: 24),
          Material(
            color: AppColors.primaryIndigo,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => _showAddWorkerSheet(context, ref),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_add_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Text('إضافة عامل جديد', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 14)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddWorkerSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true, // This ensures it covers the floating dock
      backgroundColor: Colors.transparent,
      builder: (ctx) => const AddWorkerSheet(),
    );
  }
}

// ── SEGMENTED FILTER ──
class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryIndigo : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.tajawal(
              color: isSelected ? Colors.white : _sub,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

// ── WORKER CARD ──
class _WorkerCard extends ConsumerWidget {
  final Worker worker;
  final int index;
  final Color avatarColor;
  const _WorkerCard({required this.worker, required this.index, required this.avatarColor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => WorkerProfileScreen(worker: worker, avatarColor: avatarColor),
          ));
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: avatarColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(worker.name[0], style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: avatarColor)),
                ),
              ),
              const SizedBox(width: 14),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(worker.name, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: _ink)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(6)),
                          child: Text(worker.rankLabel, style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w700, color: _sub)),
                        ),
                        const SizedBox(width: 8),
                        Text('${worker.defaultWage.toStringAsFixed(0)} د.م/يوم', style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primaryIndigo)),
                      ],
                    ),
                  ],
                ),
              ),
              // Actions
              _buildActionMenu(context, ref),
              const SizedBox(width: 4),
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _sub.withValues(alpha: 0.4)),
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
        if (value == 'edit') {
          _showEditWorkerSheet(context, ref);
        } else if (value == 'delete') {
          _showDeleteDialog(context, ref);
        }
      },
      itemBuilder: (ctx) => [
        PopupMenuItem(value: 'edit', child: _PopupItem(icon: Icons.edit_rounded, text: 'تعديل', color: AppColors.primaryIndigo)),
        PopupMenuItem(value: 'delete', child: _PopupItem(icon: Icons.delete_rounded, text: 'حذف', color: AppColors.danger)),
      ],
    );
  }

  void _showEditWorkerSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true, // This ensures it covers the floating dock
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddWorkerSheet(worker: worker),
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('حذف عامل', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: _ink)),
        content: Text('هل أنت متأكد من حذف ${worker.name}؟ لا يمكن التراجع عن هذا الإجراء.', style: GoogleFonts.tajawal(fontWeight: FontWeight.w600, color: _sub)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إلغاء', style: GoogleFonts.tajawal(color: _sub))),
          TextButton(
            onPressed: () async {
              await ref.read(workersListProvider.notifier).deleteWorker(worker.id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text('حذف', style: GoogleFonts.tajawal(color: AppColors.danger, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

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

// ── ADD/EDIT WORKER SHEET ──
class AddWorkerSheet extends ConsumerStatefulWidget {
  final Worker? worker;
  final Function(Worker)? onSuccess;
  const AddWorkerSheet({super.key, this.worker, this.onSuccess});

  @override
  ConsumerState<AddWorkerSheet> createState() => _AddWorkerSheetState();
}

class _AddWorkerSheetState extends ConsumerState<AddWorkerSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _wageController;
  WorkerRank? _selectedRank;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.worker?.name);
    _phoneController = TextEditingController(text: widget.worker?.phone);
    _wageController = TextEditingController(text: widget.worker?.defaultWage.toStringAsFixed(0));
    _selectedRank = widget.worker?.rank;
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
              widget.worker != null ? 'تعديل بيانات العامل' : 'إضافة عامل جديد',
              style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: _ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            _buildTextField(controller: _nameController, label: 'اسم العامل الكامل', icon: Icons.person_rounded),
            const SizedBox(height: 12),
            _buildTextField(controller: _phoneController, label: 'رقم الهاتف (اختياري)', icon: Icons.phone_rounded, keyboardType: TextInputType.phone),
            const SizedBox(height: 20),

            Text('الرتبة واليومية', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w800, color: _ink)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: _line)),
              child: Row(
                children: [
                  _buildRankChip(WorkerRank.maalem, 'معلم'),
                  const SizedBox(width: 4),
                  _buildRankChip(WorkerRank.khaddam, 'خدام'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildTextField(controller: _wageController, label: 'ثمن اليومية (DH)', icon: Icons.payments_rounded, keyboardType: TextInputType.number),
            const SizedBox(height: 28),

            Row(
              children: [
                if (widget.worker == null)
                  Expanded(
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: () => _handleSave(true),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _line),
                          ),
                          child: Text('عامل آخر', style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w800, color: _sub)),
                        ),
                      ),
                    ),
                  ),
                if (widget.worker == null) const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Material(
                    color: AppColors.primaryIndigo,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () => _handleSave(false),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Text(widget.worker != null ? 'تحديث' : 'حفظ', style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSave(bool addAnother) async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('الرجاء إدخال اسم العامل', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700)), backgroundColor: AppColors.danger, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      );
      return;
    }

    if (_selectedRank == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('الرجاء اختيار رتبة العامل', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700)), backgroundColor: AppColors.danger, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      );
      return;
    }

    final worker = widget.worker?.copyWith(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      rank: _selectedRank!,
      defaultWage: double.tryParse(_wageController.text) ?? 0,
    ) ?? Worker(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      rank: _selectedRank!,
      defaultWage: double.tryParse(_wageController.text) ?? 0,
    );

    if (widget.worker != null) {
      await ref.read(workersListProvider.notifier).updateWorker(worker);
    } else {
      await ref.read(workersListProvider.notifier).addWorker(worker);
      if (widget.onSuccess != null) widget.onSuccess!(worker);
    }

    if (addAnother) {
      final savedName = _nameController.text;
      _nameController.clear();
      _phoneController.clear();
      setState(() => _selectedRank = null);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تمت إضافة $savedName بنجاح', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700)),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 1),
        ),
      );
    } else {
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _buildTextField({required TextEditingController controller, required String label, required IconData icon, TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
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

  Widget _buildRankChip(WorkerRank rank, String label) {
    final isSelected = _selectedRank == rank;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedRank = rank;
            if (_wageController.text == '100' || _wageController.text == '150' || _wageController.text.isEmpty) {
              _wageController.text = rank == WorkerRank.maalem ? '150' : '100';
            }
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryIndigo : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.tajawal(fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600, color: isSelected ? Colors.white : _sub),
          ),
        ),
      ),
    );
  }
}
