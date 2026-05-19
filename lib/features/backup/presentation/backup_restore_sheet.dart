import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:maalem/core/services/backup_service.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/features/recent_activity/data/recent_activity_provider.dart';

// ─── Design constants ──────────────────────────────────────────────────────────
const _kGreen  = Color(0xFF10B981);
const _kBlue   = Color(0xFF4361EE);
const _kOrange = Color(0xFFF59E0B);
const _kRed    = Color(0xFFEF4444);
const _kInk    = Color(0xFF0D0F1A);
const _kSub    = Color(0xFF8890A6);
const _kLine   = Color(0xFFE8EAF0);
const _kBg     = Color(0xFFF6F7FB);

class BackupRestoreSheet extends ConsumerStatefulWidget {
  const BackupRestoreSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (_) => const BackupRestoreSheet(),
    );
  }

  @override
  ConsumerState<BackupRestoreSheet> createState() => _BackupRestoreSheetState();
}

class _BackupRestoreSheetState extends ConsumerState<BackupRestoreSheet> {
  bool _isSharing = false;
  bool _isRestoring = false;
  String? _message;
  bool _messageIsError = false;
  Map<String, dynamic> _backupInfo = {'exists': false};

  @override
  void initState() {
    super.initState();
    _loadBackupInfo();
  }

  Future<void> _loadBackupInfo() async {
    final info = await BackupService.getBackupInfo();
    if (mounted) setState(() => _backupInfo = info);
  }

  void _setMessage(String msg, {bool isError = false}) {
    setState(() {
      _message = msg;
      _messageIsError = isError;
    });
  }

  // ── Share the existing auto-backup file ──────────────────────────────────────
  Future<void> _handleShare() async {
    setState(() { _isSharing = true; _message = null; });
    HapticFeedback.mediumImpact();
    try {
      await BackupService.shareBackup();
      await _loadBackupInfo();
      
      // Log Activity
      ref.read(recentActivityProvider.notifier).addLog(
        message: 'تم تصدير نسخة احتياطية من البيانات',
        icon: Icons.cloud_upload_rounded,
        color: _kGreen,
      );

      _setMessage('✅ الملف جاهز! احفظه في أي مكان تريد (WhatsApp، Google Drive، بريد...)');
    } catch (e) {
      _setMessage('$e', isError: true);
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  // ── Restore from a picked file ────────────────────────────────────────────────
  Future<void> _handleRestore() async {
    final confirmed = await _showConfirmDialog();
    if (!confirmed) return;

    setState(() { _isRestoring = true; _message = null; });
    HapticFeedback.mediumImpact();
    try {
      final ok = await BackupService.restoreFromFile();
      if (ok) {
        HapticFeedback.heavyImpact();

        // Log Activity
        ref.read(recentActivityProvider.notifier).addLog(
          message: 'تم استرجاع البيانات من نسخة احتياطية',
          icon: Icons.cloud_download_rounded,
          color: _kBlue,
        );

        _setMessage('✅ تم الاسترجاع! أغلق التطبيق وأعد فتحه لرؤية البيانات المستعادة.');
      } else {
        _setMessage('لم يتم اختيار أي ملف.');
      }
    } catch (e) {
      _setMessage('$e', isError: true);
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<bool> _showConfirmDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: _kOrange.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: const Icon(Icons.warning_amber_rounded, color: _kOrange, size: 24),
          ),
          const SizedBox(width: 12),
          Text('تأكيد الاسترجاع', style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: _kInk)),
        ]),
        content: Text(
          'سيتم استبدال جميع البيانات الحالية بالبيانات الموجودة في الملف المختار.\n\nهذا الإجراء لا يمكن التراجع عنه.',
          style: GoogleFonts.tajawal(fontSize: 13, color: _kSub, height: 1.6),
        ),
        actions: [
          Row(children: [
            Expanded(child: TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: _kLine)),
              ),
              child: Text('إلغاء', style: GoogleFonts.tajawal(color: _kSub, fontWeight: FontWeight.w700)),
            )),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kOrange,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: Text('استرجاع الآن', style: GoogleFonts.tajawal(color: Colors.white, fontWeight: FontWeight.w900)),
            )),
          ]),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final backupExists  = _backupInfo['exists'] == true;
    final lastModified  = _backupInfo['lastModified'] as DateTime?;
    final sizeKB        = _backupInfo['sizeKB'] as String?;
    final lastModStr    = lastModified != null
        ? DateFormat('dd/MM/yyyy — HH:mm', 'ar').format(lastModified)
        : null;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      decoration: const BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Handle ────────────────────────────────────────────────────────────
          const SizedBox(height: 12),
          Center(child: Container(
            width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)),
          )),
          const SizedBox(height: 20),

          // ── Header ────────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0891B2), Color(0xFF06B6D4)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: const Color(0xFF0891B2).withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: const Icon(Icons.cloud_sync_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('النسخ الاحتياطي', style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w900, color: _kInk)),
                Text('ملف تلقائي واحد — دائماً محدَّث', style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w500, color: _kSub)),
              ]),
            ]),
          ),

          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Divider(color: _kLine, height: 1),
          ),
          const SizedBox(height: 20),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(children: [

                // ── Auto-backup status card ────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _kLine),
                  ),
                  child: Row(children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: backupExists
                            ? _kGreen.withValues(alpha: 0.10)
                            : _kOrange.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        backupExists ? Icons.check_circle_rounded : Icons.pending_rounded,
                        color: backupExists ? _kGreen : _kOrange,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        backupExists ? 'النسخة الاحتياطية جاهزة ✅' : 'لا توجد نسخة بعد',
                        style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w900, color: _kInk),
                      ),
                      if (backupExists && lastModStr != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          'آخر تحديث: $lastModStr',
                          style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: _kSub),
                        ),
                        Text(
                          'الحجم: $sizeKB KB',
                          style: GoogleFonts.tajawal(fontSize: 10, fontWeight: FontWeight.w500, color: _kSub),
                        ),
                      ] else ...[
                        const SizedBox(height: 3),
                        Text(
                          'ستُنشأ تلقائياً عند أول تغيير في البيانات',
                          style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w500, color: _kSub),
                        ),
                      ],
                    ])),
                    // Refresh button
                    IconButton(
                      onPressed: _loadBackupInfo,
                      icon: const Icon(Icons.refresh_rounded, color: _kSub, size: 20),
                    ),
                  ]),
                ),

                const SizedBox(height: 16),

                // ── How it works ──────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryIndigo.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primaryIndigo.withValues(alpha: 0.12)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.info_outline_rounded, color: AppColors.primaryIndigo, size: 16),
                      const SizedBox(width: 8),
                      Text('كيف يعمل النظام؟', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.primaryIndigo)),
                    ]),
                    const SizedBox(height: 10),
                    _InfoRow(icon: Icons.bolt_rounded, color: _kGreen, text: 'ملف واحد ثابت يتحدث أوتوماتيك مع كل تغيير'),
                    _InfoRow(icon: Icons.share_rounded, color: _kBlue, text: 'اضغط "مشاركة" لإرساله لـ WhatsApp أو Google Drive'),
                    _InfoRow(icon: Icons.restore_rounded, color: _kOrange, text: 'في التيليفون الجديد: اختر الملف واسترجع كل شيء'),
                  ]),
                ),

                const SizedBox(height: 20),

                // ── Action Buttons ─────────────────────────────────────────────
                Row(children: [
                  // Share backup
                  Expanded(child: _BigButton(
                    icon: Icons.share_rounded,
                    label: 'مشاركة النسخة',
                    color: _kGreen,
                    isLoading: _isSharing,
                    enabled: !_isSharing && !_isRestoring,
                    onTap: _handleShare,
                  )),
                  const SizedBox(width: 12),
                  // Restore
                  Expanded(child: _BigButton(
                    icon: Icons.restore_rounded,
                    label: 'استرجاع ملف',
                    color: _kBlue,
                    isLoading: _isRestoring,
                    enabled: !_isSharing && !_isRestoring,
                    onTap: _handleRestore,
                  )),
                ]),

                // ── Status message ─────────────────────────────────────────────
                if (_message != null) ...[
                  const SizedBox(height: 16),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _messageIsError
                          ? _kRed.withValues(alpha: 0.08)
                          : _kGreen.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _messageIsError
                            ? _kRed.withValues(alpha: 0.25)
                            : _kGreen.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(children: [
                      Icon(
                        _messageIsError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
                        color: _messageIsError ? _kRed : _kGreen,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(
                        _message!,
                        style: GoogleFonts.tajawal(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _messageIsError ? _kRed : _kGreen,
                          height: 1.4,
                        ),
                      )),
                    ]),
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Info row widget ──────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _InfoRow({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w600, color: _kSub, height: 1.4))),
    ]),
  );
}

// ─── Big action button ────────────────────────────────────────────────────────
class _BigButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isLoading;
  final bool enabled;
  final VoidCallback onTap;
  const _BigButton({required this.icon, required this.label, required this.color, required this.isLoading, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1.0 : 0.5,
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 5))],
          ),
          child: Center(child: isLoading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: Colors.white, size: 22),
                const SizedBox(height: 4),
                Text(label, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white)),
              ]),
          ),
        ),
      ),
    );
  }
}
