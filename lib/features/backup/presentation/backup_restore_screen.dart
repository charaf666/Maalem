import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:maalem/core/services/backup_service.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/features/recent_activity/data/recent_activity_provider.dart';

class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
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

  Future<void> _handleShare() async {
    setState(() { _isSharing = true; _message = null; });
    HapticFeedback.mediumImpact();
    try {
      await BackupService.shareBackup();
      await _loadBackupInfo();
      ref.read(recentActivityProvider.notifier).addLog(
        message: 'تم تصدير نسخة احتياطية من البيانات',
        icon: Icons.cloud_upload_rounded,
        color: AppColors.primaryIndigo,
      );
      _setMessage('✅ الملف جاهز! احفظه في أي مكان تريد (WhatsApp، Drive...)');
    } catch (e) {
      _setMessage('$e', isError: true);
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _handleRestore() async {
    final confirmed = await _showConfirmDialog();
    if (!confirmed) return;
    setState(() { _isRestoring = true; _message = null; });
    try {
      final ok = await BackupService.restoreFromFile();
      if (ok) {
        ref.read(recentActivityProvider.notifier).addLog(
          message: 'تم استرجاع البيانات من نسخة احتياطية',
          icon: Icons.cloud_download_rounded,
          color: AppColors.primaryIndigo,
        );
        _setMessage('✅ تم الاسترجاع بنجاح!');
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
        title: Text('تأكيد الاسترجاع', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
        content: Text('سيتم استبدال البيانات الحالية. هذا الإجراء لا يمكن التراجع عنه.', style: GoogleFonts.tajawal()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: GoogleFonts.tajawal(color: Colors.grey))),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryIndigo, foregroundColor: Colors.white),
            child: Text('استرجاع الآن', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final backupExists = _backupInfo['exists'] == true;
    final lastModified = _backupInfo['lastModified'] as DateTime?;
    final lastModStr = lastModified != null ? DateFormat('dd/MM/yyyy — HH:mm', 'ar').format(lastModified) : '--';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('النسخ الاحتياطي', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Info Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Icon(Icons.cloud_done_rounded, color: backupExists ? AppColors.primaryIndigo : Colors.grey[300], size: 64),
                const SizedBox(height: 16),
                Text(
                  backupExists ? 'بياناتك محمية' : 'لا توجد نسخة احتياطية',
                  style: GoogleFonts.tajawal(fontSize: 18, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B)),
                ),
                const SizedBox(height: 8),
                Text(
                  'آخر تحديث تلقائي: $lastModStr',
                  style: GoogleFonts.tajawal(fontSize: 12, color: const Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          _buildActionButton(
            title: 'مشاركة نسخة احتياطية',
            subtitle: 'ارسل ملفك لـ WhatsApp أو Drive للضمان',
            icon: Icons.share_rounded,
            isLoading: _isSharing,
            onTap: _handleShare,
          ),
          const SizedBox(height: 16),
          _buildActionButton(
            title: 'استرجاع من ملف',
            subtitle: 'استرجاع بياناتك في حالة تغيير الهاتف',
            icon: Icons.restore_rounded,
            isLoading: _isRestoring,
            onTap: _handleRestore,
          ),
          
          if (_message != null) ...[
            const SizedBox(height: 24),
            Text(
              _message!,
              textAlign: TextAlign.center,
              style: GoogleFonts.tajawal(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _messageIsError ? Colors.red : AppColors.primaryIndigo,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isLoading,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.primaryIndigo.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12)),
              child: isLoading 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryIndigo))
                : const Icon(Icons.cloud_upload_rounded, color: AppColors.primaryIndigo, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
                Text(subtitle, style: GoogleFonts.tajawal(fontSize: 11, color: const Color(0xFF64748B))),
              ]),
            ),
            const Icon(Icons.chevron_left_rounded, color: Color(0xFFCBD5E1)),
          ],
        ),
      ),
    );
  }
}
