// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'جمعية';

  @override
  String get appTagline => 'جمعيات ادخار دورية بشفافية';

  @override
  String get homeWelcomeTitle => 'أهلاً بك في جمعية';

  @override
  String get homeWelcomeBody =>
      'تابع من دفع، ومن عليه الدور، ومن يستلم — دون أن تمرّ الأموال عبر التطبيق.';

  @override
  String get backendStatusTitle => 'الاتصال بالخادم';

  @override
  String get backendStatusLoading => 'جارٍ التحقق من الاتصال…';

  @override
  String get backendStatusConnected => 'متصل بالخادم';

  @override
  String get backendStatusFailed => 'تعذّر الوصول إلى الخادم';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get errorNetwork =>
      'لا يوجد اتصال بالإنترنت. تحقق من الشبكة ثم أعد المحاولة.';

  @override
  String get errorAuth => 'جلستك غير صالحة. يرجى تسجيل الدخول من جديد.';

  @override
  String get errorValidation => 'بعض البيانات المدخلة غير صالحة.';

  @override
  String get errorNotFound => 'العنصر المطلوب غير موجود.';

  @override
  String get errorServer => 'حدث خطأ من جهتنا. يرجى المحاولة مرة أخرى.';

  @override
  String get errorUnknown => 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';

  @override
  String get errorTitle => 'حدث خطأ';

  @override
  String get homeTitle => 'الرئيسية';

  @override
  String get loginTitle => 'تسجيل الدخول';

  @override
  String get loginHeading => 'مرحباً بعودتك';

  @override
  String get registerTitle => 'إنشاء حساب';

  @override
  String get registerHeading => 'انضم إلى جمعية';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get emailRequired => 'أدخل بريدك الإلكتروني.';

  @override
  String get emailInvalid => 'أدخل بريداً إلكترونياً صالحاً.';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get passwordRequired => 'أدخل كلمة المرور.';

  @override
  String get passwordTooShort => 'استخدم 8 أحرف على الأقل.';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get passwordsDoNotMatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get displayNameLabel => 'الاسم الظاهر';

  @override
  String get displayNameRequired => 'أدخل اسمك.';

  @override
  String get displayNameTooLong => 'استخدم 80 حرفاً أو أقل.';

  @override
  String get phoneLabel => 'رقم الهاتف';

  @override
  String get phoneOptional => 'اختياري';

  @override
  String get phoneTooLong => 'استخدم 32 حرفاً أو أقل.';

  @override
  String get loginAction => 'تسجيل الدخول';

  @override
  String get registerAction => 'إنشاء حساب';

  @override
  String get createAccountAction => 'إنشاء حساب جديد';

  @override
  String get haveAccountAction => 'لديك حساب؟ سجّل الدخول';

  @override
  String get profileTitle => 'ملفي الشخصي';

  @override
  String get profileAction => 'الملف الشخصي';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get themeLabel => 'المظهر';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get saveAction => 'حفظ التغييرات';

  @override
  String get signOutAction => 'تسجيل الخروج';

  @override
  String get profileDisplayNameRequiredError => 'أدخل اسمك لإنشاء الحساب.';
}
