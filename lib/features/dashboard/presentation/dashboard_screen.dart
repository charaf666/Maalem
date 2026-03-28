import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/core/widgets/main_scaffold.dart';
import 'package:maalem/core/tutorial/tutorial_tooltip.dart';
import 'package:maalem/features/chantiers/presentation/chantiers_screen.dart';
import 'package:maalem/features/workers/presentation/workers_screen.dart';
import 'package:showcaseview/showcaseview.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _triggerTutorial());
  }

  Future<void> _triggerTutorial() async {
    final prefs = ref.read(prefsProvider);
    final done = prefs.getBool('full_tutorial_done_v3') ?? false;
    
    if (!done) {
      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) {
        ShowCaseWidget.of(context).startShowCase([
          TutorialKeys.dashPayday,
          TutorialKeys.dashStats,
          TutorialKeys.dashAddWorker,
          TutorialKeys.dashAddWorkshop,
          TutorialKeys.navHome,
          TutorialKeys.navChantiers,
          TutorialKeys.navAttendance,
          TutorialKeys.navWorkers,
          TutorialKeys.navReports,
        ]);
        await prefs.setBool('full_tutorial_done_v3', true);
      }
    }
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
                      Showcase.withWidget(
                        key: TutorialKeys.dashPayday,
                        width: 310, height: 200,
                        container: buildTutorialTooltip(context,
                          'العدّ التنازلي للسداد',
                          'يعرض عدد الأيام المتبقية حتى موعد دفع أجور العمال.\nراقب هذا الرقم لتجهيز حساباتك في الوقت المناسب.',
                        ),
                        child: _PaydayBanner(daysLeft: countdown),
                      ),
                      const SizedBox(height: 32),
                      Text('النشاط الحالي', style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w900, color: DashboardScreen._ink)),
                      const SizedBox(height: 14),
                      Showcase.withWidget(
                        key: TutorialKeys.dashStats,
                        width: 310, height: 200,
                        container: buildTutorialTooltip(context,
                          'إحصائيات نشاطك',
                          'نظرة سريعة على عدد الورشات النشطة وعدد العمال المسجلين.\nتُحدَّث تلقائياً عند كل تغيير.',
                        ),
                        child: _KPIRow(activeCount: activeWorkshopsCount, workersCount: totalWorkersCount),
                      ),
                      const SizedBox(height: 32),
                      Text('وصول سريع', style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w900, color: DashboardScreen._ink)),
                      const SizedBox(height: 14),
                      Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Showcase.withWidget(
                                  key: TutorialKeys.dashAddWorker,
                                  width: 310, height: 200,
                                  container: buildTutorialTooltip(context,
                                    'إضافة عامل جديد',
                                    'اضغط هنا لتسجيل عامل جديد.\nأدخل اسمه ورقم هاتفه ونوع عمله وأجرته اليومية.',
                                  ),
                                  child: _ShortcutTile(
                                    icon: Icons.person_add_alt_1_rounded, label: 'إضافة عامل', color: const Color(0xFF4361EE),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, useRootNavigator: true, builder: (_) => const AddWorkerSheet());
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Showcase.withWidget(
                                  key: TutorialKeys.dashAddWorkshop,
                                  width: 310, height: 200,
                                  container: buildTutorialTooltip(context,
                                    'إضافة ورشة عمل',
                                    'اضغط هنا لإنشاء ورشة جديدة.\nأدخل اسم المشروع وموقعه وابدأ بربط العمال بها.',
                                  ),
                                  child: _ShortcutTile(
                                    icon: Icons.domain_add_rounded, label: 'إضافة ورشة', color: const Color(0xFF7C3AED),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, useRootNavigator: true, builder: (_) => const AddWorkshopSheet());
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _ShortcutTile(icon: Icons.bar_chart_rounded, label: 'التقارير المالية', color: const Color(0xFF10B981), onTap: () { HapticFeedback.selectionClick(); context.go('/reports'); }),
                              const SizedBox(width: 14),
                              _ShortcutTile(icon: Icons.calendar_month_rounded, label: 'تسجيل الحضور', color: const Color(0xFFF59E0B), onTap: () { HapticFeedback.selectionClick(); context.go('/tracking'); }),
                            ],
                          ),
                        ],
                      ),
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
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'صباح الخير' : 'مساء الخير';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(greeting, style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w600, color: DashboardScreen._sub)),
            const SizedBox(height: 2),
            Text('أهلاً يا معلم', style: GoogleFonts.tajawal(fontSize: 28, fontWeight: FontWeight.w900, color: DashboardScreen._ink, height: 1.2)),
            const SizedBox(height: 4),
            Text('إليك نظرة سريعة على ورشاتك اليوم', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w500, color: DashboardScreen._sub)),
          ]),
        ),
        const SizedBox(width: 16),
        Container(width: 48, height: 48, decoration: BoxDecoration(color: AppColors.primaryIndigo, borderRadius: BorderRadius.circular(16)),
          child: Center(child: Text('م', style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)))),
      ],
    );
  }
}

class _PaydayBanner extends StatelessWidget {
  final int daysLeft;
  const _PaydayBanner({required this.daysLeft});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.primaryIndigo, borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        Container(width: 56, height: 56, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 3)),
          child: Center(child: Text('$daysLeft', style: GoogleFonts.tajawal(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white, height: 1)))),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('يوم على موعد السداد', style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 2),
          Text('تأكد من تجهيز الحسابات قبل نهاية الأسبوع', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.55))),
        ])),
        const SizedBox(width: 8),
        Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.event_rounded, color: Colors.white, size: 18)),
      ]),
    );
  }
}

class _KPIRow extends StatelessWidget {
  final int activeCount;
  final int workersCount;
  const _KPIRow({required this.activeCount, required this.workersCount});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: DashboardScreen._line)),
      child: IntrinsicHeight(child: Row(children: [
        _KPIItem(value: '$activeCount', label: 'ورشات نشطة', icon: Icons.handyman_rounded, color: const Color(0xFF4361EE)),
        VerticalDivider(color: DashboardScreen._line, width: 1, thickness: 1, indent: 4, endIndent: 4),
        _KPIItem(value: '$workersCount', label: 'عمال مسجلون', icon: Icons.groups_rounded, color: const Color(0xFF10B981)),
        VerticalDivider(color: DashboardScreen._line, width: 1, thickness: 1, indent: 4, endIndent: 4),
        _KPIItem(value: '7', label: 'مهام معلقة', icon: Icons.checklist_rounded, color: const Color(0xFFF59E0B)),
      ])),
    );
  }
}

class _KPIItem extends StatelessWidget {
  final String value; final String label; final IconData icon; final Color color;
  const _KPIItem({required this.value, required this.label, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) {
    return Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 18)),
      const SizedBox(height: 10),
      Text(value, style: GoogleFonts.tajawal(fontSize: 24, fontWeight: FontWeight.w900, color: DashboardScreen._ink, height: 1)),
      const SizedBox(height: 2),
      Text(label, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600, color: DashboardScreen._sub)),
    ]));
  }
}

class _ShortcutTile extends StatelessWidget {
  final IconData icon; final String label; final Color color; final VoidCallback onTap;
  const _ShortcutTile({required this.icon, required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Expanded(child: Material(color: Colors.white, borderRadius: BorderRadius.circular(18),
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
    ));
  }
}
