import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/features/recent_activity/data/recent_activity_provider.dart';
import 'package:maalem/core/providers/app_providers.dart';

class RecentActivityWidget extends ConsumerWidget {
  const RecentActivityWidget({super.key});

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays == 1) return 'أمس';
    return 'منذ ${diff.inDays} أيام';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(recentActivityProvider);

    if (logs.isEmpty) {
      return const SizedBox.shrink();
    }

    final displayedLogs = logs.take(3).toList();
    final hasMore = logs.length > 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('النشاطات الأخيرة 🕒', style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
            if (hasMore)
              TextButton(
                onPressed: () => _showAllLogs(context, ref, logs),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text('إظهار الكل', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primaryIndigo)),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFEFF0F6)),
          ),
          child: Column(
            children: displayedLogs.map((log) => _buildLogItem(log, isLast: log == displayedLogs.last)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildLogItem(dynamic log, {required bool isLast}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFEFF0F6))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: log.color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(log.icon, color: log.color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              log.message,
              style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _timeAgo(log.timestamp),
            style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  void _showAllLogs(BuildContext context, WidgetRef ref, List<dynamic> logs) {
    // Hide bottom nav bar
    ref.read(bottomNavVisibleProvider.notifier).state = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('كافة النشاطات', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                  Consumer(builder: (context, ref, _) => IconButton(
                    onPressed: () {
                      ref.read(recentActivityProvider.notifier).clearLogs();
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.danger),
                  )),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                itemCount: logs.length,
                itemBuilder: (context, index) {
                  final log = logs[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFEFF0F6)),
                    ),
                    child: _buildLogItem(log, isLast: true),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ).then((_) {
      // Show bottom nav bar again
      ref.read(bottomNavVisibleProvider.notifier).state = true;
    });
  }
}
