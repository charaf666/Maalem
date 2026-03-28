import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final PageController _controller = PageController();
  int _currentPage = 0;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;


  final List<_OnboardingStep> _steps = [
    _OnboardingStep(
      icon: Icons.handshake_rounded,
      title: 'مرحباً بك في معلم برو',
      description: 'تطبيقك الاحترافي لإدارة العمال والمشاريع.\nسنقوم بجولة سريعة لنعرّفك على أقسام التطبيق.',
      gradient: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      iconBg: Color(0xFF6366F1),
    ),
    _OnboardingStep(
      icon: Icons.business_center_rounded,
      title: 'إدارة الورشات',
      description: 'أضف مشاريعك وورشات العمل الحالية.\nحدد موقع كل ورشة وتابع حالتها (نشطة، متوقفة، منتهية).',
      gradient: [Color(0xFF7C3AED), Color(0xFFA78BFA)],
      iconBg: Color(0xFF7C3AED),
    ),
    _OnboardingStep(
      icon: Icons.groups_rounded,
      title: 'تسجيل العمال',
      description: 'سجّل بيانات كل عامل: الاسم، رقم الهاتف، ونوع العمل.\nحدد أجرته اليومية وسيتكفل التطبيق بحساب مستحقاته.',
      gradient: [Color(0xFF4361EE), Color(0xFF6B8AFF)],
      iconBg: Color(0xFF4361EE),
    ),
    _OnboardingStep(
      icon: Icons.fact_check_rounded,
      title: 'تسجيل الحضور اليومي',
      description: 'سجّل حضور وغياب العمال يومياً بضغطة واحدة.\nأضف التسبيقات المالية لكل عامل مع تتبع دقيق.',
      gradient: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
      iconBg: Color(0xFFF59E0B),
    ),
    _OnboardingStep(
      icon: Icons.account_balance_wallet_rounded,
      title: 'كشف الأجور الأسبوعي',
      description: 'راجع جدول الأجور الأسبوعي لكل عامل.\nيتم احتساب: أيام العمل × الأجر اليومي − التسبيقات = صافي المستحقات.',
      gradient: [Color(0xFF10B981), Color(0xFF34D399)],
      iconBg: Color(0xFF10B981),
    ),
    _OnboardingStep(
      icon: Icons.analytics_rounded,
      title: 'التقارير المالية',
      description: 'استعرض ملخصات مالية شاملة عن مصاريف كل ورشة.\nتابع إجمالي الأجور، التسبيقات، والأرباح بوضوح تام.',
      gradient: [Color(0xFFEC4899), Color(0xFFF472B6)],
      iconBg: Color(0xFFEC4899),
    ),
    _OnboardingStep(
      icon: Icons.rocket_launch_rounded,
      title: 'أنت جاهز الآن!',
      description: 'ابدأ بإضافة ورشة عمل وتسجيل عمالك.\nتطبيق معلم برو سيتولى الباقي بدقة واحترافية.',
      gradient: [Color(0xFF6366F1), Color(0xFF10B981)],
      iconBg: Color(0xFF6366F1),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(duration: const Duration(milliseconds: 600), vsync: this);
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);
    _fadeController.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _nextPage() {
    HapticFeedback.lightImpact();
    if (_currentPage < _steps.length - 1) {
      _controller.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    } else {
      _completeOnboarding();
    }
  }

  void _completeOnboarding() async {
    HapticFeedback.mediumImpact();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: FadeTransition(
          opacity: _fadeAnimation,
          child: Stack(
            children: [
              // ── Background Gradient ──
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _steps[_currentPage].gradient,
                  ),
                ),
              ),

              // ── Page Content ──
              SafeArea(
                child: Column(
                  children: [
                    // ── Top Bar: Skip + Step Counter ──
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Step counter
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${_currentPage + 1} / ${_steps.length}',
                              style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ),
                          // Skip button
                          if (_currentPage < _steps.length - 1)
                            GestureDetector(
                              onTap: _completeOnboarding,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text('تخطي', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // ── PageView ──
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        onPageChanged: (index) => setState(() => _currentPage = index),
                        itemCount: _steps.length,
                        itemBuilder: (context, index) {
                          final step = _steps[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Spacer(flex: 2),

                                // ── Icon Circle ──
                                Container(
                                  width: 130,
                                  height: 130,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.15),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 2),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 30, offset: const Offset(0, 10)),
                                    ],
                                  ),
                                  child: Center(
                                    child: Container(
                                      width: 90,
                                      height: 90,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white.withValues(alpha: 0.25),
                                      ),
                                      child: Icon(step.icon, size: 44, color: Colors.white),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 48),

                                // ── Title ──
                                Text(
                                  step.title,
                                  style: GoogleFonts.tajawal(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white, height: 1.3),
                                  textAlign: TextAlign.center,
                                ),

                                const SizedBox(height: 20),

                                // ── Description Card ──
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                                  ),
                                  child: Text(
                                    step.description,
                                    style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.9), height: 1.8),
                                    textAlign: TextAlign.center,
                                  ),
                                ),

                                const Spacer(flex: 3),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    // ── Bottom: Dots + Next Button ──
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
                      child: Column(
                        children: [
                          // ── Page Dots ──
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_steps.length, (index) {
                              final isActive = index == _currentPage;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: isActive ? 28 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              );
                            }),
                          ),

                          const SizedBox(height: 28),

                          // ── Next / Start Button ──
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _nextPage,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: _steps[_currentPage].iconBg,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _currentPage == _steps.length - 1 ? 'ابدأ الآن' : 'التالي',
                                    style: GoogleFonts.tajawal(fontSize: 17, fontWeight: FontWeight.w900),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    _currentPage == _steps.length - 1 ? Icons.rocket_launch_rounded : Icons.arrow_back_rounded,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingStep {
  final IconData icon;
  final String title;
  final String description;
  final List<Color> gradient;
  final Color iconBg;

  const _OnboardingStep({
    required this.icon,
    required this.title,
    required this.description,
    required this.gradient,
    required this.iconBg,
  });
}
