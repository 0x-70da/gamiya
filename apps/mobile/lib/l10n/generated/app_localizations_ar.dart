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
}
