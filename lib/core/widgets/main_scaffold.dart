import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maalem/core/router/app_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maalem/core/providers/app_providers.dart';
import 'package:maalem/core/widgets/app_drawer.dart';
const _sub = Color(0xFF6E7191);

final mainScaffoldKey = GlobalKey<ScaffoldState>();

class MainScaffold extends ConsumerStatefulWidget {
  final Widget child;
  const MainScaffold({super.key, required this.child});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  int _currentIndex = 0;
  bool _isDrawerOpen = false;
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
      key: mainScaffoldKey,
      extendBody: false,
      onDrawerChanged: (isOpen) => setState(() => _isDrawerOpen = isOpen),
      drawer: const AppDrawer(),
      body: Stack(
        children: [
          widget.child,
          if (_isDrawerOpen)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                child: Container(color: Colors.black.withValues(alpha: 0.1)),
              ),
            ),
        ],
      ),
      bottomNavigationBar: isVisible 
        ? AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            margin: EdgeInsets.fromLTRB(
              20, 0, 20,
              MediaQuery.of(context).padding.bottom > 0
                  ? MediaQuery.of(context).padding.bottom + 8
                  : 24,
            ),
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(color: AppColors.textPrimary.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, 8)),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _FloatingNavItem(icon: Icons.grid_view_rounded, label: 'الرئيسية', isSelected: _currentIndex == 0, onTap: () => _onTap(0)),
                  _FloatingNavItem(icon: Icons.business_center_rounded, label: 'الورشات', isSelected: _currentIndex == 1, onTap: () => _onTap(1)),
                  _FloatingNavItem(icon: Icons.fact_check_rounded, label: 'الحضور', isSelected: _currentIndex == 2, onTap: () => _onTap(2)),
                  _FloatingNavItem(icon: Icons.groups_rounded, label: 'العمال', isSelected: _currentIndex == 3, onTap: () => _onTap(3)),
                  _FloatingNavItem(icon: Icons.analytics_rounded, label: 'التقارير', isSelected: _currentIndex == 4, onTap: () => _onTap(4)),
                ],
              ),
            ),
          )
        : const SizedBox.shrink(),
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
