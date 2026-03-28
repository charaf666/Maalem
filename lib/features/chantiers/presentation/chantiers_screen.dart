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

class ChantiersScreen extends ConsumerWidget {
  const ChantiersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                  Material(
                    color: AppColors.primaryIndigo,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: () => _showAddWorkshopSheet(context, ref),
                      borderRadius: BorderRadius.circular(14),
                      child: const SizedBox(
                        width: 48, height: 48,
                        child: Icon(Icons.add_rounded, color: Colors.white, size: 24),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Workshops List ──
            Expanded(
              child: workshopsAsync.when(
                data: (workshops) => workshops.isEmpty
                    ? _buildEmptyState(context, ref)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
                        itemCount: workshops.length,
                        itemBuilder: (context, index) => _WorkshopCard(workshop: workshops[index]),
                      ),
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo)),
                error: (e, s) => Center(child: Text('خطأ: $e')),
              ),
            ),
          ],
        ),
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
            child: const Icon(Icons.business_center_rounded, size: 36, color: _sub),
          ),
          const SizedBox(height: 20),
          Text('لا توجد ورشات بعد', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: _ink)),
          const SizedBox(height: 6),
          Text('ابدأ بإضافة أول ورشة عمل', style: GoogleFonts.tajawal(fontSize: 13, color: _sub)),
          const SizedBox(height: 24),
          Material(
            color: AppColors.primaryIndigo,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => _showAddWorkshopSheet(context, ref),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Text('إضافة ورشة عمل', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 14)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddWorkshopSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true, // Cover the floating dock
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
    final workersAsync = ref.watch(workshopWorkersProvider(workshop.id));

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
                  // Workers count
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.groups_rounded, size: 16, color: _sub),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workersAsync.when(data: (w) => '${w.length}', loading: () => '...', error: (e, s) => '0'),
                        style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w900, color: _ink),
                      ),
                      Text('عامل مسجّل', style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w600, color: _sub)),
                    ],
                  ),

                  const SizedBox(width: 28),

                  // Status
                  Container(
                    width: 32, height: 32,
                    decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.timeline_rounded, size: 16, color: _sub),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('متواصل', style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w900, color: _ink)),
                      Text('الحالة', style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w600, color: _sub)),
                    ],
                  ),

                  const Spacer(),

                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _sub.withValues(alpha: 0.5)),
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
        if (value == 'edit') {
          _showEditWorkshopSheet(context, ref);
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
