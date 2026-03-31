import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maalem/core/providers/app_providers.dart';

enum AppLanguage { darija, fousha }

final languageProvider = StateProvider<AppLanguage>((ref) {
  final prefs = ref.watch(prefsProvider);
  final lang = prefs.getString('app_language') ?? 'darija';
  return lang == 'fousha' ? AppLanguage.fousha : AppLanguage.darija;
});

typedef TranslateFunc = String Function(String key);

final translationsProvider = Provider<TranslateFunc>((ref) {
  final lang = ref.watch(languageProvider);
  
  final dictionary = {
    // DASHBOARD
    'good_morning': {AppLanguage.darija: 'صباحك مبروك', AppLanguage.fousha: 'صباح الخير'},
    'good_evening': {AppLanguage.darija: 'مساء الخير', AppLanguage.fousha: 'مساء النور'},
    'welcome_maalem': {AppLanguage.darija: 'أهلاً يا معلم', AppLanguage.fousha: 'مرحباً بك يا معلم'},
    'dashboard_sub': {AppLanguage.darija: 'شوف شنو عندك اليوم فشانتياتك', AppLanguage.fousha: 'إليك نظرة سريعة على مشاريعك اليوم'},
    'days_to_payday': {AppLanguage.darija: 'يوم باش تخلص الخدامة', AppLanguage.fousha: 'يوماً على موعد السداد'},
    'payday_sub': {AppLanguage.darija: 'وجد لحسابات قبل لخر دالسمانة', AppLanguage.fousha: 'تأكد من تجهيز الحسابات قبل نهاية الأسبوع'},
    'current_activity': {AppLanguage.darija: 'شنو واقع دابا', AppLanguage.fousha: 'النشاط الحالي'},
    'active_workshops': {AppLanguage.darija: 'شانتيات خدامين', AppLanguage.fousha: 'ورشات نشطة'},
    'registered_workers': {AppLanguage.darija: 'خدامة مسجلين', AppLanguage.fousha: 'عمال مسجلون'},
    'pending_tasks': {AppLanguage.darija: 'مهام معطلة', AppLanguage.fousha: 'مهام معلقة'},
    'quick_access': {AppLanguage.darija: 'وصول سريع', AppLanguage.fousha: 'وصول سريع'},
    'add_worker': {AppLanguage.darija: 'زيادة خدام', AppLanguage.fousha: 'إضافة عامل'},
    'add_workshop': {AppLanguage.darija: 'زيادة شانتي', AppLanguage.fousha: 'إضافة ورشة'},
    'financial_reports': {AppLanguage.darija: 'لحسابات دالفلوس', AppLanguage.fousha: 'التقارير المالية'},
    'attendance_tracking': {AppLanguage.darija: 'سجل الحصيصة', AppLanguage.fousha: 'تسجيل الحضور'},
    
    // TRACKING SCREEN
    'attendance_title': {AppLanguage.darija: 'لبلوان دالنهار', AppLanguage.fousha: 'كشف الحضور'},
    'attendance_sub': {AppLanguage.darija: 'سجل حضور وتسبيقات الخدامة كل نهار', AppLanguage.fousha: 'سجل حضور وتسبيقات العمال يومياً'},
    'present': {AppLanguage.darija: 'حاضر', AppLanguage.fousha: 'حاضر'},
    'half_day': {AppLanguage.darija: 'نص نهار', AppLanguage.fousha: 'نصف يوم'},
    'absent': {AppLanguage.darija: 'ماجاش', AppLanguage.fousha: 'غائب'},
    'holiday': {AppLanguage.darija: 'عطلة', AppLanguage.fousha: 'عطلة'},
    'quick_attendance_all': {AppLanguage.darija: 'سير سجل الحضور للكل', AppLanguage.fousha: 'تسجيل حضور سريع لجميع العمال'},
    'wage_label': {AppLanguage.darija: 'ثمن النهار', AppLanguage.fousha: 'ثمن اليوم'},
    'atach_price': {AppLanguage.darija: 'ثمن الخدمة', AppLanguage.fousha: 'ثمن المهمة'},
    'advance_label': {AppLanguage.darija: 'تسبيق', AppLanguage.fousha: 'تسبيق'},
    'sarbis': {AppLanguage.darija: 'سربيس', AppLanguage.fousha: 'مياومة'},
    'atach': {AppLanguage.darija: 'عطش', AppLanguage.fousha: 'مهمة'},
    'confirm_change_system': {AppLanguage.darija: 'واش باغي تبدل نظام الخدمة لـ', AppLanguage.fousha: 'هل أنت متأكد من تغيير النظام إلى'},
    'change_now': {AppLanguage.darija: 'تبديل الخدمة', AppLanguage.fousha: 'تغيير الآن'},
    'cancel': {AppLanguage.darija: 'بلاش', AppLanguage.fousha: 'إلغاء'},
    
    // WEEKLY MODAL
    'weekly_ledger': {AppLanguage.darija: 'حساب السيمانة', AppLanguage.fousha: 'كشف الأجور الأسبوعي'},
    'day': {AppLanguage.darija: 'النهار', AppLanguage.fousha: 'اليوم'},
    'report_details': {AppLanguage.darija: 'ديطاي ديال كشف الخلاص', AppLanguage.fousha: 'تفاصيل تقرير كشف الأجور'},
    'error_loading': {AppLanguage.darija: 'كاين مشكل فجلب البيانات', AppLanguage.fousha: 'خطأ في تحميل البيانات'},
    'no_wages_recorded': {AppLanguage.darija: 'مزال ماسجلنا حتى خلاص لهاد السيمانة', AppLanguage.fousha: 'لا توجد مستحقات مسجلة لهذا الأسبوع'},

    // SETTLEMENT
    'settlement_title': {AppLanguage.darija: 'تصفية الخلاص', AppLanguage.fousha: 'تقرير كشف الأجور'},
    'total_remaining': {AppLanguage.darija: 'باقي كايتسالهوم', AppLanguage.fousha: 'إجمالي المستحقات المتبقية'},
    'total_paid_advances': {AppLanguage.darija: 'إجمالي التسبيقات', AppLanguage.fousha: 'إجمالي المستحقات المدفوعة مسبقاً'},
    'worker_settlement_details': {AppLanguage.darija: 'ديطاي ديال خلاص الخدامة', AppLanguage.fousha: 'تفاصيل تصفية مستحقات العمال'},
    'weekly_settlement_btn': {AppLanguage.darija: 'صفي السيمانة', AppLanguage.fousha: 'تصفية الأسبوع'},
    'weekend_warning_title': {AppLanguage.darija: 'لحساب مزال مكملش', AppLanguage.fousha: 'تنبيه الحساب لم يكتمل'},
    'weekend_warning_body': {AppLanguage.darija: 'سمح لينا، هاد التوشية خدامة غير فالويكاند باش يكون لحساب ناضي.', AppLanguage.fousha: 'عذراً، هذا الخيار متاح فقط خلال عطلة نهاية الأسبوع لضمان دقة واكتمال الحسابات النهائية.'},
    'got_it': {AppLanguage.darija: 'مزيان، فهمت', AppLanguage.fousha: 'حسناً، فهمت'},
    'currency': {AppLanguage.darija: 'درهم', AppLanguage.fousha: 'درهم'},
  };

  return (String key) => dictionary[key]?[lang] ?? key;
});
