import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maalem/core/router/app_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:maalem/core/tutorial/tutorial_tooltip.dart';

const _sub = Color(0xFF6E7191);

// ── Global Tutorial Keys ──
class TutorialKeys {
  // Nav bar
  static final navHome = GlobalKey();
  static final navChantiers = GlobalKey();
  static final navAttendance = GlobalKey();
  static final navWorkers = GlobalKey();
  static final navReports = GlobalKey();
  // Dashboard
  static final dashPayday = GlobalKey();
  static final dashStats = GlobalKey();
  static final dashAddWorker = GlobalKey();
  static final dashAddWorkshop = GlobalKey();
  // Tracking screen
  static final trackWallet = GlobalKey();
  static final trackDate = GlobalKey();
  static final trackStatsRow = GlobalKey();
  static final trackBulkAction = GlobalKey();
}

class MainScaffold extends ConsumerStatefulWidget {
  final Widget child;
  const MainScaffold({super.key, required this.child});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  int _currentIndex = 0;
  static const _routes = ['/', '/chantiers', '/tracking', '/workers', '/reports'];

  void _onTap(int index) {
    if (_currentIndex != index) {
      HapticFeedback.selectionClick();
      final navigator = shellNavigatorKey.currentState;
      if (navigator != null) {
        while (navigator.canPop()) {
          navigator.pop();
        }
      }
      setState(() => _currentIndex = index);
      context.go(_routes[index]);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = GoRouterState.of(context);
    final location = state.uri.path;
    
    int newIndex = _routes.indexWhere((r) => location == r);
    if (newIndex == -1) {
      if (location.startsWith('/chantiers') || location.startsWith('/chantier')) {
        newIndex = 1;
      } else if (location.startsWith('/tracking')) {
        newIndex = 2;
      } else if (location.startsWith('/workers')) {
        newIndex = 3;
      } else if (location.startsWith('/reports')) {
        newIndex = 4;
      } else {
        newIndex = 0;
      }
    }
    
    if (newIndex != -1 && newIndex != _currentIndex) {
      setState(() => _currentIndex = newIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVisible = ref.watch(bottomNavVisibleProvider);

    return Scaffold(
      extendBody: true,
      body: widget.child,
      bottomNavigationBar: isVisible 
        ? AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, 8)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _navShowcase(context, TutorialKeys.navHome, Icons.grid_view_rounded, 'الرئيسية', 0,
                        'الصفحة الرئيسية', 'تعرض لك نظرة شاملة على نشاطك اليومي، عدد ورشاتك النشطة، وموعد السداد القادم.'),
                      _navShowcase(context, TutorialKeys.navChantiers, Icons.business_center_rounded, 'الورشات', 1,
                        'إدارة الورشات', 'أضف ورشات العمل الحالية وتابع حالة كل ورشة وعدد عمالها.'),
                      _navShowcase(context, TutorialKeys.navAttendance, Icons.fact_check_rounded, 'الحضور', 2,
                        'تسجيل الحضور', 'سجّل حضور وغياب العمال يومياً. أضف التسبيقات المالية واطّلع على كشف الأجور الأسبوعي.'),
                      _navShowcase(context, TutorialKeys.navWorkers, Icons.groups_rounded, 'العمال', 3,
                        'قائمة العمال', 'أضف بيانات كل عامل: اسمه، رقمه، نوع عمله وأجرته اليومية.'),
                      _navShowcase(context, TutorialKeys.navReports, Icons.analytics_rounded, 'التقارير', 4,
                        'التقارير المالية', 'راجع ملخصات مالية مفصلة عن مصاريف الأجور والتسبيقات لكل ورشة.', isLast: true),
                    ],
                  ),
                ),
              ),
            ),
          )
        : const SizedBox.shrink(),
    );
  }

  Widget _navShowcase(BuildContext showcaseCtx, GlobalKey key, IconData icon, String label, int index, String title, String desc, {bool isLast = false}) {
    return Showcase.withWidget(
      key: key,
      width: 310,
      height: 200,
      container: buildTutorialTooltip(showcaseCtx, title, desc, isLast: isLast),
      child: _FloatingNavItem(
        icon: icon,
        label: label,
        isSelected: _currentIndex == index,
        onTap: () => _onTap(index),
      ),
    );
  }
}

class _FloatingNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FloatingNavItem({required this.icon, required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(horizontal: isSelected ? 16 : 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryIndigo : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: isSelected ? Colors.white : _sub),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(label, style: GoogleFonts.tajawal(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
            ],
          ],
        ),
      ),
    );
  }
}
