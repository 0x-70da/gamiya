// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'جمعيتي';

  @override
  String get appTagline => 'جمعيات ادخار دورية بشفافية';

  @override
  String get homeWelcomeTitle => 'أهلاً بك في جمعيتي';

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
  String get myGamiyasTitle => 'جمعياتي';

  @override
  String get gamiyaEmptyTitle => 'ابدأ جمعية ادخار جديدة';

  @override
  String get gamiyaEmptyBody => 'أنشئ جمعية وادعُ أعضاءك للانضمام.';

  @override
  String get createGamiyaAction => 'إنشاء جمعية';

  @override
  String get joinGamiyaAction => 'الانضمام برمز دعوة';

  @override
  String get createGamiyaTitle => 'جمعية جديدة';

  @override
  String get wizardStepName => 'الاسم';

  @override
  String get wizardStepContribution => 'المساهمة';

  @override
  String get wizardStepSchedule => 'الموعد والترتيب';

  @override
  String get wizardStepReview => 'المراجعة';

  @override
  String get gamiyaNameLabel => 'اسم الجمعية';

  @override
  String get gamiyaNameRequired => 'أدخل اسماً من حرف إلى ٨٠ حرفاً.';

  @override
  String get gamiyaAmountLabel => 'المساهمة بالجنيه المصري';

  @override
  String get gamiyaAmountInvalid =>
      'أدخل مبلغاً أكبر من صفر وبحد أقصى منزلتين عشريتين.';

  @override
  String get gamiyaFrequencyLabel => 'تكرار المساهمة';

  @override
  String get frequencyWeekly => 'أسبوعياً';

  @override
  String get frequencyBiweekly => 'كل أسبوعين';

  @override
  String get frequencyMonthly => 'شهرياً';

  @override
  String get gamiyaStartDateLabel => 'تاريخ البداية';

  @override
  String get gamiyaPayoutOrderLabel => 'ترتيب الاستلام';

  @override
  String get payoutManual => 'أحدده لاحقاً';

  @override
  String get payoutRandom => 'قرعة عشوائية لاحقاً';

  @override
  String get maxMembersLabel => 'الحد الأقصى للأعضاء (يشمل المنظّم)';

  @override
  String get wizardNext => 'التالي';

  @override
  String get wizardBack => 'السابق';

  @override
  String get wizardCreate => 'إنشاء الجمعية';

  @override
  String get gamiyaDetailsTitle => 'تفاصيل الجمعية';

  @override
  String get membersTitle => 'الأعضاء';

  @override
  String get organizerRole => 'المنظّم';

  @override
  String get memberRole => 'عضو';

  @override
  String get inviteAction => 'إنشاء رمز دعوة ومشاركته';

  @override
  String get inviteCodeLabel => 'رمز الدعوة';

  @override
  String inviteCreatedMessage(String code) {
    return 'رمز الدعوة: $code';
  }

  @override
  String inviteShareMessage(String name, String code) {
    return 'أهلاً! انضم إلى جمعية «$name» في تطبيق جمعيتي. استخدم رمز الدعوة: $code';
  }

  @override
  String get joinGamiyaTitle => 'الانضمام إلى جمعية';

  @override
  String get inviteCodeInputLabel => 'رمز الدعوة';

  @override
  String get joinGamiyaSubmit => 'انضمام';

  @override
  String get leaveGamiyaAction => 'مغادرة الجمعية';

  @override
  String get removeMemberAction => 'إزالة العضو';

  @override
  String get cancelGamiyaAction => 'إلغاء الجمعية';

  @override
  String get gamiyaCancelledMessage => 'تم إلغاء الجمعية.';

  @override
  String get gamiyaJoinedMessage => 'انضممت إلى الجمعية.';

  @override
  String get gamiyaNotFoundMessage => 'لم نعثر على الجمعية المطلوبة.';

  @override
  String get gamiyaFullMessage => 'وصلت الجمعية إلى الحد الأقصى للأعضاء.';

  @override
  String get inviteInvalidMessage => 'رمز الدعوة غير صالح أو منتهي أو ملغى.';

  @override
  String get gamiyaPermissionMessage => 'ليس لديك صلاحية لتنفيذ هذا الإجراء.';

  @override
  String get gamiyaMutationError => 'تعذّر إكمال الإجراء. حاول مرة أخرى.';

  @override
  String get gamiyaStatusDraft => 'مسودة';

  @override
  String get gamiyaStatusCancelled => 'ملغاة';

  @override
  String get gamiyaStatusActive => 'نشطة';

  @override
  String get gamiyaStatusCompleted => 'مكتملة';

  @override
  String get gamiyaLoadError => 'تعذّر تحميل الجمعيات.';

  @override
  String get gamiyaContribution => 'المساهمة';

  @override
  String gamiyaMembersCount(int count) {
    return '$count أعضاء';
  }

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

  @override
  String get inviteCodeHint => 'مثال: AB12CD34';

  @override
  String get memberUnknownName => 'عضو';

  @override
  String get gamiyaCancelConfirm => 'هل تريد إلغاء هذه الجمعية؟';

  @override
  String get gamiyaLeaveConfirm => 'هل تريد مغادرة هذه الجمعية؟';

  @override
  String get confirmAction => 'تأكيد';

  @override
  String get scheduleTitle => 'جدول الاستلام';

  @override
  String get payoutOrderInstruction =>
      'رتّب الأعضاء بالسحب لتحديد من يستلم المبلغ أولاً.';

  @override
  String get payoutOrderSave => 'حفظ ترتيب الاستلام';

  @override
  String get payoutOrderSaved => 'تم حفظ ترتيب الاستلام.';

  @override
  String get startGamiyaAction => 'بدء الجمعية';

  @override
  String get startGamiyaConfirmTitle => 'بدء هذه الجمعية؟';

  @override
  String get startGamiyaConfirmBody =>
      'سيؤدي البدء إلى إنشاء جدول الاستلام الكامل وقفل قائمة الأعضاء. لن تتمكن من تغيير الترتيب أو الأعضاء بعد ذلك.';

  @override
  String get scheduleDrawTitle => 'نتيجة القرعة العشوائية';

  @override
  String get scheduleManualTitle => 'ترتيب الاستلام المحفوظ';

  @override
  String scheduleRoundLabel(int round) {
    return 'الجولة $round';
  }

  @override
  String get scheduleRecipientLabel => 'المستلم';

  @override
  String get scheduleDueDateLabel => 'تاريخ الاستحقاق';

  @override
  String get scheduleStatusActive => 'الجولة الحالية';

  @override
  String get scheduleStatusUpcoming => 'قادمة';

  @override
  String get scheduleStatusCompleted => 'مكتملة';

  @override
  String get scheduleOpenAction => 'عرض الجدول';

  @override
  String get scheduleEmpty => 'الجدول غير متاح بعد.';

  @override
  String get scheduleLoadError => 'تعذّر تحميل جدول الاستلام.';

  @override
  String get payoutOrderRequiredError => 'احفظ ترتيب جميع الأعضاء قبل البدء.';

  @override
  String get minimumMembersRequiredError =>
      'يلزم وجود ثلاثة أعضاء على الأقل لبدء الجمعية.';

  @override
  String get payoutRandomWillReveal =>
      'ستحدد قرعة عشوائية آمنة الترتيب عند بدء الجمعية.';

  @override
  String get payoutOrderWaitingOrganizer =>
      'سيحدد المنظّم ترتيب الاستلام قبل بدء الجمعية.';

  @override
  String contributionRoundTitle(int round) {
    return 'مساهمات الجولة $round';
  }

  @override
  String get contributionLoadError => 'تعذّر تحميل المساهمات.';

  @override
  String get contributionEmpty => 'لا توجد مساهمات في هذه الجولة بعد.';

  @override
  String get contributionProgress => 'التقدم';

  @override
  String get contributionStatusPending => 'في الانتظار';

  @override
  String get contributionStatusClaimed => 'مُعلنة';

  @override
  String get contributionStatusConfirmed => 'مؤكدة';

  @override
  String get contributionStatusRejected => 'مرفوضة';

  @override
  String get contributionRejectReason => 'سبب الرفض';

  @override
  String get contributionOverdue => 'متأخرة';

  @override
  String get contributionClaimAction => 'أعلنت الدفع';

  @override
  String get contributionConfirmAction => 'تأكيد الاستلام';

  @override
  String get contributionRejectAction => 'رفض';

  @override
  String get contributionRejectTitle => 'رفض المساهمة';

  @override
  String get contributionActionError => 'تعذّر إكمال الإجراء. حاول مرة أخرى.';

  @override
  String get cancelAction => 'إلغاء';

  @override
  String get myDuesTitle => 'مستحقاتي';

  @override
  String get myDuesEmpty => 'لا توجد مستحقات معلّقة.';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get notificationsEmpty => 'لا توجد إشعارات بعد.';

  @override
  String get notificationsLoadError => 'تعذّر تحميل الإشعارات.';

  @override
  String get notificationEnableAction => 'تفعيل الإشعارات';

  @override
  String get notificationsSettingsTitle => 'الإشعارات والتذكيرات';

  @override
  String get remindersLabel => 'تذكيرات الاستحقاق';

  @override
  String get muteNotificationsLabel => 'كتم كل الإشعارات';

  @override
  String get contributionRoundTitleGeneric => 'مساهمات الجولة';

  @override
  String get notifMemberJoinedTitle => 'عضو جديد في جمعيتك';

  @override
  String notifMemberJoinedBody(String gamiya) {
    return 'انضم عضو جديد إلى «$gamiya».';
  }

  @override
  String get notifPaymentClaimedTitle => 'تم الإعلان عن دفع';

  @override
  String notifPaymentClaimedBody(String gamiya) {
    return 'أعلن عضو عن دفع مساهمته في «$gamiya».';
  }

  @override
  String get notifPaymentConfirmedTitle => 'تم تأكيد الدفع';

  @override
  String notifPaymentConfirmedBody(String gamiya) {
    return 'تم تأكيد مساهمتك في «$gamiya».';
  }

  @override
  String get notifPaymentRejectedTitle => 'تم رفض الدفع';

  @override
  String notifPaymentRejectedBody(String gamiya) {
    return 'رُفض إعلان الدفع في «$gamiya». راجع التطبيق للتفاصيل.';
  }

  @override
  String get notifRoundStartedTitle => 'بدأت جولة جديدة';

  @override
  String notifRoundStartedBody(String gamiya) {
    return 'بدأت جولة استلام جديدة في «$gamiya».';
  }

  @override
  String get notifRecipientYouTitle => 'دورك للاستلام الآن';

  @override
  String notifRecipientYouBody(String gamiya) {
    return 'أنت المستلم في الجولة الحالية في «$gamiya».';
  }

  @override
  String get notifDueReminderTitle => 'تذكير بالمساهمة';

  @override
  String notifDueReminderD2Body(String gamiya) {
    return 'مساهمتك في «$gamiya» تستحق بعد يومين.';
  }

  @override
  String notifDueReminderD1Body(String gamiya) {
    return 'مساهمتك في «$gamiya» تستحق غداً.';
  }

  @override
  String notifDueReminderD0Body(String gamiya) {
    return 'مساهمتك في «$gamiya» تستحق اليوم.';
  }

  @override
  String get notifOverdueOrganizerTitle => 'مساهمة متأخرة';

  @override
  String notifOverdueOrganizerBody(String gamiya) {
    return 'توجد مساهمة مستحقة لم تُؤكَّد بعد في «$gamiya».';
  }

  @override
  String get registerEmailSentTitle => 'تحقق من بريدك الإلكتروني';

  @override
  String registerEmailSentBody(String email) {
    return 'أرسلنا رابط تأكيد إلى $email. افتح الرابط في بريدك لتفعيل حسابك، ثم سجّل الدخول.';
  }

  @override
  String get authLinkExpiredTitle => 'انتهت صلاحية الرابط';

  @override
  String get authLinkExpiredBody =>
      'رابط التفعيل غير صالح أو منتهٍ. سجّل الدخول إن كان حسابك مفعّلاً، أو أنشئ حساباً جديداً.';

  @override
  String get activityTitle => 'سجل النشاط';

  @override
  String get activityEmpty => 'لا يوجد نشاط بعد.';

  @override
  String get activityLoadError => 'تعذّر تحميل سجل النشاط.';

  @override
  String get statementTitle => 'كشف الحساب';

  @override
  String get statementPaidLabel => 'المُدفوع';

  @override
  String get statementPendingLabel => 'في الانتظار';

  @override
  String get statementToReceiveLabel => 'للاستلام';

  @override
  String get statementNextDueLabel => 'الاستحقاق القادم';

  @override
  String get statementShareAction => 'مشاركة الملخص';

  @override
  String get statementSharePdfAction => 'مشاركة PDF';

  @override
  String get exportSectionTitle => 'تصدير الدفتر';

  @override
  String get exportCsvAction => 'تصدير CSV';

  @override
  String get exportPdfAction => 'تصدير PDF';

  @override
  String get activityGamiyaCreated => 'تم إنشاء الجمعية';

  @override
  String get activityGamiyaDraftUpdated => 'تم تحديث المسودة';

  @override
  String get activityInviteCreated => 'تم إنشاء دعوة';

  @override
  String get activityInviteRevoked => 'تم إلغاء دعوة';

  @override
  String get activityMemberJoined => 'انضم عضو جديد';

  @override
  String get activityMemberLeft => 'غادر عضو';

  @override
  String get activityMemberRemoved => 'تمت إزالة عضو';

  @override
  String get activityGamiyaCancelled => 'تم إلغاء الجمعية';

  @override
  String get activityPayoutOrderUpdated => 'تم حفظ ترتيب الاستلام';

  @override
  String get activityRandomDrawGenerated => 'تم إجراء القرعة العشوائية';

  @override
  String get activityGamiyaStarted => 'بدأت الجمعية';

  @override
  String get activityContributionClaimed => 'تم الإعلان عن دفع';

  @override
  String get activityContributionRejected => 'تم رفض دفع';

  @override
  String get activityContributionConfirmed => 'تم تأكيد دفع';

  @override
  String get activityRoundCompleted => 'اكتملت جولة';

  @override
  String get activityRoundActivated => 'بدأت جولة جديدة';

  @override
  String get activityGamiyaCompleted => 'اكتملت الجمعية';

  @override
  String get updateAvailableTitle => 'يتوفر تحديث جديد';

  @override
  String updateAvailableBody(String version) {
    return 'الإصدار $version جاهز للتنزيل.';
  }

  @override
  String get updateNowAction => 'حدّث الآن';

  @override
  String get updateLaterAction => 'لاحقاً';

  @override
  String get deleteAccountTitle => 'حذف الحساب';

  @override
  String get deleteAccountBody =>
      'سيتم إخفاء بياناتك الشخصية وتعطيل تسجيل الدخول. لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get deleteAccountAction => 'حذف حسابي';

  @override
  String get deleteAccountBlocked =>
      'لا يمكنك حذف الحساب أثناء تنظيم جمعية لم تكتمل بعد. أكملها أو ألغها أولاً.';

  @override
  String get exportMyDataAction => 'تصدير بياناتي';

  @override
  String get privacyTitle => 'الخصوصية';

  @override
  String get privacySummaryTitle => 'كيف نستخدم بياناتك';

  @override
  String get privacySummaryBody =>
      'نخزّن اسمك وبريدك ورقم هاتفك الاختياري وتاريخ مساهماتك لتشغيل الجمعيات وعرض كشف الحساب لأعضائها. لا نبيع بياناتك ولا نستخدمها في الإعلانات. يمكنك تصدير بياناتك أو طلب حذفها من ملفك الشخصي في أي وقت.';

  @override
  String get resetPasswordAction => 'نسيت كلمة المرور؟';

  @override
  String get resetPasswordSentBody =>
      'إذا كان الحساب موجوداً، أرسلنا رابط إعادة تعيين كلمة المرور إلى بريدك.';

  @override
  String get setPasswordTitle => 'تعيين كلمة مرور جديدة';

  @override
  String get newPasswordLabel => 'كلمة المرور الجديدة';

  @override
  String get setPasswordAction => 'تحديث كلمة المرور';

  @override
  String get resetPasswordExpiredBody =>
      'رابط إعادة التعيين غير صالح أو منتهٍ. اطلب رابطاً جديداً من شاشة تسجيل الدخول.';
}
