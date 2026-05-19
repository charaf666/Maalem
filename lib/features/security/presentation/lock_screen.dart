import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:maalem/features/security/data/security_provider.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _enteredCode = '';
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attemptBiometric();
    });
  }

  Future<void> _attemptBiometric() async {
    final state = ref.read(securityProvider).value;
    if (state == null || !state.isBiometricEnabled) return;

    setState(() => _isLoading = true);
    await ref.read(securityProvider.notifier).authenticateSession();
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyPassword(String code) async {
    setState(() { _isLoading = true; _error = null; });
    final isValid = await ref.read(securityProvider.notifier).verifyMasterPassword(code);
    
    if (isValid) {
      ref.read(securityProvider.notifier).authenticateWithMasterPassword();
    } else {
      if (mounted) {
        HapticFeedback.heavyImpact(); // Tactile heavy impact for error
        setState(() {
          _error = 'كود المرور غير صحيح';
          _isLoading = false;
          _enteredCode = '';
        });
      }
    }
  }

  void _onNumberPressed(int number) {
    if (_enteredCode.length >= 4) return;
    setState(() {
      _error = null;
      _enteredCode += number.toString();
    });
    HapticFeedback.lightImpact(); // Tactile click feedback for keypress

    if (_enteredCode.length == 4) {
      _verifyPassword(_enteredCode);
    }
  }

  void _onBackPressed() {
    if (_enteredCode.isEmpty) return;
    setState(() {
      _error = null;
      _enteredCode = _enteredCode.substring(0, _enteredCode.length - 1);
    });
    HapticFeedback.lightImpact();
  }

  Future<void> _showRecoveryDialog() async {
    setState(() => _isLoading = true);
    final question = await ref.read(securityProvider.notifier).getRecoveryQuestion();
    setState(() => _isLoading = false);

    if (!mounted) return;

    if (question == null) {
      showDialog(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('تعذر الاسترجاع', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: const Color(0xFF1E1B4B))),
            content: Text(
              'لم يتم إعداد سؤال أمان مسبقاً لهذا الحساب. لحماية بياناتك، ستحتاج لمسح بيانات التطبيق من إعدادات الهاتف لإعادة ضبط الكود.',
              style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, height: 1.4),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('حسناً', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: const Color(0xFF1E1B4B))),
              ),
            ],
          ),
        ),
      );
      return;
    }

    final cAns = TextEditingController();
    String? dialogError;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSt) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                const Icon(Icons.help_outline_rounded, color: Color(0xFF1E1B4B)),
                const SizedBox(width: 8),
                Text('سؤال أمان الاسترجاع', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, fontSize: 18, color: const Color(0xFF1E1B4B))),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'أجب على سؤال الأمان لإلغاء القفل وإعادة تعيين كود المرور:',
                    style: GoogleFonts.tajawal(fontSize: 13, color: const Color(0xFF6E7191), height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  
                  // Question Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F0FB),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFEAEAFA)),
                    ),
                    child: Text(
                      question,
                      style: GoogleFonts.tajawal(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF1E1B4B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Answer Input
                  TextField(
                    controller: cAns,
                    autofocus: true,
                    style: GoogleFonts.tajawal(fontWeight: FontWeight.w800, color: const Color(0xFF1E1B4B)),
                    decoration: InputDecoration(
                      hintText: 'اكتب الجواب هنا',
                      hintStyle: GoogleFonts.tajawal(fontSize: 12, color: const Color(0xFF6E7191).withValues(alpha: 0.5)),
                      errorText: dialogError,
                      errorStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF1E1B4B), width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('إلغاء', style: GoogleFonts.tajawal(fontWeight: FontWeight.w700, color: const Color(0xFF6E7191))),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E1B4B),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final ans = cAns.text.trim();
                  if (ans.isEmpty) {
                    setSt(() => dialogError = 'يرجى كتابة الجواب');
                    return;
                  }
                  
                  final correct = await ref.read(securityProvider.notifier).verifyRecoveryAnswer(ans);
                  if (correct) {
                    await ref.read(securityProvider.notifier).resetPasscodeAndUnlock();
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'تم إلغاء القفل بنجاح! يمكنك الآن تعيين كود مرور جديد من الإعدادات.',
                                  style: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                          backgroundColor: const Color(0xFF10B981),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    }
                  } else {
                    setSt(() => dialogError = 'الجواب غير صحيح. حاول مجدداً.');
                  }
                },
                child: Text('تحقق وإلغاء القفل', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(securityProvider).value;
    if (state == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF1E1B4B)),
        ),
      );
    }

    const navyColor = Color(0xFF1E1B4B);
    const subColor = Color(0xFF6E7191);
    const accentGrey = Color(0xFFE2E8F0);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
        child: Column(
          children: [
            // Top Section (Logo, Title, Description, Status Dots)
            Expanded(
              flex: 4,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 24),
                  // Royal Lock Icon inside circular container
                  Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1F0FB),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lock_outline_rounded, size: 32, color: navyColor),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'قفل الحماية الآمن',
                    style: GoogleFonts.tajawal(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: navyColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'يرجى إدخال كود المرور الرقمي للولوج',
                    style: GoogleFonts.tajawal(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: subColor,
                    ),
                  ),
                  const SizedBox(height: 36),
                  
                  // Progress Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      final isFilled = index < _enteredCode.length;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: isFilled ? navyColor : accentGrey,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isFilled ? navyColor : accentGrey.withValues(alpha: 0.8),
                            width: 1,
                          ),
                        ),
                      );
                    }),
                  ),
                  
                  // Error message or Loading indicator or Biometrics Button
                  const SizedBox(height: 24),
                  if (_isLoading)
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(color: navyColor, strokeWidth: 2),
                    )
                  else if (_error != null)
                    Text(
                      _error!,
                      style: GoogleFonts.tajawal(
                        fontSize: 13,
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  else if (state.isBiometricEnabled && state.isBiometricAvailable)
                    IconButton(
                      icon: const Icon(Icons.fingerprint_rounded, size: 36, color: navyColor),
                      onPressed: _attemptBiometric,
                      tooltip: 'الولوج بالبصمة',
                    )
                  else
                    const SizedBox(height: 48), // Spacing placeholder
                ],
              ),
            ),
            
            // Keypad Grid Section
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 48.0, vertical: 12.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildKeypadButton(1),
                        _buildKeypadButton(2),
                        _buildKeypadButton(3),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildKeypadButton(4),
                        _buildKeypadButton(5),
                        _buildKeypadButton(6),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildKeypadButton(7),
                        _buildKeypadButton(8),
                        _buildKeypadButton(9),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Forgot Passcode Button
                        SizedBox(
                          width: 64,
                          height: 64,
                          child: InkWell(
                            onTap: _showRecoveryDialog,
                            borderRadius: BorderRadius.circular(32),
                            child: Center(
                              child: Text(
                                'نسيت؟',
                                style: GoogleFonts.tajawal(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: subColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        _buildKeypadButton(0),
                        // Backspace Button
                        SizedBox(
                          width: 64,
                          height: 64,
                          child: InkWell(
                            onTap: _onBackPressed,
                            borderRadius: BorderRadius.circular(32),
                            child: const Center(
                              child: Icon(Icons.backspace_outlined, size: 24, color: navyColor),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildKeypadButton(int number) {
    const navyColor = Color(0xFF1E1B4B);
    return SizedBox(
      width: 64,
      height: 64,
      child: InkWell(
        onTap: () => _onNumberPressed(number),
        borderRadius: BorderRadius.circular(32),
        child: Center(
          child: Text(
            number.toString(),
            style: GoogleFonts.tajawal(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: navyColor,
            ),
          ),
        ),
      ),
    );
  }
}
