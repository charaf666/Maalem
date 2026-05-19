import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:maalem/features/profile/data/profile_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Brand Colors ────────────────────────────────────────────────────────────
const _indigo     = Color(0xFF1E1B4B); // Same premium dark navy as the weekly settlement card
const _indigoSoft = Color(0xFFEAEAFA);
const _green      = Color(0xFF10B981);
const _ink        = Color(0xFF14142B);
const _sub        = Color(0xFF6E7191);
const _bg         = Color(0xFFF6F7FB);
const _white      = Colors.white;

class OnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  late AnimationController _slideCtrl;
  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;

  final TextEditingController nameC     = TextEditingController();
  final TextEditingController workshopC = TextEditingController();
  String? _imagePath;

  static const int _infoPages  = 4;
  static const int _totalPages = _infoPages + 1;

  final List<_Slide> _slides = const [
    _Slide(
      imagePath: 'assets/images/onboarding_welcome.png',
      title: 'أهلاً بك في معلم برو',
      body: 'نظام إداري متكامل مصمم خصيصاً لشركات ومقاولات الصباغة الحديثة لتتبع المشاريع والعمال بدقة.',
    ),
    _Slide(
      imagePath: 'assets/images/onboarding_workshops.png',
      title: 'إدارة ورشات الصباغة',
      body: 'تابع تكاليف المواد، أجور الصباغين، والمقبوضات المالية لكل مشروع في مكان واحد.',
    ),
    _Slide(
      imagePath: 'assets/images/onboarding_workers.png',
      title: 'حساب أجور الصباغين',
      body: 'سجّل حضور وغياب الكوادر يومياً، وتابع تسبيقاتهم المالية بيسر وسهولة.',
    ),
    _Slide(
      imagePath: 'assets/images/onboarding_finance.png',
      title: 'التقارير المالية والربحية',
      body: 'راجع كشف الحساب الأسبوعي لكل صباغ وصافي الأرباح لورشاتك بدون معادلات معقدة.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 550));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.02), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutQuart));
    _fadeAnim = CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOut);
    _slideCtrl.forward();
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    _pageController.dispose();
    nameC.dispose();
    workshopC.dispose();
    super.dispose();
  }

  void _animateIn() {
    _slideCtrl.reset();
    _slideCtrl.forward();
  }

  void _next() {
    HapticFeedback.lightImpact();
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutQuart,
      );
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    final name     = nameC.text.trim();
    final workshop = workshopC.text.trim();
    if (name.isNotEmpty || workshop.isNotEmpty || _imagePath != null) {
      await ref.read(profileProvider.notifier).updateProfile(
        name: name.isNotEmpty ? name : null,
        workshopName: workshop.isNotEmpty ? workshop : null,
        imagePath: _imagePath,
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
    widget.onComplete();
  }

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final cropped = await ImageCropper().cropImage(
      sourcePath: file.path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'قص الصورة',
          toolbarColor: _indigo,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
        ),
        IOSUiSettings(title: 'قص الصورة', aspectRatioLockEnabled: true),
      ],
    );
    if (cropped != null) setState(() => _imagePath = cropped.path);
  }

  @override
  Widget build(BuildContext context) {
    final isLast     = _currentPage == _totalPages - 1;
    final hasProfile = nameC.text.trim().isNotEmpty ||
        workshopC.text.trim().isNotEmpty ||
        _imagePath != null;
    final btnColor = isLast ? _green : _indigo;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _white,
        body: SafeArea(
          child: Column(
            children: [
              // ── Top bar ──────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Row(
                  children: [
                    // App name pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _indigoSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'معلم برو',
                        style: GoogleFonts.tajawal(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: _indigo,
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Skip (Always visible, finishes if on the last page)
                    TextButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        if (isLast) {
                          _finish();
                        } else {
                          _pageController.animateToPage(
                            _totalPages - 1,
                            duration: const Duration(milliseconds: 550),
                            curve: Curves.easeOutQuart,
                          );
                        }
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: _sub,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      ),
                      child: Text('تخطي', style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),

              // ── Progress dots ─────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Row(
                  children: List.generate(_totalPages, (i) {
                    final active = i == _currentPage;
                    final done   = i < _currentPage;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.only(left: 6),
                      width: active ? 28 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: active
                            ? _indigo
                            : done
                                ? _indigo.withValues(alpha: 0.3)
                                : const Color(0xFFE8E8F0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
              ),

              // ── Pages ────────────────────────────────────────────────────
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  physics: const ClampingScrollPhysics(),
                  onPageChanged: (i) {
                    setState(() => _currentPage = i);
                    _animateIn();
                  },
                  itemCount: _totalPages,
                  itemBuilder: (_, i) => i == _infoPages
                      ? _buildProfilePage(hasProfile)
                      : _buildInfoPage(i),
                ),
              ),

              // ── Action button ─────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      color: btnColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: btnColor.withValues(alpha: 0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _next,
                        borderRadius: BorderRadius.circular(16),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isLast
                                    ? (hasProfile ? 'حفظ والبدء' : 'البدء الآن')
                                    : (_currentPage == _infoPages - 1 ? 'إعداد الحساب' : 'التالي'),
                                style: GoogleFonts.tajawal(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              if (!isLast) ...[
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Colors.white),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Info page ─────────────────────────────────────────────────────────────
  Widget _buildInfoPage(int index) {
    final s = _slides[index];
    return SlideTransition(
      position: _slideAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Big Image illustration
              Container(
                width: double.infinity,
                height: 250,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    s.imagePath,
                    fit: BoxFit.cover,
                  ),
                ),
              ),

              const SizedBox(height: 36),

              // Title
              Text(
                s.title,
                style: GoogleFonts.tajawal(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: _ink,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 14),

              // Body
              Text(
                s.body,
                style: GoogleFonts.tajawal(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: _sub,
                  height: 1.75,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Profile setup page ────────────────────────────────────────────────────
  Widget _buildProfilePage(bool hasProfile) {
    return SlideTransition(
      position: _slideAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              Text(
                'إعداد الملف الشخصي',
                style: GoogleFonts.tajawal(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'أدخل اسمك أو لقبك واسم مقاولتك لتخصيص الحسابات والتقارير.',
                style: GoogleFonts.tajawal(fontSize: 14, color: _sub, height: 1.5),
              ),

              const SizedBox(height: 28),

              // Avatar picker
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    alignment: Alignment.bottomLeft,
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: _indigoSoft,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _imagePath != null ? _indigo : const Color(0xFFE2E8F0),
                            width: 2.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(50),
                          child: _imagePath != null
                              ? Image.file(File(_imagePath!), fit: BoxFit.cover)
                              : const Icon(Icons.person_outline_rounded, size: 48, color: _indigo),
                        ),
                      ),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: _indigo,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 6),
              Center(
                child: Text(
                  _imagePath != null ? 'تغيير الصورة' : 'إضافة صورة شخصية',
                  style: GoogleFonts.tajawal(fontSize: 12, color: _sub),
                ),
              ),

              const SizedBox(height: 28),

              // Name field
              _buildField(
                controller: nameC,
                label: 'اسمك أو لقبك',
                hint: 'مثال: المعلم محمد',
                icon: Icons.person_rounded,
              ),

              const SizedBox(height: 16),

              // Workshop field
              _buildField(
                controller: workshopC,
                label: 'اسم مقاولة الصباغة (اختياري)',
                hint: 'مثال: مقاولة الألوان الراقية',
                icon: Icons.business_rounded,
              ),

              const SizedBox(height: 16),

              // Reassurance Privacy Badge
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user_rounded, color: Color(0xFF059669), size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'معلوماتك آمنة تماماً ومحفوظة فالهاتف. لا نشاركها مع أحد.',
                        style: GoogleFonts.tajawal(
                          fontSize: 11,
                          color: const Color(0xFF047857),
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w800, color: _ink),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: (_) => setState(() {}),
          style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, color: _ink),
          cursorColor: _indigo,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.tajawal(color: _sub.withValues(alpha: 0.5), fontSize: 13),
            prefixIcon: Icon(icon, size: 20, color: _sub),
            filled: true,
            fillColor: _bg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _indigo, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Data Model ─────────────────────────────────────────────────────────────

class _Slide {
  final String imagePath;
  final String title;
  final String body;

  const _Slide({
    required this.imagePath,
    required this.title,
    required this.body,
  });
}
