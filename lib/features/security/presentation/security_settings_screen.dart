import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:maalem/core/database/database_helper.dart';
import 'package:maalem/core/theme/app_theme.dart';
import 'package:maalem/features/security/data/security_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class SecuritySettingsScreen extends ConsumerStatefulWidget {
  const SecuritySettingsScreen({super.key});
  @override ConsumerState<SecuritySettingsScreen> createState() => _State();
}

class _State extends ConsumerState<SecuritySettingsScreen> {
  String? _flashMessage;

  void _showFlash(String msg) {
    setState(() => _flashMessage = msg);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _flashMessage = null);
    });
  }

  // ── Password Flow ─────────────────────────────────────────────────────────
  Future<void> _showPasswordFlow(bool hasExisting) async {
    final c1 = TextEditingController();
    final c2 = TextEditingController();
    final c3 = TextEditingController();
    final cAnswer = TextEditingController();
    bool vis1 = false, vis2 = false, vis3 = false;
    String? err;
    String selectedQuestion = 'ما هي المدينة التي ولدت فيها؟';

    final bool? success = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) {
        void checkAndSave() async {
          final newPwd = c2.text.trim();
          if (newPwd.length < 4) { setSt(() => err = 'كود المرور يجب أن يتكون من 4 أرقام على الأقل'); return; }
          if (newPwd != c3.text.trim()) { setSt(() => err = 'كودا المرور غير متطابقين'); return; }
          
          if (!hasExisting) {
            final ans = cAnswer.text.trim();
            if (ans.isEmpty) { setSt(() => err = 'يرجى كتابة الجواب على سؤال الأمان للاسترجاع'); return; }
          }

          if (hasExisting) {
            final ok = await ref.read(securityProvider.notifier).changeMasterPassword(current: c1.text.trim(), newPassword: newPwd);
            if (!ok) { setSt(() => err = 'كود المرور الحالي غير صحيح'); return; }
          } else {
            await ref.read(securityProvider.notifier).setMasterPassword(newPwd);
            await ref.read(securityProvider.notifier).setRecoveryQuestion(selectedQuestion, cAnswer.text.trim());
            // Automatically enable the lock screen since they just set up a passcode!
            await ref.read(securityProvider.notifier).toggleLockEnabled(true);
          }
          if (ctx.mounted) Navigator.pop(ctx, true);
        }

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 24),
                Text(hasExisting ? 'تغيير كود المرور' : 'تعيين كود المرور الرئيسي',
                  style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                const SizedBox(height: 6),
                Text(hasExisting ? 'أدخل كود المرور الحالي ثم الجديد مرتين'
                  : 'ستُستخدم هذه الأرقام لفتح التطبيق يدوياً كبديل للبصمة',
                  style: GoogleFonts.tajawal(fontSize: 13, color: AppColors.textSecondary)),
                const SizedBox(height: 20),
                if (hasExisting) ...[
                  _PassField(ctrl: c1, label: 'كود المرور الحالي', visible: vis1, onToggle: () => setSt(() => vis1 = !vis1)),
                  const SizedBox(height: 12),
                ],
                _PassField(ctrl: c2, label: 'كود المرور الجديد', visible: vis2, onToggle: () => setSt(() => vis2 = !vis2)),
                const SizedBox(height: 12),
                _PassField(ctrl: c3, label: 'تأكيد كود المرور الجديد', visible: vis3, onToggle: () => setSt(() => vis3 = !vis3)),
                
                if (!hasExisting) ...[
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text('سؤال الأمان لاستعادة الحساب',
                    style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.primaryIndigo)),
                  const SizedBox(height: 4),
                  Text('اختر سؤالاً سرياً يمكنك الإجابة عليه في حال نسيان كود المرور.',
                    style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  
                  // Dropdown to choose question
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedQuestion,
                        isExpanded: true,
                        icon: const Icon(Icons.arrow_drop_down, color: AppColors.primaryIndigo),
                        style: GoogleFonts.tajawal(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13),
                        onChanged: (String? val) {
                          if (val != null) setSt(() => selectedQuestion = val);
                        },
                        items: const [
                          DropdownMenuItem(value: 'ما هي المدينة التي ولدت فيها؟', child: Text('ما هي المدينة التي ولدت فيها؟')),
                          DropdownMenuItem(value: 'ما هو اسم والدتك؟', child: Text('ما هو اسم والدتك؟')),
                          DropdownMenuItem(value: 'ما هو اسم أول مقاولة عملت بها؟', child: Text('ما هو اسم أول مقاولة عملت بها؟')),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Answer TextField
                  TextField(
                    controller: cAnswer,
                    style: GoogleFonts.tajawal(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
                    keyboardType: TextInputType.text,
                    decoration: InputDecoration(
                      labelText: 'الجواب على سؤال الأمان',
                      labelStyle: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                      hintText: 'اكتب جواباً يسهل عليك تذكره',
                      hintStyle: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary.withValues(alpha: 0.5)),
                      filled: true,
                      fillColor: AppColors.background,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.primaryIndigo, width: 1.5),
                      ),
                    ),
                  ),
                ],
                
                if (err != null) ...[
                  const SizedBox(height: 14),
                  Row(children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 15),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(err!, style: GoogleFonts.tajawal(color: AppColors.danger, fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ],
                const SizedBox(height: 16),
                // Requirements
                _PwdStrength(ctrl: c2, setSt: setSt),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: ElevatedButton(
                    onPressed: checkAndSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryIndigo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: Text('حفظ', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900)),
                  ),
                ),
              ]),
            ),
          ),
        );
      }),
    );

    if (success == true) {
      _showFlash(hasExisting ? 'تم تغيير كود المرور بنجاح' : 'تم تعيين كود المرور وتفعيل قفل التطبيق بنجاح');
    }
  }

  Future<void> _showRecoveryQuestionSetupFlow() async {
    final cAnswer = TextEditingController();
    String? err;
    String selectedQuestion = 'ما هي المدينة التي ولدت فيها؟';

    // Prefill if there's an existing question
    final existingQ = await ref.read(securityProvider.notifier).getRecoveryQuestion();
    if (existingQ != null) {
      selectedQuestion = existingQ;
    }

    if (!mounted) return;

    final bool? success = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) {
        void checkAndSave() async {
          final ans = cAnswer.text.trim();
          if (ans.isEmpty) {
            setSt(() => err = 'يرجى كتابة الجواب على سؤال الأمان للاسترجاع');
            return;
          }

          await ref.read(securityProvider.notifier).setRecoveryQuestion(selectedQuestion, ans);
          if (ctx.mounted) Navigator.pop(ctx, true);
        }

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Container(width: 40, height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 24),
                Text('سؤال وجواب الأمان',
                  style: GoogleFonts.tajawal(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                const SizedBox(height: 6),
                Text('اختر سؤالاً سرياً يمكنك الإجابة عليه في حال نسيان كود المرور.',
                  style: GoogleFonts.tajawal(fontSize: 13, color: AppColors.textSecondary)),
                const SizedBox(height: 24),
                
                // Dropdown to choose question
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedQuestion,
                      isExpanded: true,
                      icon: const Icon(Icons.arrow_drop_down, color: AppColors.primaryIndigo),
                      style: GoogleFonts.tajawal(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13),
                      onChanged: (String? val) {
                        if (val != null) setSt(() => selectedQuestion = val);
                      },
                      items: const [
                        DropdownMenuItem(value: 'ما هي المدينة التي ولدت فيها؟', child: Text('ما هي المدينة التي ولدت فيها؟')),
                        DropdownMenuItem(value: 'ما هو اسم والدتك؟', child: Text('ما هو اسم والدتك؟')),
                        DropdownMenuItem(value: 'ما هو اسم أول مقاولة عملت بها؟', child: Text('ما هو اسم أول مقاولة عملت بها؟')),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Answer TextField
                TextField(
                  controller: cAnswer,
                  style: GoogleFonts.tajawal(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    labelText: 'الجواب على سؤال الأمان الجديد',
                    labelStyle: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                    hintText: 'اكتب جواباً يسهل عليك تذكره ولا تنساه',
                    hintStyle: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary.withValues(alpha: 0.5)),
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primaryIndigo, width: 1.5),
                    ),
                  ),
                ),
                
                if (err != null) ...[
                  const SizedBox(height: 14),
                  Row(children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 15),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(err!, style: GoogleFonts.tajawal(color: AppColors.danger, fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: ElevatedButton(
                    onPressed: checkAndSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryIndigo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: Text('حفظ التحديث', style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900)),
                  ),
                ),
              ]),
            ),
          ),
        );
      }),
    );

    if (success == true) {
      _showFlash('تم تحديث سؤال الأمان وجوابه بنجاح');
    }
  }

  // ── Biometric Toggle ──────────────────────────────────────────────────────
  // ── Lock & Biometric Toggles ──────────────────────────────────────────────
  Future<void> _handleLockToggle(bool val) async {
    final secState = ref.read(securityProvider).value;
    if (secState == null) return;

    if (val) {
      if (!secState.hasMasterPassword) {
        // Trigger passcode setup which will also automatically activate lock on success
        _showPasswordFlow(false);
        return;
      }
      final ok = await ref.read(securityProvider.notifier).toggleLockEnabled(true);
      if (ok) _showFlash('تم تفعيل قفل التطبيق بنجاح');
    } else {
      final ok = await ref.read(securityProvider.notifier).toggleLockEnabled(false);
      if (ok) _showFlash('تم إيقاف قفل التطبيق');
    }
  }

  Future<void> _handleBiometricToggle(bool val) async {
    if (val) {
      final secState = ref.read(securityProvider).value;
      if (secState != null && !secState.isBiometricAvailable) {
        _showFlash(
          'لا توجد بصمة مُعدَّة على هذا الجهاز. '
          'يُرجى الذهاب إلى إعدادات الهاتف ← الأمان ← بصمة الإصبع وإضافة بصمتك أولاً، ثم العودة لتفعيل هذا الخيار.',
        );
        return;
      }
    }
    final ok = await ref.read(securityProvider.notifier).toggleBiometricEnabled(val);
    if (!ok && val) {
      _showFlash('خطأ: تعذَّر التفعيل. تأكَّد من إعداد البصمة في جهازك.');
    } else if (ok) {
      _showFlash(val ? 'تم تفعيل فتح القفل بالبصمة / الوجه' : 'تم إيقاف فتح القفل بالبصمة');
    }
  }

  // ── Wipe ─────────────────────────────────────────────────────────────────
  Future<void> _wipe() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.danger),
          const SizedBox(width: 8),
          Text('تحذير خطير!', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900, color: AppColors.danger)),
        ]),
        content: Text('سيتم مسح جميع البيانات نهائياً ولا يمكن التراجع عن هذا الإجراء.',
          style: GoogleFonts.tajawal(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
            child: Text('إلغاء', style: GoogleFonts.tajawal(color: AppColors.textSecondary, fontWeight: FontWeight.w700))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('امسح كل شيء', style: GoogleFonts.tajawal(fontWeight: FontWeight.w900))),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(securityProvider.notifier).wipeAllData();
      final dbPath = await getDatabasesPath();
      final path = p.join(dbPath, 'maalem.db');
      await DatabaseHelper().closeDatabase();
      await deleteDatabase(path);
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final secAsync = ref.watch(securityProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: Text(
          'الخزنة الأمنية',
          style: GoogleFonts.tajawal(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: secAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryIndigo)),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (state) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Status Banner ─────────────────────────────────
              _StatusBanner(state: state, flashMessage: _flashMessage),
              const SizedBox(height: 24),

                  // ── Password Section ──────────────────────────────
                  _SectionHeader(title: 'إعدادات المرور', icon: Icons.vpn_key_rounded),
                  const SizedBox(height: 8),
                  _Card(children: [
                    _ActionRow(
                      icon: Icons.password_rounded,
                      title: state.hasMasterPassword ? 'تغيير كود المرور' : 'تعيين كود المرور',
                      subtitle: state.hasMasterPassword ? 'اضغط لتحديث كود المرور الرقمي' : 'قم بتعيين كود المرور (الأرقام)',
                      badge: state.hasMasterPassword ? 'نشط' : 'مطلوب',
                      badgeColor: state.hasMasterPassword ? AppColors.success : AppColors.accentAmber,
                      onTap: () => _showPasswordFlow(state.hasMasterPassword),
                    ),
                    if (state.hasMasterPassword) ...[
                      const Divider(height: 1, indent: 60),
                      _ActionRow(
                        icon: Icons.help_outline_rounded,
                        title: 'سؤال وجواب الأمان',
                        subtitle: 'اضغط لتحديث سؤال أمان الاسترجاع',
                        badge: 'تعديل',
                        badgeColor: AppColors.primaryIndigo,
                        onTap: _showRecoveryQuestionSetupFlow,
                      ),
                    ],
                  ]),
                  const SizedBox(height: 20),

                  // ── Lock Activation Section ───────────────────────
                  _SectionHeader(title: 'قفل التطبيق والأمان', icon: Icons.security_rounded),
                  const SizedBox(height: 8),
                  _Card(children: [
                    // Toggle App Lock Switch
                    _SwitchRow(
                      icon: Icons.lock_outline_rounded,
                      title: 'تفعيل قفل التطبيق بكود المرور',
                      subtitle: !state.hasMasterPassword
                        ? 'اضغط لتعيين كود المرور وتفعيل القفل'
                        : state.isLockEnabled ? 'قفل التطبيق نشط' : 'معطَّل — اضغط للتفعيل',
                      value: state.isLockEnabled,
                      enabled: true,
                      onChanged: _handleLockToggle,
                    ),
                    const Divider(height: 1, indent: 60),
                    // Toggle Biometric Switch
                    _SwitchRow(
                      icon: Icons.fingerprint_rounded,
                      title: 'فتح القفل بالبصمة / الوجه',
                      subtitle: !state.isLockEnabled
                        ? 'يجب تفعيل قفل التطبيق أولاً'
                        : state.isBiometricEnabled ? 'البصمة نشطة ومتاحة للدخول' : 'معطَّل — الدخول بالكود فقط',
                      value: state.isBiometricEnabled,
                      enabled: state.isLockEnabled,
                      onChanged: _handleBiometricToggle,
                    ),
                  ]),
                  
                  const Spacer(),

                  // ── Danger Zone ───────────────────────────────────
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  Center(child: _DangerZone(onWipe: _wipe)),
                ],
              ),
            ),
      ),
    );
  }
}

// ─── Widgets ──────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});
  @override Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Row(
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary.withValues(alpha: 0.6)),
        const SizedBox(width: 8),
        Text(title, style: GoogleFonts.tajawal(
          fontSize: 12, fontWeight: FontWeight.w900,
          color: AppColors.textSecondary, letterSpacing: 0.5)),
      ],
    ),
  );
}

class _StatusBanner extends StatelessWidget {
  final SecurityState state;
  final String? flashMessage;
  const _StatusBanner({required this.state, this.flashMessage});

  @override Widget build(BuildContext context) {
    final hasFlash = flashMessage != null;
    final secured = state.isLockEnabled;
    
    // Status colors and configurations
    Color bg = Colors.white;
    Color borderCol = (secured ? AppColors.success : AppColors.accentAmber).withValues(alpha: 0.15);
    Color iconBg = (secured ? AppColors.success : AppColors.accentAmber).withValues(alpha: 0.1);
    Color iconColor = secured ? AppColors.success : AppColors.accentAmber;
    IconData icon = secured ? Icons.verified_user_rounded : Icons.gpp_maybe_rounded;
    
    String title = secured ? 'نظامك محمي بالكامل' : 'الحماية غير مفعلة';
    String subtitle = secured
      ? (state.isBiometricEnabled ? 'الحماية بالكود والبصمة نشطة' : 'الحماية بكود المرور نشطة')
      : 'قم بتعيين كود مرور لتأمين بياناتك';
      
    Color titleColor = AppColors.textPrimary;
    Color subtitleColor = AppColors.textSecondary;

    if (hasFlash) {
      final text = flashMessage!;
      final isSuccess = text.contains('بنجاح') || text.contains('تم');
      final isError = text.contains('خطأ') || text.contains('غير صحيح');
      
      if (isSuccess) {
        bg = const Color(0xFFF0FDF4); // emerald-50
        borderCol = const Color(0xFF10B981).withValues(alpha: 0.25);
        iconBg = const Color(0xFFD1FAE5); // emerald-100
        iconColor = const Color(0xFF10B981);
        icon = Icons.check_circle_rounded;
        title = 'تم بنجاح';
        subtitle = text;
        titleColor = const Color(0xFF065F46); // emerald-800
        subtitleColor = const Color(0xFF047857); // emerald-700
      } else if (isError) {
        bg = const Color(0xFFFEF2F2); // red-50
        borderCol = const Color(0xFFEF4444).withValues(alpha: 0.25);
        iconBg = const Color(0xFFFEE2E2); // red-100
        iconColor = const Color(0xFFEF4444);
        icon = Icons.error_outline_rounded;
        title = 'تنبيه خطأ';
        subtitle = text;
        titleColor = const Color(0xFF991B1B); // red-800
        subtitleColor = const Color(0xFFB91C1C); // red-700
      } else {
        bg = const Color(0xFFF8FAFC); // slate-50
        borderCol = AppColors.primaryIndigo.withValues(alpha: 0.2);
        iconBg = AppColors.primaryIndigo.withValues(alpha: 0.1);
        iconColor = AppColors.primaryIndigo;
        icon = Icons.info_outline_rounded;
        title = 'تنبيه';
        subtitle = text;
        titleColor = AppColors.textPrimary;
        subtitleColor = AppColors.textSecondary;
      }
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderCol, width: 1.5),
        boxShadow: [
          BoxShadow(color: iconColor.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: Row(
          key: ValueKey(hasFlash ? flashMessage : secured),
          children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: iconColor, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w900, color: titleColor)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: GoogleFonts.tajawal(fontSize: 12, color: subtitleColor, fontWeight: FontWeight.w600, height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});
  @override Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
    ),
    child: Column(children: children),
  );
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String title, subtitle, badge;
  final Color badgeColor;
  final VoidCallback onTap;
  const _ActionRow({required this.icon, required this.title, required this.subtitle,
    required this.badge, required this.badgeColor, required this.onTap});
  @override Widget build(BuildContext context) => InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(24),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(children: [
        Container(width: 44, height: 44,
          decoration: BoxDecoration(
            color: AppColors.primaryIndigo.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: AppColors.primaryIndigo, size: 22)),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(subtitle, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(badge, style: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w900, color: badgeColor)),
        ),
        const SizedBox(width: 8),
        Icon(Icons.chevron_left_rounded, color: AppColors.textSecondary.withValues(alpha: 0.3), size: 20),
      ]),
    ),
  );
}

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final bool value, enabled;
  final ValueChanged<bool> onChanged;
  const _SwitchRow({required this.icon, required this.title, required this.subtitle,
    required this.value, required this.enabled, required this.onChanged});
  @override Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(18),
    child: Row(children: [
      Container(width: 44, height: 44,
        decoration: BoxDecoration(
          color: AppColors.primaryIndigo.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: AppColors.primaryIndigo, size: 22)),
      const SizedBox(width: 16),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        const SizedBox(height: 2),
        Text(subtitle, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
      ])),
      Switch(
        value: value,
        onChanged: enabled ? onChanged : null,
        activeThumbColor: Colors.white,
        activeTrackColor: AppColors.primaryIndigo,
        inactiveThumbColor: Colors.white,
        inactiveTrackColor: AppColors.border,
      ),
    ]),
  );
}

class _DangerZone extends StatelessWidget {
  final VoidCallback onWipe;
  const _DangerZone({required this.onWipe});
  @override Widget build(BuildContext context) => InkWell(
    onTap: onWipe,
    borderRadius: BorderRadius.circular(16),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.delete_forever_rounded, color: AppColors.danger, size: 18),
          const SizedBox(width: 8),
          Text(
            'مسح جميع بيانات التطبيق نهائياً',
            style: GoogleFonts.tajawal(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.danger,
            ),
          ),
        ],
      ),
    ),
  );
}

class _PassField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final bool visible;
  final VoidCallback onToggle;
  const _PassField({required this.ctrl, required this.label, required this.visible, required this.onToggle});
  @override Widget build(BuildContext context) => TextField(
    controller: ctrl,
    obscureText: !visible,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    style: GoogleFonts.tajawal(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w700),
      suffixIcon: IconButton(
        icon: Icon(visible ? Icons.visibility_off_rounded : Icons.visibility_rounded,
          color: AppColors.textSecondary, size: 20),
        onPressed: onToggle),
    ),
  );
}

class _PwdStrength extends StatelessWidget {
  final TextEditingController ctrl;
  final StateSetter setSt;
  const _PwdStrength({required this.ctrl, required this.setSt});
  @override Widget build(BuildContext context) {
    ctrl.addListener(() => setSt(() {}));
    final len = ctrl.text.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('قوة كود المرور:', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      _Req(met: len >= 4, label: '4 أرقام على الأقل'),
      _Req(met: len >= 6, label: '6 أرقام أو أكثر (مستحسن)'),
    ]);
  }
}

class _Req extends StatelessWidget {
  final bool met; final String label;
  const _Req({required this.met, required this.label});
  @override Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(children: [
      Icon(met ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
        size: 16, color: met ? AppColors.success : AppColors.border),
      const SizedBox(width: 8),
      Text(label, style: GoogleFonts.tajawal(fontSize: 12,
        color: met ? AppColors.success : AppColors.textSecondary, fontWeight: FontWeight.w600)),
    ]),
  );
}
