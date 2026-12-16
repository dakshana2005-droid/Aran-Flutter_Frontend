import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../modules/nearfix/home/screens/account_settings_screen.dart';

part 'nearfix_customer_strings.dart';

/// The device-local preference for the NearFix customer experience.
class NearFixCustomerLocale extends ValueNotifier<Locale> {
  NearFixCustomerLocale() : super(const Locale('en'));

  static final instance = NearFixCustomerLocale();
  static const preferenceKey = 'nearfix_customer_language';
  Future<void> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.reload();
      final code = preferences.getString(preferenceKey);
      value = Locale(code == 'ta' ? 'ta' : 'en');
    } catch (_) {
      value = const Locale('en');
    }
  }

  Future<void> save(Locale locale) async {
    if (locale.languageCode != 'en' && locale.languageCode != 'ta') {
      throw ArgumentError.value(locale, 'locale', 'Unsupported customer language');
    }
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setString(preferenceKey, locale.languageCode)) {
      throw StateError('Could not persist the customer language');
    }
    value = Locale(locale.languageCode);
  }
}

class NearFixCustomerLocaleScope extends InheritedNotifier<NearFixCustomerLocale> {
  const NearFixCustomerLocaleScope({
    super.key,
    required NearFixCustomerLocale locale,
    required super.child,
  }) : super(notifier: locale);

  static NearFixCustomerLocale of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NearFixCustomerLocaleScope>()?.notifier ??
      NearFixCustomerLocale.instance;
}

extension NearFixCustomerLabels on BuildContext {
  String customerLabel(String english) =>
      NearFixLocalizations.customerOf(this).customerText(english);
}

/// A fixed interface label that can be used inside const widget trees.
class NearFixCustomerText extends StatelessWidget {
  const NearFixCustomerText(
    this.english, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.textScaler,
    this.textHeightBehavior,
    this.semanticsLabel,
  });

  final String english;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final TextScaler? textScaler;
  final TextHeightBehavior? textHeightBehavior;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.customerOf(context);
    return Text(
      l10n.customerText(english),
      locale: l10n.locale,
      style: l10n.isTamil
          ? (style ?? const TextStyle()).copyWith(
              fontFamilyFallback: [
                'NearFixNotoTamil',
                ...?style?.fontFamilyFallback,
              ],
            )
          : style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      textScaler: textScaler,
      textHeightBehavior: textHeightBehavior,
      semanticsLabel: semanticsLabel == null ? null : l10n.customerText(semanticsLabel!),
    );
  }
}

/// Supported locale notifier that updates the entire application's locale reactively.
class NearFixLocaleNotifier {
  static final ValueNotifier<Locale> localeNotifier =
      ValueNotifier<Locale>(_initialLocale());

  static Locale get currentLocale => localeNotifier.value;

  static Locale _initialLocale() {
    final language = DemoAccountSettingsStore.selectedLanguage;
    return languageToLocale(language);
  }

  static Locale languageToLocale(String language) {
    if (language.startsWith('සිංහල') || language == 'si') {
      return const Locale('si');
    }
    if (language.startsWith('தமிழ்') || language == 'ta') {
      return const Locale('ta');
    }
    return const Locale('en');
  }

  static String localeToLanguage(Locale locale) {
    switch (locale.languageCode) {
      case 'si':
        return 'සිංහල (Sinhala)';
      case 'ta':
        return 'தமிழ் (Tamil)';
      default:
        return 'English';
    }
  }

  static void setLocale(Locale newLocale) {
    localeNotifier.value = newLocale;
    NearFixLocalizations._current = NearFixLocalizations(newLocale);
    DemoAccountSettingsStore.selectedLanguage = localeToLanguage(newLocale);
  }

  static void setLanguage(String language) {
    final loc = languageToLocale(language);
    setLocale(loc);
  }

  static void reset() {
    setLocale(const Locale('en'));
  }
}

/// Complete Trilingual Localizations for NearFix Provider App.
/// Supports English (en), Sinhala (si), and Tamil (ta).
class NearFixLocalizations {
  final Locale locale;

  NearFixLocalizations(this.locale);

  static NearFixLocalizations _current =
      NearFixLocalizations(NearFixLocaleNotifier.currentLocale);

  static NearFixLocalizations get current => _current;

  static NearFixLocalizations of([BuildContext? context]) {
    if (context != null) {
      final loc =
          Localizations.of<NearFixLocalizations>(context, NearFixLocalizations);
      if (loc != null) {
        _current = loc;
        return loc;
      }
      final app = context.findAncestorWidgetOfExactType<MaterialApp>();
      if (app?.locale != null) {
        _current = NearFixLocalizations(app!.locale!);
        return _current;
      }
      final locale = Localizations.maybeLocaleOf(context);
      if (locale != null && locale.languageCode != 'en') {
        _current = NearFixLocalizations(locale);
        return _current;
      }
    }
    final storeLang = DemoAccountSettingsStore.selectedLanguage;
    final storeLocale = NearFixLocaleNotifier.languageToLocale(storeLang);
    if (_current.locale != storeLocale) {
      _current = NearFixLocalizations(storeLocale);
    }
    return _current;
  }

  static const LocalizationsDelegate<NearFixLocalizations> delegate =
      _NearFixLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('si'),
    Locale('ta'),
  ];

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = [
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  String get languageCode => locale.languageCode;
  bool get isSinhala => languageCode == 'si';
  bool get isTamil => languageCode == 'ta';

  static NearFixLocalizations customerOf(BuildContext context) =>
      NearFixLocalizations(NearFixCustomerLocaleScope.of(context).value);

  String get customerLanguageName => isTamil ? 'தமிழ் (Tamil)' : 'English (EN)';

  String customerProviderResults(int count, String category, String location) =>
      isTamil
      ? '$location அருகில் ${customerText(category)} சேவைக்கு $count சரிபார்க்கப்பட்ட நிபுணர்கள் கிடைத்துள்ளனர்.'
      : 'We found $count verified professionals for $category near $location.';

  String customerNearbyProviders(int count) => isTamil
      ? 'அருகில் $count சேவை வழங்குநர்கள்'
      : '$count ${count == 1 ? "provider" : "providers"} nearby';

  String customerReviewsCount(int count) =>
      isTamil ? '($count மதிப்புரைகள்)' : '($count reviews)';

  /// Looks up a customer UI label only. The original text is the English fallback.
  String customerText(String english) {
    if (!isTamil) return english;
    return switch (english) {
      'Home' => home,
      'Profile' => profile,
      'Back' => back,
      'Cancel' => cancel,
      'Save' => save,
      'Save Changes' => saveChanges,
      'Language' => language,
      'Save Language' => saveLanguage,
      'Notifications' => notifications,
      'Change Password' => changePassword,
      'Current Password' => currentPassword,
      _ => _customerTamil[english] ?? english,
    };
  }

  // --- Common / Navigation ---
  String get home => isTamil
      ? 'முகப்பு'
      : (isSinhala ? 'මුල් පිටුව' : 'Home');
  String get jobs => isTamil
      ? 'பணிகள்'
      : (isSinhala ? 'රැකියා' : 'Jobs');
  String get myJobs => isTamil
      ? 'எனது பணிகள்'
      : (isSinhala ? 'මගේ රැකියා' : 'My Jobs');
  String get profile => isTamil
      ? 'சுயவிவரம்'
      : (isSinhala ? 'පැතිකඩ' : 'Profile');
  String get back => isTamil
      ? 'பின்செல்'
      : (isSinhala ? 'ආපසු' : 'Back');
  String get cancel => isTamil
      ? 'ரத்துசெய்'
      : (isSinhala ? 'අවලංගු කරන්න' : 'Cancel');
  String get save => isTamil
      ? 'சேமிக்கவும்'
      : (isSinhala ? 'සුරකින්න' : 'Save');
  String get saveChanges => isTamil
      ? 'மாற்றங்களைச் சேமிக்கவும்'
      : (isSinhala ? 'වෙනස්කම් සුරකින්න' : 'Save Changes');
  String get viewAll => isTamil
      ? 'அனைத்தையும் பார்க்க'
      : (isSinhala ? 'සියල්ල බලන්න' : 'View All');
  String get viewDetails => isTamil
      ? 'விவரங்களைப் பார்க்க'
      : (isSinhala ? 'විස්තර බලන්න' : 'View Details');
  String get notifications => isTamil
      ? 'அறிவிப்புகள்'
      : (isSinhala ? 'දැනුම්දීම්' : 'Notifications');
  String get done => isTamil
      ? 'முடிந்தது'
      : (isSinhala ? 'අවසන්' : 'Done');

  // --- Provider Dashboard ---
  String get providerDashboard => isTamil
      ? 'சேவை வழங்குநர் முகப்புப்பலகை'
      : (isSinhala ? 'සේවා සපයන්නාගේ පුවරුව' : 'Provider Dashboard');
  String get dashboardSubtitle => isTamil
      ? 'உங்கள் பணிகளை நிர்வகித்து வியாபாரத்தை வளர்க்கவும்'
      : (isSinhala
          ? 'ඔබේ රැකියා කළමනාකරණය කර ව්‍යාපාරය දියුණු කරගන්න'
          : 'Manage your jobs and grow your business');
  String get verifiedProvider => isTamil
      ? 'சரிபார்க்கப்பட்ட வழங்குநர்'
      : (isSinhala ? 'තහවුරු කළ සේවා සපයන්නා' : 'Verified Provider');
  String get statNewRequests => isTamil
      ? 'புதிய கோரிக்கைகள்'
      : (isSinhala ? 'නව ඉල්ලීම්' : 'New Requests');
  String get badgeNew => isTamil
      ? 'புதியது'
      : (isSinhala ? 'නව' : 'NEW');
  String get statActiveJobs => isTamil
      ? 'செயலில் உள்ள பணிகள்'
      : (isSinhala ? 'ක්‍රියාකාරී රැකියා' : 'Active Jobs');
  String get badgeActive => isTamil
      ? 'செயலில்'
      : (isSinhala ? 'ක්‍රියාකාරී' : 'ACTIVE');
  String get statEarnings => isTamil
      ? 'வருமானம்'
      : (isSinhala ? 'ඉපැයීම්' : 'Earnings');
  String get badgeThisMonth => isTamil
      ? 'இந்த மாதம்'
      : (isSinhala ? 'මෙම මස' : 'THIS MONTH');
  String get statRating => isTamil
      ? 'மதிப்பீடுகள் மற்றும் கருத்துகள்'
      : (isSinhala ? 'ශ්‍රේණිගත කිරීම් සහ සමාලෝචන' : 'Ratings & Reviews');
  String get badgeRating => isTamil
      ? 'மதிப்பீடு'
      : (isSinhala ? 'ශ්‍රේණිගතය' : 'RATING');
  String reviewsCount(int count) => isTamil
      ? '($count மதிப்புரைகள்)'
      : (isSinhala ? '($count සමාලෝචන)' : '($count reviews)');
  String get upcomingToday => isTamil
      ? 'இன்று வரவிருப்பவை'
      : (isSinhala ? 'අද ඉදිරියට ඇති දේ' : 'Upcoming Today');
  String get noUpcomingJobsToday => isTamil
      ? 'இன்று வரவிருக்கும் பணிகள் எதுவும் இல்லை'
      : (isSinhala ? 'අද ඉදිරියට එන රැකියා නොමැත' : 'No upcoming jobs today');
  String get totalUpcomingJobs => isTamil
      ? 'மொத்த வரவிருக்கும் பணிகள்'
      : (isSinhala ? 'මුළු ඉදිරියට එන රැකියා' : 'Total Upcoming Jobs');
  String upcomingJobsCount(int count) => isTamil
      ? '$count வரவிருக்கும் பணிகள்'
      : (isSinhala ? 'ඉදිරියට එන රැකියා $count' : '$count Upcoming Jobs');
  String get statusConfirmed => isTamil
      ? 'உறுதிப்படுத்தப்பட்டது'
      : (isSinhala ? 'තහවුරු කර ඇත' : 'Confirmed');
  String get statusInProgress => isTamil
      ? 'செயலில் உள்ளது'
      : (isSinhala ? 'ක්‍රියාත්මකයි' : 'In Progress');
  String get statusCompleted => isTamil
      ? 'முடிந்தது'
      : (isSinhala ? 'සම්පූර්ණයි' : 'Completed');
  String get statusCancelled => isTamil
      ? 'ரத்து செய்யப்பட்டது'
      : (isSinhala ? 'අවලංගුයි' : 'Cancelled');

  // --- My Jobs Filters & Empty States ---
  String get filterConfirmed => statusConfirmed;
  String get filterInProgress => statusInProgress;
  String get filterCompleted => statusCompleted;
  String get filterCancelled => statusCancelled;

  String get noJobsAll => isTamil
      ? 'பணிகள் எதுவும் காணப்படவில்லை'
      : (isSinhala ? 'රැකියා කිසිවක් හමු නොවීය' : 'No jobs found');
  String get noJobsConfirmed => isTamil
      ? 'உறுதிப்படுத்தப்பட்ட பணிகள் எதுவும் இல்லை'
      : (isSinhala ? 'තහවුරු කළ රැකියා නොමැත' : 'No confirmed jobs');
  String get noJobsInProgress => isTamil
      ? 'செயலில் உள்ள பணிகள் எதுவும் இல்லை'
      : (isSinhala ? 'ක්‍රියාත්මක රැකියා නොමැත' : 'No jobs in progress');
  String get noJobsCompleted => isTamil
      ? 'முடிவடைந்த பணிகள் எதுவும் இல்லை'
      : (isSinhala ? 'සම්පූර්ණ කළ රැකියා නොමැත' : 'No completed jobs');
  String get noJobsCancelled => isTamil
      ? 'ரத்து செய்யப்பட்ட பணிகள் எதுவும் இல்லை'
      : (isSinhala ? 'අවලංගු කළ රැකියා නොමැත' : 'No cancelled jobs');
  String get activeJobsViewActiveNotice => isTamil
      ? 'செயலில் உள்ள பணிகளைக் காட்டுகிறது'
      : (isSinhala ? 'ක්‍රියාකාරී රැකියා පෙන්වයි' : 'Showing Active Jobs');

  // --- Bottom Nav Jobs (Schedule & History) ---
  String get jobsScheduleSubtitle => isTamil
      ? 'உங்கள் பணி அட்டவணை மற்றும் வரலாற்று விவரங்களை நிர்வகிக்கவும்'
      : (isSinhala
          ? 'ඔබගේ කාලසටහන සහ රැකියා ඉතිහාසය කළමනාකරණය කරන්න'
          : 'Manage your schedule and job history');
  String get searchJobs => isTamil
      ? 'பணிகளைத் தேடுங்கள்'
      : (isSinhala ? 'රැකියා සොයන්න' : 'Search Jobs');
  String get searchJobsHint => isTamil
      ? 'சேவை, இடம் அல்லது நிலை மூலம் தேடுங்கள்...'
      : (isSinhala
          ? 'සේවාව, ස්ථානය හෝ තත්ත්වය අනුව සොයන්න...'
          : 'Search by service, location, or status...');
  String get calendarToday => isTamil
      ? 'இன்று'
      : (isSinhala ? 'අද' : 'Today');
  String get tabSchedule => isTamil
      ? 'அட்டவணை'
      : (isSinhala ? 'කාලසටහන' : 'Schedule');
  String get tabUpcoming => isTamil
      ? 'வரவிருப்பவை'
      : (isSinhala ? 'ඉදිරියට එන' : 'Upcoming');
  String get tabHistory => isTamil
      ? 'வரலாறு'
      : (isSinhala ? 'ඉතිහාසය' : 'History');
  String get todaysSchedule => isTamil
      ? 'இன்றைய அட்டவணை'
      : (isSinhala ? 'අද කාලසටහන' : "Today's Schedule");
  String get noJobsScheduledDate => isTamil
      ? 'இந்த தேதியில் திட்டமிடப்பட்ட பணிகள் எதுவும் இல்லை'
      : (isSinhala
          ? 'මෙම දිනය සඳහා සැලසුම් කළ රැකියා නොමැත'
          : 'No jobs scheduled for this date');
  String get noUpcomingJobs => isTamil
      ? 'வரவிருக்கும் பணிகள் எதுவும் இல்லை'
      : (isSinhala ? 'ඉදිරියට එන රැකියා නොමැත' : 'No upcoming jobs');
  String get noJobHistory => isTamil
      ? 'பணி வரலாறு எதுவும் இல்லை'
      : (isSinhala ? 'රැකියා ඉතිහාසයක් නොමැත' : 'No job history');
  String jobsCountBadge(int count) => isTamil
      ? (count == 1 ? '1 பணி' : '$count பணிகள்')
      : (isSinhala
          ? (count == 1 ? 'රැකියා 1' : 'රැකියා $count')
          : (count == 1 ? '1 Job' : '$count Jobs'));

  // --- Customer Location & Contact (Job Details) ---
  String get customerLocation => isTamil
      ? 'வாடிக்கையாளர் இடம்'
      : (isSinhala ? 'පාරිභෝගික ස්ථානය' : 'Customer Location');
  String get locationLockedBeforeConfirmation => isTamil
      ? 'முன்பதிவு உறுதிப்படுத்தப்பட்ட பின்னரே வாடிக்கையாளரின் இடம் கிடைக்கும்.'
      : (isSinhala
          ? 'වෙන්කරවා ගැනීම තහවුරු කළ පසු පාරිභෝගික ස්ථානය ලබා ගත හැක.'
          : 'Customer location will be available after booking confirmation.');
  String get getDirections => isTamil
      ? 'திசைகளைப் பெறுங்கள்'
      : (isSinhala ? 'දිශාවන් ලබා ගන්න' : 'Get Directions');
  String get contactCustomer => isTamil
      ? 'வாடிக்கையாளரைத் தொடர்புகொள்ளவும்'
      : (isSinhala ? 'පාරිභෝගිකයා අමතන්න' : 'Contact Customer');
  String get chatWithCustomer => isTamil
      ? 'வாடிக்கையாளருடன் அரட்டையடிக்கவும்'
      : (isSinhala ? 'පාරිභෝගිකයා සමඟ කතාබස් කරන්න' : 'Chat with Customer');
  String get landmarkLabel => isTamil
      ? 'அடையாளக் குறி'
      : (isSinhala ? 'සලකුණ' : 'Landmark');
  String get fullAddressLabel => isTamil
      ? 'முழு சேவை முகவரி'
      : (isSinhala ? 'සම්පූර්ණ සේවා ලිපිනය' : 'Full Service Address');
  String get errLocationUnavailable => isTamil
      ? 'சேவை இட விவரங்கள் தற்போது கிடைக்கவில்லை.'
      : (isSinhala
          ? 'සේවා ස්ථාන විස්තර දැනට ලබා ගත නොහැක.'
          : 'Customer service location details unavailable.');
  String get errContactUnavailable => isTamil
      ? 'வாடிக்கையாளர் தொடர்பு விவரங்கள் தற்போது கிடைக்கவில்லை.'
      : (isSinhala
          ? 'පාරිභෝගික සම්බන්ධතා විස්තර දැනට ලබා ගත නොහැක.'
          : 'Customer contact details are currently unavailable.');
  String get unauthorizedAccess => isTamil
      ? 'அங்கீகரிக்கப்படாத அணுகல்: நீங்கள் இந்தப் பணிக்கு ஒதுக்கப்பட்ட வழங்குநர் அல்ல.'
      : (isSinhala
          ? 'අනවසර ප්‍රවේශය: ඔබ මෙම වෙන්කිරීම සඳහා පවරා ඇති සේවාදායකයා නොවේ.'
          : 'Unauthorized: You are not the assigned provider for this booking.');
  String get cancelledAccessRestricted => isTamil
      ? 'அணுகல் கட்டுப்படுத்தப்பட்டது: இந்த சேவை கோரிக்கை ரத்து செய்யப்பட்டுள்ளது.'
      : (isSinhala
          ? 'ප්‍රවේශය සීමා කර ඇත: මෙම සේවා ඉල්ලීම අවලංගු කර ඇත.'
          : 'Access restricted: This service booking has been cancelled.');

  // --- Provider Profile ---
  String get providerProfile => isTamil
      ? 'சேவை வழங்குநர் சுயவிவரம்'
      : (isSinhala ? 'සේවා සපයන්නාගේ පැතිකඩ' : 'Provider Profile');
  String get editProfile => isTamil
      ? 'சுயவிவரத்தைத் திருத்து'
      : (isSinhala ? 'පැතිකඩ සංස්කරණය' : 'Edit Profile');
  String get myServices => isTamil
      ? 'எனது சேவைகள்'
      : (isSinhala ? 'මගේ සේවාවන්' : 'My Services');
  String get myServicesSubtitle => isTamil
      ? 'வழங்கப்படும் சேவைகள் மற்றும் திறன்களை நிர்வகிக்கவும்'
      : (isSinhala
          ? 'ලබා දෙන සේවාවන් සහ කුසලතා කළමනාකරණය කරන්න'
          : 'Manage services and skills offered');
  String get serviceArea => isTamil
      ? 'சேவை பகுதி'
      : (isSinhala ? 'සේවා ප්‍රදේශය' : 'Service Area');
  String get serviceAreaSubtitle => isTamil
      ? 'சேவை எல்லை ஆரம் மற்றும் செயலில் உள்ள பகுதிகள்'
      : (isSinhala
          ? 'සේවා ආවරණ සීමාව සහ සක්‍රිය කලාප'
          : 'Coverage radius and active zones');
  String get availability => isTamil
      ? 'பணி நேரம்'
      : (isSinhala ? 'ලබා ගත හැකි වේලාවන්' : 'Availability');
  String get availabilitySubtitle => isTamil
      ? 'வேலை நாட்கள், நேரம் மற்றும் விடுப்பு'
      : (isSinhala
          ? 'වැඩ කරන දින, වේලාවන් සහ නිවාඩු'
          : 'Working days, hours & time off');
  String get accountSettings => isTamil
      ? 'கணக்கு அமைப்புகள்'
      : (isSinhala ? 'ගිණුම් සැකසීම්' : 'Account Settings');
  String get accountSettingsSubtitle => isTamil
      ? 'பாதுகாப்பு, விருப்பத்தேர்வுகள், மொழி மற்றும் வெளியேறுதல்'
      : (isSinhala
          ? 'ආරක්ෂාව, මනාප, භාෂාව සහ ඉවත් වීම'
          : 'Security, preferences, language and logout');

  // --- Edit Profile ---
  String get changePhoto => isTamil
      ? 'புகைப்படத்தை மாற்றவும்'
      : (isSinhala ? 'ඡායාරූපය වෙනස් කරන්න' : 'Change Photo');
  String get changeProfilePhoto => isTamil
      ? 'சுயவிவரப் புகைப்படத்தை மாற்றவும்'
      : (isSinhala ? 'පැතිකඩ ඡායාරූපය වෙනස් කරන්න' : 'Change Profile Photo');
  String get fullName => isTamil
      ? 'முழு பெயர்'
      : (isSinhala ? 'සම්පූර්ණ නම' : 'Full Name');
  String get fullNameHint => isTamil
      ? 'உங்கள் முழு பெயரை உள்ளிடவும்'
      : (isSinhala ? 'ඔබේ සම්පූර්ණ නම ඇතුළත් කරන්න' : 'Enter your full name');
  String get aboutMe => isTamil
      ? 'என்னைப் பற்றி'
      : (isSinhala ? 'මා ගැන' : 'About Me');
  String get aboutMeHint => isTamil
      ? 'உங்கள் அனுபவம் மற்றும் சிறப்புத் திறன்களை விவரிக்கவும்'
      : (isSinhala
          ? 'ඔබගේ පළපුරුද්ද සහ විශේෂතා විස්තර කරන්න'
          : 'Describe your experience and specialties');
  String get professionalBio => isTamil
      ? 'தொழில்முறை சுயவிவரக்குறிப்பு'
      : (isSinhala ? 'වෘත්තීය විස්තරය' : 'Professional Bio');
  String get professionalBioHint => isTamil
      ? 'உங்கள் அனுபவம் மற்றும் சிறப்புத் திறன்களை விவரிக்கவும்'
      : (isSinhala
          ? 'ඔබගේ පළපුරුද්ද සහ විශේෂතා විස්තර කරන්න'
          : 'Describe your experience and specialties');
  String get chooseFromGallery => isTamil
      ? 'கேலரியில் இருந்து தேர்ந்தெடுக்கவும்'
      : (isSinhala ? 'ගැලරියෙන් තෝරන්න' : 'Choose from Gallery');
  String get takePhoto => isTamil
      ? 'புகைப்படம் எடுக்கவும்'
      : (isSinhala ? 'ඡායාරූපයක් ගන්න' : 'Take Photo');
  String get removeCurrentPhoto => isTamil
      ? 'தற்போதைய புகைப்படத்தை நீக்கவும்'
      : (isSinhala ? 'වත්මන් ඡායාරූපය ඉවත් කරන්න' : 'Remove Current Photo');

  // --- My Services ---
  String get selectServicesHero => isTamil
      ? 'நீங்கள் வழங்கும் சேவைகளைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala
          ? 'ඔබ සපයන සේවාවන් තෝරන්න'
          : 'Select Your Services');
  String get yearsOfExperience => isTamil
      ? 'அனுபவ ஆண்டுகள்'
      : (isSinhala ? 'පළපුරුදු වසර ගණන' : 'Years of Experience');
  String get shortBioNotes => isTamil
      ? 'சுருக்கமான சுயவிவரம் / குறிப்புகள்'
      : (isSinhala ? 'කෙටි විස්තරය / සටහන්' : 'Short Bio / Notes');
  String get shortBioHint => isTamil
      ? 'வாடிக்கையாளர்களுக்கு உங்கள் திறன்கள் மற்றும் அனுபவத்தைப் பற்றி பகிருங்கள்'
      : (isSinhala
          ? 'පාරිභෝගිකයින්ට ඔබේ කුසලතා සහ පළපුරුද්ද ගැන කියන්න'
          : 'Tell customers about your skills and experience');
  String get saveServices => isTamil
      ? 'சேவைகளைச் சேமிக்கவும்'
      : (isSinhala ? 'සේවාවන් සුරකින්න' : 'Save Services');
  String get errSelectAtLeastOneService => isTamil
      ? 'குறைந்தது ஒரு சேவையையாவது தேர்ந்தெடுக்கவும்.'
      : (isSinhala
          ? 'කරුණාකර අවම වශයෙන් එක් සේවාවක්වත් තෝරන්න.'
          : 'Please select at least one service.');
  String get msgServicesSavedSuccess => isTamil
      ? 'சேவைகள் வெற்றிகரமாக புதுப்பிக்கப்பட்டன'
      : (isSinhala
          ? 'සේවාවන් සාර්ථකව යාවත්කාලීන කරන ලදී'
          : 'Services updated successfully');
  String get errSaveServicesFailed => isTamil
      ? 'சேவைகளைச் சேமிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.'
      : (isSinhala
          ? 'සේවාවන් සුරැකීමට නොහැකි විය. කරුණාකර නැවත උත්සාහ කරන්න.'
          : 'Unable to save your services. Please try again.');
  String get noServicesInApprovedCategory => isTamil
      ? 'உங்கள் அங்கீகரிக்கப்பட்ட பிரிவில் தற்போது சேவைகள் எதுவும் இல்லை.'
      : (isSinhala
          ? 'ඔබගේ අනුමත කාණ්ඩයේ දැනට සේවාවන් කිසිවක් නැත.'
          : 'No services are available in your approved category yet.');
  String get chooseServicesFromApprovedCategory => isTamil
      ? 'உங்கள் அங்கீகரிக்கப்பட்ட பிரிவில் நீங்கள் வழங்கும் சேவைகளைத் தேர்ந்தெடுக்கவும். வாடிக்கையாளர்கள் இவற்றை மட்டுமே முன்பதிவு செய்ய முடியும்.'
      : (isSinhala
          ? 'ඔබගේ අනුමත කාණ්ඩයේ ඔබ සපයන සේවාවන් තෝරන්න. පාරිභෝගිකයින්ට වෙන්කළ හැක්කේ මේවා පමණි.'
          : 'Choose the services you offer in your approved category. Customers can book only these.');
  String get providerHasNoServicesYet => isTamil
      ? 'இந்த சேவை வழங்குநர் இன்னும் சேவைகள் எதையும் சேர்க்கவில்லை.'
      : (isSinhala
          ? 'මෙම සේවා සපයන්නා තවම සේවාවන් කිසිවක් එක් කර නැත.'
          : 'This provider has not added any services yet.');
  String get selectOneProviderService => isTamil
      ? 'இந்த சேவை வழங்குநரின் சேவைகளில் ஒன்றைத் தேர்ந்தெடுக்கவும்.'
      : (isSinhala
          ? 'කරුණාකර මෙම සේවා සපයන්නාගේ සේවාවන්ගෙන් එකක් තෝරන්න.'
          : "Please choose one of this provider's services.");
  String get providerNotAvailableForBooking => isTamil
      ? 'இந்த சேவை வழங்குநர் இப்போது கிடைக்கவில்லை. பின்னர் முயற்சிக்கவும் அல்லது வேறொருவரைத் தேர்ந்தெடுக்கவும்.'
      : (isSinhala
          ? 'මෙම සේවා සපයන්නා දැන් ලබා ගත නොහැක. පසුව උත්සාහ කරන්න හෝ වෙනත් අයෙකු තෝරන්න.'
          : 'This provider is not available right now. Please try again later or choose another provider.');

  // --- Transport Fees (My Services) ---
  String get transportFees => isTamil
      ? 'போக்குவரத்து கட்டணங்கள்'
      : (isSinhala ? 'ප්‍රවාහන ගාස්තු' : 'Transport Fees');
  String get transportFeeSettings => isTamil
      ? 'போக்குவரத்து கட்டண அமைப்புகள்'
      : (isSinhala ? 'ප්‍රවාහන ගාස්තු සැකසුම්' : 'Transport Fee Settings');
  String get transportFeeSettingsSubtitle => isTamil
      ? 'வாடிக்கையாளர் முன்பதிவுகளுக்கு பயணக் கட்டணம் எவ்வாறு கணக்கிடப்படுகிறது என்பதை உள்ளமைக்கவும்'
      : (isSinhala
          ? 'පාරිභෝගික වෙන්කිරීම් සඳහා ප්‍රවාහන ගාස්තු ගණනය කරන ආකාරය සකසන්න'
          : 'Configure how travel charges are calculated for customer bookings');
  String get freeTransport => isTamil
      ? 'இலவச போக்குவரத்து'
      : (isSinhala ? 'නොමිලේ ප්‍රවාහනය' : 'Free Transport');
  String get freeTransportSubtitle => isTamil
      ? 'போக்குவரத்துக் கட்டணம் இல்லை.'
      : (isSinhala ? 'ප්‍රවාහන ගාස්තු නොමැත.' : 'No transport charges.');
  String get fixedFee => isTamil
      ? 'நிலையான கட்டணம்'
      : (isSinhala ? 'ස්ථාවර ගාස්තුව' : 'Fixed Fee');
  String get fixedFeeSubtitle => isTamil
      ? 'LKR இல் நிலையான போக்குவரத்துக் கட்டணம்.'
      : (isSinhala
          ? 'LKR වලින් ස්ථාවර ප්‍රවාහන ගාස්තුව.'
          : 'Provider enters a fixed transport charge in LKR.');
  String get distanceBasedFee => isTamil
      ? 'தூரம் சார்ந்த கட்டணம்'
      : (isSinhala ? 'දුර පදනම් කරගත් ගාස්තුව' : 'Distance-Based Fee');
  String get distanceBasedFeeSubtitle => isTamil
      ? 'பயண தூரத்தின் அடிப்படையில் போக்குவரத்துக் கட்டணங்கள்.'
      : (isSinhala
          ? 'ගමන් දුර පදනම් කරගත් ප්‍රවාහන ගාස්තු.'
          : 'Transport charges based on travel distance.');
  String get transportRateManagedByAdmin => isTamil
      ? 'போக்குவரத்து விகிதம் நிர்வாகத்தால் நிர்வகிக்கப்படுகிறது.'
      : (isSinhala
          ? 'ප්‍රවාහන අනුපාතය පරිපාලක විසින් කළමනාකරණය කරනු ලැබේ.'
          : 'Transport rate is managed by Admin.');
  String get unsupportedFixedFeeNotice => isTamil
      ? 'நிலையான கட்டணம் இனி ஆதரிக்கப்படாது. இலவச போக்குவரத்து அல்லது தூரம் சார்ந்த கட்டணத்தைத் தேர்ந்தெடுக்கவும்.'
      : (isSinhala
          ? 'ස්ථාවර ගාස්තුව තවදුරටත් සහාය නොදක්වයි. කරුණාකර නොමිලේ ප්‍රවාහනය හෝ දුර පදනම් කරගත් ගාස්තුව තෝරන්න.'
          : 'Fixed fee option is no longer supported. Please select Free Transport or Distance-Based Fee.');
  String get transportRateUnavailable => isTamil
      ? 'போக்குவரத்து விகிதம் கிடைக்கவில்லை'
      : (isSinhala
          ? 'ප්‍රවාහන අනුපාතය ලබා ගත නොහැක'
          : 'Transport rate unavailable');
  String get fixedTransportFeeLabel => isTamil
      ? 'நிலையான போக்குவரத்துக் கட்டணம் (LKR)'
      : (isSinhala ? 'ස්ථාවර ප්‍රවාහන ගාස්තුව (LKR)' : 'Fixed Transport Fee (LKR)');
  String get baseTransportFeeLabel => isTamil
      ? 'அடிப்படை போக்குவரத்துக் கட்டணம் (LKR)'
      : (isSinhala ? 'මූලික ප්‍රවාහන ගාස්තුව (LKR)' : 'Base Transport Fee (LKR)');
  String get chargePerKmLabel => isTamil
      ? 'கிலோமீட்டருக்கான கட்டணம் (LKR/km)'
      : (isSinhala ? 'කිලෝමීටරයකට ගාස්තුව (LKR/km)' : 'Charge per Kilometre (LKR/km)');
  String get previewDistance => isTamil
      ? 'மாதிரி தூரம் (முன்னோட்டம்)'
      : (isSinhala ? 'ආදර්ශ දුර (පෙරදසුන)' : 'Example Distance (Preview)');
  String get previewDistanceNote => isTamil
      ? 'முன்னோட்டக் கணக்கீட்டிற்கு மட்டுமே. உண்மையான பயண தூரம் முன்பதிவு அடிப்படையில் கணக்கிடப்படும்.'
      : (isSinhala
          ? 'පෙරදසුන් ගණනය සඳහා පමණි. සත්‍ය ගමන් දුර එක් එක් වෙන්කරවා ගැනීම අනුව තීරණය වේ.'
          : 'Preview calculation only. Actual customer travel distance is determined per booking.');
  String get estimatedTransportFee => isTamil
      ? 'மதிப்பிடப்பட்ட போக்குவரத்துக் கட்டணம்'
      : (isSinhala ? 'ඇස්තමේන්තුගත ප්‍රවාහන ගාස්තුව' : 'Estimated Transport Fee');
  String get saveTransportFees => isTamil
      ? 'போக்குவரத்து கட்டணங்களைச் சேமிக்கவும்'
      : (isSinhala ? 'ප්‍රවාහන ගාස්තු සුරකින්න' : 'Save Transport Fees');
  String get msgTransportFeesSavedSuccess => isTamil
      ? 'போக்குவரத்து கட்டணங்கள் வெற்றிகரமாக சேமிக்கப்பட்டன'
      : (isSinhala
          ? 'ප්‍රවාහන ගාස්තු සාර්ථකව සුරකින ලදී'
          : 'Transport fees saved successfully');
  String get transportFeeHelpPaidOnly => isTamil
      ? 'போக்குவரத்துக் கட்டணங்கள் கட்டண NearFix சேவைகளுக்கு மட்டுமே பொருந்தும்; RescueLink LK மனிதாபிமான உதவிக்கு ஒருபோதும் விதிக்கப்படாது.'
      : (isSinhala
          ? 'ප්‍රවාහන ගාස්තු අදාළ වන්නේ ගෙවීම් සහිත NearFix සේවාවන් සඳහා පමණක් වන අතර RescueLink LK මානුෂීය සහනාධාර සඳහා කිසි විටෙකත් අය නොකෙරේ.'
          : 'Transport fees apply only to paid NearFix services and are never charged for RescueLink LK humanitarian assistance.');
  String get localSimulationNotice => isTamil
      ? 'தற்போதைய அமர்விற்கு உள்நாட்டில் சேமிக்கப்பட்டது (பின்னணி ஒத்திசைவு நிலுவையில் உள்ளது)'
      : (isSinhala
          ? 'වත්මන් සැසිය සඳහා සුරකින ලදී (පසුපස සමමුහුර්තකරණය සිදුවෙමින් පවතී)'
          : 'Locally saved for current session (backend sync pending)');
  String get errInvalidAmount => isTamil
      ? 'செல்லுபடியான நேர்மறை தொகையை உள்ளிடவும்.'
      : (isSinhala
          ? 'කරුණාකර වලංගු ධන මුදලක් ඇතුළත් කරන්න.'
          : 'Please enter a valid positive amount.');
  String get errEmptyAmount => isTamil
      ? 'தேவையான கட்டணத் தொகையை உள்ளிடவும்.'
      : (isSinhala
          ? 'කරුණාකර අවශ්‍ය ගාස්තු මුදල ඇතුළත් කරන්න.'
          : 'Please enter the required transport fee.');

  String serviceTitle(String key) {
    switch (key) {
      case 'Plumbing':
        return isTamil ? 'பிளம்பிங்' : (isSinhala ? 'නල කාර්මික' : 'Plumbing');
      case 'Electrical Work':
        return isTamil ? 'மின்சார வேலை' : (isSinhala ? 'විදුලි වැඩ' : 'Electrical Work');
      case 'AC Service & Repair':
        return isTamil
            ? 'ஏசி சேவை மற்றும் பழுதுபார்ப்பு'
            : (isSinhala ? 'වායුසමීකරණ සේවා සහ අලුත්වැඩියාව' : 'AC Service & Repair');
      case 'Home Appliances':
        return isTamil ? 'வீட்டு உபகரணங்கள்' : (isSinhala ? 'ගෘහ උපකරණ' : 'Home Appliances');
      case 'Carpentry':
        return isTamil ? 'தச்சு வேலை' : (isSinhala ? 'වඩු වැඩ' : 'Carpentry');
      case 'Painting':
        return isTamil ? 'வண்ணம் பூசுதல்' : (isSinhala ? 'තීන්ත ආලේප කිරීම' : 'Painting');
      case 'Washing Machine Repair':
        return isTamil
            ? 'சலவை இயந்திர பழுதுபார்ப்பு'
            : (isSinhala ? 'රෙදි සෝදන යන්ත්‍ර අලුත්වැඩියාව' : 'Washing Machine Repair');
      case 'Door Lock Repair':
        return isTamil
            ? 'கதவு பூட்டு பழுதுபார்ப்பு'
            : (isSinhala ? 'දොර අගුළු අලුත්වැඩියාව' : 'Door Lock Repair');
      case 'Locksmith Service':
        return isTamil
            ? 'பூட்டு பழுதுபார்க்கும் சேவை'
            : (isSinhala ? 'යතුරු අලුත්වැඩියා සේවාව' : 'Locksmith Service');
      default:
        return key;
    }
  }

  // --- Service Area ---
  String get setCoverageAreaHero => isTamil
      ? 'உங்கள் சேவை எல்லையை அமைக்கவும்'
      : (isSinhala
          ? 'ඔබේ සේවා ආවරණ සීමාව සකසන්න'
          : 'Set your coverage area');
  String get serviceRadius => isTamil
      ? 'சேவை எல்லை ஆரம்'
      : (isSinhala ? 'සේවා ආවරණ සීමාව' : 'Service Radius');
  String get selectedAreas => isTamil
      ? 'தேர்ந்தெடுக்கப்பட்ட பகுதிகள்'
      : (isSinhala ? 'තෝරාගත් ප්‍රදේශ' : 'Selected Areas');
  String get addArea => isTamil
      ? 'பகுதியைச் சேர்க்க'
      : (isSinhala ? 'ප්‍රදේශයක් එක් කරන්න' : 'Add Area');
  String get addServiceAreaDialogTitle => isTamil
      ? 'சேவை பகுதியைச் சேர்க்கவும்'
      : (isSinhala ? 'සේවා ප්‍රදේශයක් එක් කරන්න' : 'Add Service Area');
  String get areaNameHint => isTamil
      ? 'பகுதியின் பெயர்'
      : (isSinhala ? 'ප්‍රදේශයේ නම' : 'Area Name');
  String get add => isTamil
      ? 'சேர்'
      : (isSinhala ? 'එක් කරන්න' : 'Add');
  String get saveArea => isTamil
      ? 'பகுதியைச் சேமிக்கவும்'
      : (isSinhala ? 'ප්‍රදේශය සුරකින්න' : 'Save Area');
  String get errSelectAtLeastOneArea => isTamil
      ? 'குறைந்தது ஒரு சேவை பகுதியையாவது தேர்ந்தெடுக்கவும்.'
      : (isSinhala
          ? 'කරුණාකර අවම වශයෙන් එක් සේවා ප්‍රදේශයක්වත් තෝරන්න.'
          : 'Please select at least one service area.');
  String get msgServiceAreaSavedSuccess => isTamil
      ? 'சேவை பகுதி வெற்றிகரமாக புதுப்பிக்கப்பட்டது'
      : (isSinhala
          ? 'සේවා ප්‍රදේශය සාර්ථකව යාවත්කාලීන කරන ලදී'
          : 'Service area updated successfully');

  // --- Availability ---
  String get setWorkingHoursHero => isTamil
      ? 'உங்கள் வேலை நேரத்தை அமைக்கவும்'
      : (isSinhala
          ? 'ඔබේ වැඩ කරන වේලාවන් සකසන්න'
          : 'Set your available time slots');
  String get workingDays => isTamil
      ? 'வேலை நாட்கள்'
      : (isSinhala ? 'වැඩ කරන දින' : 'Working Days');
  String daysActiveCount(int count) => isTamil
      ? '$count நாட்கள் செயலில்'
      : (isSinhala ? 'දින $countක් සක්‍රියයි' : '$count days active');
  String get workingHours => isTamil
      ? 'வேலை நேரம்'
      : (isSinhala ? 'වැඩ කරන වේලාවන්' : 'Working Hours');
  String get startTime => isTamil
      ? 'தொடக்க நேரம்'
      : (isSinhala ? 'ආරම්භක වේලාව' : 'Start Time');
  String get endTime => isTamil
      ? 'முடிவு நேரம்'
      : (isSinhala ? 'අවසන් වන වේලාව' : 'End Time');
  String get vacationMode => isTamil
      ? 'விடுமுறை முறை'
      : (isSinhala ? 'නිවාඩු ප්‍රකාරය' : 'Vacation Mode');
  String get vacationModeSubtitle => isTamil
      ? 'அனைத்து புதிய முன்பதிவு கோரிக்கைகளையும் தற்காலிகமாக இடைநிறுத்தவும்'
      : (isSinhala
          ? 'සියලුම නව වෙන්කිරීම් ඉල්ලීම් තාවකාලිකව නවත්වන්න'
          : 'Temporarily hide your profile from new booking requests.');
  String get emergencyPause => isTamil
      ? 'அவசர இடைநிறுத்தம்'
      : (isSinhala ? 'හදිසි විරාමය' : 'Emergency Pause');
  String get emergencyPauseSubtitle => isTamil
      ? 'அவசர காலங்களில் புதிய கோரிக்கைகள் வருவதை உடனடியாக நிறுத்தவும்.'
      : (isSinhala
          ? 'හදිසි අවස්ථාවකදී නව ඉල්ලීම් ලැබීම වහාම නවත්වන්න.'
          : 'Stop receiving new requests immediately (use in case of emergency).');
  String get saveAvailability => isTamil
      ? 'பணி நேர அமைப்புகளைச் சேமிக்கவும்'
      : (isSinhala ? 'ලබා ගත හැකි වේලාවන් සුරකින්න' : 'Save Availability');
  String get errSelectAtLeastOneDay => isTamil
      ? 'குறைந்தது ஒரு வேலை நாளையாவது தேர்ந்தெடுக்கவும்.'
      : (isSinhala
          ? 'කරුණාකර අවම වශයෙන් එක් වැඩ කරන දිනයක්වත් තෝරන්න.'
          : 'Please select at least one working day.');
  String get msgAvailabilitySavedSuccess => isTamil
      ? 'பணி நேர அமைப்புகள் வெற்றிகரமாக புதுப்பிக்கப்பட்டன'
      : (isSinhala
          ? 'ලබා ගත හැකි වේලාවන් සාර්ථකව යාවත්කාලීන කරන ලදී'
          : 'Availability settings updated successfully');

  // --- Account Settings ---
  String get changePassword => isTamil
      ? 'கடவுச்சொல்லை மாற்றவும்'
      : (isSinhala ? 'මුරපදය වෙනස් කරන්න' : 'Change Password');
  String get changePasswordSubtitle => isTamil
      ? 'உங்கள் கணக்கின் கடவுச்சொல்லைப் புதுப்பிக்கவும்'
      : (isSinhala
          ? 'ඔබේ ගිණුමේ මුරපදය යාවත්කාලීන කරන්න'
          : 'Update your account password');
  String get updatePhoneNumber => isTamil
      ? 'தொலைபேசி எண்ணைப் புதுப்பிக்கவும்'
      : (isSinhala
          ? 'දුරකථන අංකය යාවත්කාලීන කරන්න'
          : 'Update Phone Number');
  String get updatePhoneNumberSubtitle => isTamil
      ? 'உங்கள் தொடர்பு எண்ணை மாற்றவும்'
      : (isSinhala
          ? 'ඔබේ සම්බන්ධතා අංකය වෙනස් කරන්න'
          : 'Change your contact number');
  String get notificationPreferences => isTamil
      ? 'அறிவிப்பு விருப்பத்தேர்வுகள்'
      : (isSinhala ? 'දැනුම්දීම් මනාප' : 'Notification Preferences');
  String get notificationPreferencesSubtitle => isTamil
      ? 'பெற வேண்டிய அறிவிப்புகளைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala
          ? 'ලැබිය යුතු යාවත්කාලීන තෝරන්න'
          : 'Choose what updates to receive');
  String get language => isTamil
      ? 'மொழி'
      : (isSinhala ? 'භාෂාව' : 'Language');
  String get languageSubtitle => 'English / සිංහල / தமிழ்';
  String get logout => isTamil
      ? 'வெளியேறு'
      : (isSinhala ? 'ඉවත් වන්න' : 'Logout');
  String get logoutSubtitle => isTamil
      ? 'உங்கள் கணக்கிலிருந்து வெளியேறவும்'
      : (isSinhala ? 'ඔබේ ගිණුමෙන් ඉවත් වන්න' : 'Sign out of your account');
  String get logoutConfirmationTitle => isTamil
      ? 'வெளியேறு'
      : (isSinhala ? 'ඉවත් වන්න' : 'Logout');
  String get logoutConfirmationMessage => isTamil
      ? 'நிச்சயமாக வெளியேற விரும்புகிறீர்களா?'
      : (isSinhala
          ? 'ඔබට නිසැකවම ඉවත් වීමට අවශ්‍යද?'
          : 'Are you sure you want to log out?');
  String get logoutPreviewNotice => isTamil
      ? 'இந்த மாதிரியில் வெளியேறுதல் கிடைக்கவில்லை.'
      : (isSinhala
          ? 'මෙම පෙරදසුනෙහි ඉවත් වීම ලබා ගත නොහැක.'
          : 'Logout is not available in this preview.');

  // --- Change Password ---
  String get currentPassword => isTamil
      ? 'தற்போதைய கடவுச்சொல்'
      : (isSinhala ? 'වත්මන් මුරපදය' : 'Current Password');
  String get currentPasswordHint => isTamil
      ? 'தற்போதைய கடவுச்சொல்லை உள்ளிடவும்'
      : (isSinhala
          ? 'වත්මන් මුරපදය ඇතුළත් කරන්න'
          : 'Enter current password');
  String get newPassword => isTamil
      ? 'புதிய கடவுச்சொல்'
      : (isSinhala ? 'නව මුරපදය' : 'New Password');
  String get newPasswordHint => isTamil
      ? 'புதிய கடவுச்சொல்லை உள்ளிடவும்'
      : (isSinhala ? 'නව මුරපදය ඇතුළත් කරන්න' : 'Enter new password');
  String get confirmNewPassword => isTamil
      ? 'புதிய கடவுச்சொல்லை உறுதிப்படுத்தவும்'
      : (isSinhala
          ? 'නව මුරපදය තහවුරු කරන්න'
          : 'Confirm New Password');
  String get confirmNewPasswordHint => isTamil
      ? 'புதிய கடவுச்சொல்லை மீண்டும் உள்ளிடவும்'
      : (isSinhala
          ? 'නව මුරපදය නැවත ඇතුළත් කරන්න'
          : 'Confirm new password');
  String get passwordPolicyInfo => isTamil
      ? 'கடவுச்சொல் குறைந்தது 8 எழுத்துக்கள் கொண்டதாகவும், எழுத்துக்கள், எண்கள் மற்றும் சிறப்பு குறியீடுகளின் கலவையாகவும் இருக்க வேண்டும்.'
      : (isSinhala
          ? 'මුරපදය අවම වශයෙන් අකුරු, අංක සහ විශේෂ අක්ෂර මිශ්‍රණයකින් යුත් අක්ෂර 8ක් විය යුතුය.'
          : 'Password must be at least 8 characters with a mix of letters, numbers and a special character.');
  String get updatePassword => isTamil
      ? 'கடவுச்சொல்லைப் புதுப்பிக்கவும்'
      : (isSinhala ? 'මුරපදය යාවත්කාලීන කරන්න' : 'Update Password');
  String get errEnterCurrentPassword => isTamil
      ? 'உங்கள் தற்போதைய கடவுச்சொல்லை உள்ளிடவும்.'
      : (isSinhala
          ? 'කරුණාකර ඔබගේ වත්මන් මුරපදය ඇතුළත් කරන්න.'
          : 'Please enter your current password.');
  String get errEnterNewPassword => isTamil
      ? 'உங்கள் புதிய கடவுச்சொல்லை உள்ளிடவும்.'
      : (isSinhala
          ? 'කරුණාකර ඔබගේ නව මුරපදය ඇතුළත් කරන්න.'
          : 'Please enter your new password.');
  String get errConfirmNewPassword => isTamil
      ? 'உங்கள் புதிய கடவுச்சொல்லை உறுதிப்படுத்தவும்.'
      : (isSinhala
          ? 'කරුණාකර ඔබගේ නව මුරපදය තහවුරු කරන්න.'
          : 'Please confirm your new password.');
  String get errNewPasswordDifferent => isTamil
      ? 'புதிய கடவுச்சொல் தற்போதைய கடவுச்சொல்லில் இருந்து வேறுபட்டதாக இருக்க வேண்டும்.'
      : (isSinhala
          ? 'නව මුරපදය වත්මන් මුරපදයට වඩා වෙනස් විය යුතුය.'
          : 'New password must be different from current password.');
  String get errPasswordsDoNotMatch => isTamil
      ? 'கடவுச்சொற்கள் பொருந்தவில்லை.'
      : (isSinhala ? 'මුරපද නොගැලපේ.' : 'Passwords do not match.');
  String get passwordPreviewNotice => isTamil
      ? 'இந்த மாதிரியில் கடவுச்சொல் புதுப்பித்தல் கிடைக்கவில்லை.'
      : (isSinhala
          ? 'මෙම පෙරදසුනෙහි මුරපදය යාවත්කාලීන කිරීම ලබා ගත නොහැක.'
          : 'Password update is not available in this preview.');

  // --- Update Phone Number ---
  String get currentPhoneNumber => isTamil
      ? 'தற்போதைய தொலைபேசி எண்'
      : (isSinhala ? 'වත්මන් දුරකථන අංකය' : 'Current Phone Number');
  String get newPhoneNumber => isTamil
      ? 'புதிய தொலைபேசி எண்'
      : (isSinhala ? 'නව දුරකථන අංකය' : 'New Phone Number');
  String get enterNewPhoneNumber => isTamil
      ? 'புதிய தொலைபேசி எண்ணை உள்ளிடவும்'
      : (isSinhala
          ? 'නව දුරකථන අංකය ඇතුළත් කරන්න'
          : 'Enter new phone number');
  String get updateNumber => isTamil
      ? 'எண்ணைப் புதுப்பிக்கவும்'
      : (isSinhala ? 'අංකය යාවත්කාලීන කරන්න' : 'Update Number');
  String get errEnterNewPhone => isTamil
      ? 'உங்கள் புதிய தொலைபேசி எண்ணை உள்ளிடவும்.'
      : (isSinhala
          ? 'කරුණාකර ඔබගේ නව දුරකථන අංකය ඇතුළත් කරන්න.'
          : 'Please enter your new phone number.');
  String get errEnterValidSriLankanPhone => isTamil
      ? 'சரியான இலங்கை மொபைல் எண்ணை உள்ளிடவும் (எ.கா. 077 123 4567).'
      : (isSinhala
          ? 'කරුණාකර වලංගු ශ්‍රී ලාංකික ජංගම දුරකථන අංකයක් ඇතුළත් කරන්න (උදා. 077 123 4567).'
          : 'Please enter a valid Sri Lankan mobile number (e.g. 077 123 4567).');
  String get errNewPhoneDifferent => isTamil
      ? 'புதிய தொலைபேசி எண் தற்போதைய எண்ணில் இருந்து வேறுபட்டதாக இருக்க வேண்டும்.'
      : (isSinhala
          ? 'නව දුරකථන අංකය වත්මන් දුරකථන අංකයට වඩා වෙනස් විය යුතුය.'
          : 'New phone number must be different from current phone number.');
  String get phonePreviewNotice => isTamil
      ? 'இந்த மாதிரியில் தொலைபேசி எண் புதுப்பித்தல் கிடைக்கவில்லை.'
      : (isSinhala
          ? 'මෙම පෙරදසුනෙහි දුරකථන අංකය යාවත්කාලීන කිරීම ලබා ගත නොහැක.'
          : 'Phone number updating is not available in this preview.');

  // --- Notification Preferences ---
  String get chooseUpdatesHero => isTamil
      ? 'பெற வேண்டிய அறிவிப்புகளைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala
          ? 'ලැබිය යුතු යාවත්කාලීන තෝරන්න'
          : 'Choose what updates to receive');
  String get jobUpdates => isTamil
      ? 'பணி புதுப்பிப்புகள்'
      : (isSinhala ? 'රැකියා යාවත්කාලීන' : 'Job Updates');
  String get jobUpdatesSubtitle => isTamil
      ? 'முன்பதிவு, விலை மதிப்பீடு மற்றும் பணி நிலை புதுப்பிப்புகள்'
      : (isSinhala
          ? 'වෙන්කිරීම්, මිල ගණන් සහ රැකියා තත්ත්ව යාවත්කාලීන'
          : 'Booking, quote and job status updates');
  String get messages => isTamil
      ? 'செய்திகள்'
      : (isSinhala ? 'පණිවිඩ' : 'Messages');
  String get messagesSubtitle => isTamil
      ? 'வாடிக்கையாளர்களிடமிருந்து வரும் செய்திகள்'
      : (isSinhala
          ? 'පාරිභෝගිකයින්ගෙන් ලැබෙන පණිවිඩ'
          : 'Messages from customers');
  String get savePreferences => isTamil
      ? 'விருப்பத்தேர்வுகளைச் சேமிக்கவும்'
      : (isSinhala ? 'මනාප සුරකින්න' : 'Save Preferences');
  String get msgNotificationPreferencesSaved => isTamil
      ? 'அறிவிப்பு விருப்பத்தேர்வுகள் வெற்றிகரமாக சேமிக்கப்பட்டன'
      : (isSinhala
          ? 'දැනුම්දීම් මනාප සාර්ථකව සුරකින ලදී'
          : 'Notification preferences saved successfully');

  // --- Language Settings ---
  String get chooseAppLanguage => isTamil
      ? 'செயலியின் மொழியைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala
          ? 'යෙදුමේ භාෂාව තෝරන්න'
          : 'Choose your app language');
  String get saveLanguage => isTamil
      ? 'மொழியைச் சேமிக்கவும்'
      : (isSinhala ? 'භාෂාව සුරකින්න' : 'Save Language');
  String msgLanguageUpdated(String lang) => isTamil
      ? 'மொழி தமிழுக்கு மாற்றப்பட்டது'
      : (isSinhala
          ? 'භාෂාව සිංහලට යාවත්කාලීන කරන ලදී'
          : 'Language updated to $lang');

  // --- Bookings / New Requests ---
  String get customerRequestsWaiting => isTamil
      ? 'விலை மதிப்பீட்டிற்காக காத்திருக்கும் வாடிக்கையாளர் கோரிக்கைகள்'
      : (isSinhala
          ? 'මිල ගණන් අපේක්ෂාවෙන් ඇති පාරිභෝගික ඉල්ලීම්'
          : 'Customer requests waiting for quote');
  String get noNewRequests => isTamil
      ? 'தற்போது புதிய கோரிக்கைகள் இல்லை'
      : (isSinhala
          ? 'දැනට නව ඉල්ලීම් නොමැත'
          : 'No new requests right now');
  String get declineRequest => isTamil
      ? 'கோரிக்கையை நிராகரிக்கவும்'
      : (isSinhala ? 'ඉල්ලීම ප්‍රතික්ෂේප කරන්න' : 'Decline Request');
  String get cancelRequest => isTamil
      ? 'கோரிக்கையை ரத்து செய்'
      : (isSinhala ? 'ඉල්ලීම අවලංගු කරන්න' : 'Cancel Request');
  String get cancelRequestTitle => isTamil
      ? 'கோரிக்கையை ரத்து செய்யவா?'
      : (isSinhala ? 'ඉල්ලීම අවලංගු කරන්නද?' : 'Cancel Request?');
  String get cancelRequestConfirmMessage => isTamil
      ? 'இந்த சேவை கோரிக்கையை நிச்சயமாக நிராகரிக்க விரும்புகிறீர்களா?'
      : (isSinhala
          ? 'ඔබට මෙම සේවා ඉල්ලීම ප්‍රතික්ෂේප කිරීමට අවශ්‍ය බව නිසැකද?'
          : 'Are you sure you want to decline this service request?');
  String get keepRequest => isTamil
      ? 'கோரிக்கையை வைத்திரு'
      : (isSinhala ? 'ඉල්ලීම තබා ගන්න' : 'Keep Request');
  String get confirmCancel => isTamil
      ? 'ரத்து செய்வதை உறுதிப்படுத்து'
      : (isSinhala ? 'අවලංගු කිරීම තහවුරු කරන්න' : 'Confirm Cancel');
  String get reasonForCancellation => isTamil
      ? 'ரத்து செய்வதற்கான காரணம்'
      : (isSinhala ? 'අවලංගු කිරීමට හේතුව' : 'Reason for cancellation');
  String get msgRequestDeclinedSuccess => isTamil
      ? 'கோரிக்கை வெற்றிகரமாக நிராகரிக்கப்பட்டது.'
      : (isSinhala
          ? 'ඉල්ලීම සාර්ථකව ප්‍රතික්ෂේප කරන ලදී.'
          : 'Request declined successfully.');
  String get reasonNotAvailable => isTamil
      ? 'கிடைக்கவில்லை'
      : (isSinhala ? 'ලබා ගත නොහැක' : 'Not available');
  String get reasonOutsideArea => isTamil
      ? 'எனது சேவை பகுதிக்கு வெளியே'
      : (isSinhala ? 'මගේ සේවා ප්‍රදේශයෙන් පිටත' : 'Outside my service area');
  String get reasonServiceNotSupported => isTamil
      ? 'சேவை ஆதரிக்கப்படவில்லை'
      : (isSinhala ? 'සේවාව සහාය නොදක්වයි' : 'Service not supported');
  String get reasonScheduleConflict => isTamil
      ? 'நேர முரண்பாடு'
      : (isSinhala ? 'කාලසටහන් ගැටුම' : 'Schedule conflict');
  String get reasonOther => isTamil
      ? 'மற்றவை'
      : (isSinhala ? 'වෙනත්' : 'Other');
  String get enterReasonHint => isTamil
      ? 'தயவுசெய்து காரணத்தை உள்ளிடவும்'
      : (isSinhala ? 'කරුණාකර හේතුව ඇතුළත් කරන්න' : 'Please enter reason');
  String get errCancellationFailed => isTamil
      ? 'கோரிக்கையை நிராகரிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.'
      : (isSinhala
          ? 'ඉල්ලීම ප්‍රතික්ෂේප කිරීමට නොහැකි විය. කරුණාකර නැවත උත්සාහ කරන්න.'
          : 'Failed to decline request. Please try again.');
  String get decline => isTamil
      ? 'நிராகரி'
      : (isSinhala ? 'ප්‍රතික්ෂේප කරන්න' : 'Decline');
  String get declineConfirmTitle => isTamil
      ? 'கோரிக்கையை நிராகரிக்கவா?'
      : (isSinhala ? 'ඉල්ලීම ප්‍රතික්ෂේප කරන්නද?' : 'Decline Request?');
  String declineConfirmMessage(String name) => isTamil
      ? '$name கோரிக்கையை நிச்சயமாக நிராகரிக்க விரும்புகிறீர்களா?'
      : (isSinhala
          ? 'ඔබට $name ඉල්ලීම ප්‍රතික්ෂේප කිරීමට අවශ්‍ය බව නිසැකද?'
          : 'Are you sure you want to decline the $name request?');
  String get requestDetails => isTamil
      ? 'கோரிக்கை விவரங்கள்'
      : (isSinhala ? 'ඉල්ලීම් විස්තර' : 'Request Details');
  String get serviceRequested => isTamil
      ? 'கோரப்பட்ட சேவை'
      : (isSinhala ? 'ඉල්ලූ සේවාව' : 'Service Requested');
  String get customerInformation => isTamil
      ? 'வாடிக்கையாளர் தகவல்'
      : (isSinhala ? 'පාරිභෝගික තොරතුරු' : 'Customer Information');
  String get location => isTamil
      ? 'இடம்'
      : (isSinhala ? 'ස්ථානය' : 'Location');
  String get description => isTamil
      ? 'விளக்கம்'
      : (isSinhala ? 'විස්තරය' : 'Description');
  String get photos => isTamil
      ? 'புகைப்படங்கள்'
      : (isSinhala ? 'ඡායාරූප' : 'Photos');
  String get requestedTime => isTamil
      ? 'கோரப்பட்ட நேரம்'
      : (isSinhala ? 'ඉල්ලූ වේලාව' : 'Requested Time');
  String get customerRequestNotes => isTamil
      ? 'வாடிக்கையாளர் கோரிக்கை குறிப்புகள்'
      : (isSinhala ? 'පාරිභෝගික ඉල්ලීම් සටහන්' : 'Customer Request Notes');
  String get prepareQuote => isTamil
      ? 'விலை மதிப்பீடு தயார் செய்க'
      : (isSinhala ? 'මිල ගණන් සකසන්න' : 'Prepare Quote');
  String get acceptRequest => isTamil
      ? 'கோரிக்கையை ஏற்கவும்'
      : (isSinhala ? 'ඉල්ලීම භාරගන්න' : 'Accept Request');
  String get accept => isTamil
      ? 'ஏற்க'
      : (isSinhala ? 'භාරගන්න' : 'Accept');
  String get acceptConfirmTitle => isTamil
      ? 'பணி கோரிக்கையை ஏற்கவா?'
      : (isSinhala ? 'රැකියා ඉල්ලීම භාරගන්නද?' : 'Accept this request?');
  String acceptConfirmMessage(String title) => isTamil
      ? '$title பணி கோரிக்கையை ஏற்க விரும்புகிறீர்களா?'
      : (isSinhala
          ? 'ඔබට $title රැකියා ඉල්ලීම භාරගැනීමට අවශ්‍යද?'
          : 'Are you sure you want to accept the $title request?');

  // --- Job Details ---
  String get jobDetails => isTamil
      ? 'பணி விவரங்கள்'
      : (isSinhala ? 'රැකියා විස්තර' : 'Job Details');
  String get jobAccepted => isTamil
      ? 'கோரிக்கை ஏற்றுக்கொள்ளப்பட்டது'
      : (isSinhala ? 'ඉල්ලීම භාර ගන්නා ලදී' : 'Request Accepted');
  String get customerNote => isTamil
      ? 'வாடிக்கையாளர் குறிப்பு'
      : (isSinhala ? 'පාරිභෝගික සටහන' : 'Customer Note');
  String get awaitingCustomerApproval => isTamil
      ? 'வாடிக்கையாளர் ஒப்புதலுக்காக காத்திருக்கிறது'
      : (isSinhala
          ? 'පාරිභෝගික අනුමැතිය අපේක්ෂාවෙන්'
          : 'Awaiting Customer Approval');
  String get quoteNotSent => isTamil
      ? 'மதிப்பீடு அனுப்பப்படவில்லை'
      : (isSinhala ? 'මිල ගණන් යවා නැත' : 'Quote not sent');
  String get sendQuote => isTamil
      ? 'விலை மதிப்பீட்டை அனுப்பவும்'
      : (isSinhala ? 'මිල ගණන් යවන්න' : 'Send Quote');
  String get callCustomer => isTamil
      ? 'அழைக்கவும்'
      : (isSinhala ? 'අමතන්න' : 'Call Customer');
  String get messageCustomer => isTamil
      ? 'செய்தி அனுப்பவும்'
      : (isSinhala ? 'පණිවිඩයක් යවන්න' : 'Message');

  // --- Quotations ---
  String get itemizedQuote => isTamil
      ? 'பொருள் வாரியான மதிப்பீடு'
      : (isSinhala ? 'අයිතමගත මිල ගණන' : 'Itemized Quote');
  String get labour => isTamil
      ? 'கூலி / உழைப்பு'
      : (isSinhala ? 'ශ්‍රම ගාස්තු' : 'Labour');
  String get materialsAndParts => isTamil
      ? 'பொருட்கள் மற்றும் பாகங்கள்'
      : (isSinhala ? 'ද්‍රව්‍ය සහ අමතර කොටස්' : 'Materials & Parts');
  String get addItem => isTamil
      ? '+ பொருளைச் சேர்க்க'
      : (isSinhala ? '+ අයිතමයක් එක් කරන්න' : '+ Add Item');
  String get totalQuote => isTamil
      ? 'மொத்த மதிப்பீடு'
      : (isSinhala ? 'මුළු මිල ගණන' : 'Total Quote');
  String get quoteDetails => isTamil
      ? 'மதிப்பீட்டு விவரங்கள்'
      : (isSinhala ? 'මිල ගණන් විස්තර' : 'Quote Details');

  // --- Notifications Screen ---
  String get today => isTamil
      ? 'இன்று'
      : (isSinhala ? 'අද' : 'Today');
  String get earlier => isTamil
      ? 'முந்தையவை'
      : (isSinhala ? 'පෙර' : 'Earlier');
  String get markAllAsRead => isTamil
      ? 'அனைத்தையும் படித்ததாகக் குறிக்கவும்'
      : (isSinhala ? 'සියල්ල කියවූ ලෙස සලකුණු කරන්න' : 'Mark all as read');
  String get filterBookings => isTamil
      ? 'முன்பதிவுகள்'
      : (isSinhala ? 'වෙන්කරවා ගැනීම්' : 'Bookings');
  String get filterMessages => isTamil
      ? 'செய்திகள்'
      : (isSinhala ? 'පණිවිඩ' : 'Messages');
  String get filterPayments => isTamil
      ? 'கொடுப்பனவுகள்'
      : (isSinhala ? 'ගෙවීම්' : 'Payments');
  String get filterAdmin => isTamil
      ? 'நிர்வாகம்'
      : (isSinhala ? 'පරිපාලක' : 'Admin');
  String unreadNotificationsCount(int count) => isTamil
      ? '$count படிக்காதவை'
      : (isSinhala ? 'නොකියවූ $count' : '$count unread');
  String get noNotificationsYet => isTamil
      ? 'இன்னும் அறிவிப்புகள் இல்லை'
      : (isSinhala ? 'තවම දැනුම්දීම් නැත' : 'No notifications yet');
  String get noNotificationsDescription => isTamil
      ? 'தற்போது இந்த வகையில் உங்களுக்கு எந்த அறிவிப்புகளும் இல்லை.'
      : (isSinhala
          ? 'මෙම වර්ගයේ දැනුම්දීම් කිසිවක් දැනට නැත.'
          : 'You don\'t have any notifications in this category right now.');
  String get adminNotificationNotice => isTamil
      ? 'நிர்வாக அறிவிப்பு விவரம்'
      : (isSinhala ? 'පරිපාලක දැනුම්දීම් විස්තරය' : 'Admin Announcement Details');


  // --- Extended helpers for My Services, Service Area, Availability ---
  String get services => isTamil
      ? 'சேவைகள்'
      : (isSinhala ? 'සේවාවන්' : 'Services');
  String get chooseServicesProvided => isTamil
      ? 'நீங்கள் வழங்கும் சேவைகளைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala
          ? 'ඔබ සපයන සේවාවන් තෝරන්න'
          : 'Choose the services you provide');
  String get aboutYou => isTamil
      ? 'உங்களைப் பற்றி'
      : (isSinhala ? 'ඔබ ගැන' : 'About You');
  String get aboutYouHint => isTamil
      ? 'வாடிக்கையாளர்களுக்கு உங்களை அறிமுகப்படுத்த சுருக்கமான குறிப்பை எழுதவும்'
      : (isSinhala
          ? 'පාරිභෝගිකයින්ට ඔබව හඳුන්වා දීමට කෙටි විස්තරයක් ලියන්න'
          : 'Write a short bio to introduce yourself to customers');
  String experienceChoice(String choice) {
    if (choice == 'Less than 1 year') {
      return isTamil
          ? '1 வருடத்திற்கும் குறைவு'
          : (isSinhala ? 'වසර 1කට අඩු' : 'Less than 1 year');
    }
    if (choice == '1 - 2 years') {
      return isTamil
          ? '1 - 2 ஆண்டுகள்'
          : (isSinhala ? 'වසර 1 - 2' : '1 - 2 years');
    }
    if (choice == '3 - 5 years') {
      return isTamil
          ? '3 - 5 ஆண்டுகள்'
          : (isSinhala ? 'වසර 3 - 5' : '3 - 5 years');
    }
    if (choice == '5 - 10 years') {
      return isTamil
          ? '5 - 10 ஆண்டுகள்'
          : (isSinhala ? 'වසර 5 - 10' : '5 - 10 years');
    }
    if (choice == 'More than 10 years') {
      return isTamil
          ? '10 ஆண்டுகளுக்கும் மேல்'
          : (isSinhala ? 'වසර 10කට වැඩි' : 'More than 10 years');
    }
    return choice;
  }

  String get briefBio => isTamil
      ? 'சுருக்கமான சுயவிவரம்'
      : (isSinhala ? 'කෙටි විස්තරය' : 'Brief bio');
  String get setLocationsDescription => isTamil
      ? 'நீங்கள் உங்கள் சேவைகளை வழங்கும் தூரத்தை அமைக்கவும்.'
      : (isSinhala
          ? 'ඔබ ඔබේ සේවාවන් ලබා දෙන දුර සකසන්න.'
          : 'Set the distance within which you offer your services.');
  String get noAreasSelected => isTamil
      ? 'சேவை பகுதிகள் எதுவும் தேர்ந்தெடுக்கப்படவில்லை.'
      : (isSinhala
          ? 'තවමත් සේවා ප්‍රදේශ තෝරාගෙන නොමැත.'
          : 'No service areas selected yet.');
  String get withinServiceRadius => isTamil
      ? 'உங்கள் பதிவுசெய்த சேவை இடத்திலிருந்து இந்த தூரத்திற்குள் வேலைகளைப் பெறுங்கள்.'
      : (isSinhala
          ? 'ඔබගේ ලියාපදිංචි සේවා ස්ථානයේ සිට මෙම දුර තුළ රැකියා ලබා ගන්න.'
          : 'Receive jobs within this distance from your registered service location.');
  String get registeredServiceLocation => isTamil
      ? 'பதிவுசெய்த இடம்'
      : (isSinhala ? 'ලියාපදිංචි ස්ථානය' : 'Registered Location');
  String get providerLocationUnavailable => isTamil
      ? 'பதிவுசெய்த சேவை இடம் கிடைக்கவில்லை.'
      : (isSinhala
          ? 'ලියාපදිංචි සේවා ස්ථානය ලබා ගත නොහැක.'
          : 'Registered service location is unavailable.');
  String get changeServiceDistrict => isTamil
      ? 'மாற்று'
      : (isSinhala ? 'වෙනස් කරන්න' : 'Change');
  String get chooseServiceDistrict => isTamil
      ? 'உங்கள் சேவை மாவட்டத்தைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala
          ? 'ඔබගේ සේවා දිස්ත්‍රික්කය තෝරන්න'
          : 'Choose your service district');
  String get chooseDistrictBeforeSaving => isTamil
      ? 'உங்கள் சேவை மாவட்டத்தைத் தேர்ந்தெடுத்து மீண்டும் சேமிக்கவும்.'
      : (isSinhala
          ? 'ඔබගේ සේවා දිස්ත්‍රික්කය තෝරා නැවත සුරකින්න.'
          : 'Choose your service district, then save again.');
  String get enterAreaNameDescription => isTamil
      ? 'நீங்கள் சேவை வழங்கும் பகுதி அல்லது புறநகரின் பெயரை உள்ளிடவும்.'
      : (isSinhala
          ? 'ඔබ සේවාවන් සපයන ප්‍රදේශයේ හෝ උපනගරයේ නම ඇතුළත් කරන්න.'
          : 'Enter the name of the area or suburb you offer services in.');
  String get areaNameExampleHint => isTamil
      ? 'எ.கா. கொழும்பு 03, கல்கிசை'
      : (isSinhala
          ? 'උදා. කොළඹ 03, ගල්කිස්ස'
          : 'e.g. Colombo 03, Mount Lavinia');
  String get errAreaNameEmpty => isTamil
      ? 'தயவுசெய்து பகுதியின் பெயரை உள்ளிடவும்.'
      : (isSinhala
          ? 'කරුණාකර ප්‍රදේශයේ නම ඇතුළත් කරන්න.'
          : 'Please enter an area name.');
  String get errAreaDuplicate => isTamil
      ? 'இந்த பகுதி ஏற்கனவே சேர்க்கப்பட்டுள்ளது.'
      : (isSinhala
          ? 'මෙම ප්‍රදේශය දැනටමත් එක් කර ඇත.'
          : 'This area has already been added.');

  String get selectDaysAvailable => isTamil
      ? 'நீங்கள் இருக்கும் நாட்களைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala
          ? 'ඔබ ලබා ගත හැකි දින තෝරන්න'
          : 'Select the days you are available');
  String dayName(int id) {
    switch (id) {
      case 1:
        return isTamil ? 'திங்கள்' : (isSinhala ? 'සඳුදා' : 'Monday');
      case 2:
        return isTamil ? 'செவ்வாய்' : (isSinhala ? 'අඟහරුවාදා' : 'Tuesday');
      case 3:
        return isTamil ? 'புதன்' : (isSinhala ? 'බදාදා' : 'Wednesday');
      case 4:
        return isTamil ? 'வியாழன்' : (isSinhala ? 'බ්‍රහස්පතින්දා' : 'Thursday');
      case 5:
        return isTamil ? 'வெள்ளி' : (isSinhala ? 'සිකුරාදා' : 'Friday');
      case 6:
        return isTamil ? 'சனி' : (isSinhala ? 'සෙනසුරාදා' : 'Saturday');
      case 7:
        return isTamil ? 'ஞாயிறு' : (isSinhala ? 'ඉරිදා' : 'Sunday');
      default:
        return '';
    }
  }

  String dayLetter(int id) {
    switch (id) {
      case 1:
        return isTamil ? 'தி' : (isSinhala ? 'ස' : 'M');
      case 2:
        return isTamil ? 'செ' : (isSinhala ? 'අ' : 'T');
      case 3:
        return isTamil ? 'பு' : (isSinhala ? 'බ' : 'W');
      case 4:
        return isTamil ? 'வி' : (isSinhala ? 'බ්‍ර' : 'T');
      case 5:
        return isTamil ? 'வெ' : (isSinhala ? 'සි' : 'F');
      case 6:
        return isTamil ? 'ச' : (isSinhala ? 'සෙ' : 'S');
      case 7:
        return isTamil ? 'ஞா' : (isSinhala ? 'ඉ' : 'S');
      default:
        return '';
    }
  }

  String get setVacationDates => isTamil
      ? 'விடுமுறை நாட்களை அமைக்கவும் (விருப்பத்தேர்வு)'
      : (isSinhala
          ? 'නිවාඩු දින සකසන්න (විකල්ප)'
          : 'Set Vacation Dates (Optional)');
  String get from => isTamil ? 'இருந்து' : (isSinhala ? 'සිට' : 'From');
  String get to => isTamil ? 'வரை' : (isSinhala ? 'දක්වා' : 'To');
  String get selectDate => isTamil
      ? 'தேதியைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala ? 'දිනය තෝරන්න' : 'Select date');
  String get errEndTimeLater => isTamil
      ? 'முடிவு நேரம் தொடக்க நேரத்திற்குப் பிறகு இருக்க வேண்டும்.'
      : (isSinhala
          ? 'අවසන් වන වේලාව ආරම්භක වේලාවට පසුව විය යුතුය.'
          : 'End time must be later than start time.');
  String get errVacationBothDates => isTamil
      ? 'தயவுசெய்து விடுமுறையின் தொடக்க மற்றும் முடிவு ஆகிய இரண்டு தேதிகளையும் தேர்ந்தெடுக்கவும்.'
      : (isSinhala
          ? 'කරුණාකර නිවාඩු ආරම්භක සහ අවසන් දින දෙකම තෝරන්න.'
          : 'Please select both vacation start and end dates.');
  String get errVacationEndBeforeStart => isTamil
      ? 'விடுமுறை முடிவு தேதி தொடக்க தேதிக்கு முந்தையதாக இருக்க முடியாது.'
      : (isSinhala
          ? 'නිවාඩු අවසන් දිනය ආරම්භක දිනයට පෙර විය නොහැක.'
          : 'Vacation end date cannot be earlier than start date.');
  String get viewQuote => isTamil
      ? 'மதிப்பீட்டைப் பார்க்க'
      : (isSinhala ? 'මිල ගණන් බලන්න' : 'View Quote');

  // --- Ratings & Reviews ---
  String get ratingsAndReviews => isTamil
      ? 'மதிப்பீடுகள் மற்றும் கருத்துகள்'
      : (isSinhala ? 'ශ්‍රේණිගත කිරීම් සහ සමාලෝචන' : 'Ratings & Reviews');

  String get customerReviews => isTamil
      ? 'வாடிக்கையாளர் கருத்துகள்'
      : (isSinhala ? 'පාරිභෝගික සමාලෝචන' : 'Customer Reviews');

  String get overallRating => isTamil
      ? 'மொத்த மதிப்பீடு'
      : (isSinhala ? 'සමස්ත ශ්‍රේණිගත කිරීම' : 'Overall Rating');

  String get completed => isTamil
      ? 'முடிக்கப்பட்டது'
      : (isSinhala ? 'සම්පූර්ණ කරන ලදී' : 'Completed');

  String get mostRecent => isTamil
      ? 'சமீபத்தியவை'
      : (isSinhala ? 'වඩාත්ම මෑත' : 'Most Recent');

  String get oldestFirst => isTamil
      ? 'பழமையானவை'
      : (isSinhala ? 'පැරණිතම පළමුව' : 'Oldest First');

  String get highestRating => isTamil
      ? 'அதிக மதிப்பீடு'
      : (isSinhala ? 'ඉහළම ශ්‍රේණිගත කිරීම' : 'Highest Rating');

  String get lowestRating => isTamil
      ? 'குறைந்த மதிப்பீடு'
      : (isSinhala ? 'අඩුම ශ්‍රේණිගත කිරීම' : 'Lowest Rating');

  String get loadMoreReviews => isTamil
      ? 'மேலும் கருத்துகளைக் காண்க'
      : (isSinhala ? 'තවත් සමාලෝචන පෙන්වන්න' : 'Load More Reviews');

  String get all => isTamil
      ? 'அனைத்தும்'
      : (isSinhala ? 'සියල්ල' : 'All');

  String get noReviewsYet => isTamil
      ? 'இதுவரை கருத்துகள் இல்லை'
      : (isSinhala ? 'තවමත් සමාලෝචන නොමැත' : 'No Reviews Yet');

  String get noReviewsYetSubtitle => isTamil
      ? 'முடிக்கப்பட்ட சேவைகள் மதிப்பாய்வு செய்யப்பட்ட பிறகு வாடிக்கையாளர் கருத்துகள் இங்கு தோன்றும்.'
      : (isSinhala
          ? 'සම්පූර්ණ කරන ලද සේවාවන් සමාලෝචනය කිරීමෙන් පසු පාරිභෝගික සමාලෝචන මෙහි දිස්වනු ඇත.'
          : 'Customer reviews will appear here after completed services are reviewed.');

  String get noReviewsFoundForRating => isTamil
      ? 'இந்த மதிப்பீட்டிற்கு கருத்துகள் எதுவும் காணப்படவில்லை.'
      : (isSinhala
          ? 'මෙම ශ්‍රේණිගත කිරීම සඳහා සමාලෝචන හමු නොවීය.'
          : 'No reviews found for this rating.');

  String get clearFilter => isTamil
      ? 'வடிப்பானை நீக்கு'
      : (isSinhala ? 'පෙරහන ඉවත් කරන්න' : 'Clear Filter');

  String showingReviewsCount(int count, int total) => isTamil
      ? '$total இல் $count கருத்துகள் காட்டப்படுகின்றன'
      : (isSinhala
          ? 'සමාලෝචන $total න් $count ක් පෙන්වයි'
          : 'Showing $count of $total reviews');

  String starsCount(int stars) => isTamil
      ? (stars == 1 ? '1 நட்சத்திரம்' : '$stars நட்சத்திரங்கள்')
      : (isSinhala
          ? (stars == 1 ? 'තරු 1' : 'තරු $stars')
          : (stars == 1 ? '1 Star' : '$stars Stars'));

  String totalReviewsText(int count) => isTamil
      ? '$count மதிப்பீடுகள்'
      : (isSinhala ? 'සමාලෝචන $count' : '$count reviews');

  // --- Earning Module ---
  String get earningTitle => isTamil
      ? 'வருமானம்'
      : (isSinhala ? 'ඉපැයීම්' : 'Earnings');

  String get totalPaidLaborEarnings => isTamil
      ? 'செலுத்தப்பட்ட மொத்த வேலைக்கூலி'
      : (isSinhala ? 'ගෙවන ලද මුළු ශ්‍රම ආදායම' : 'Total Paid Labor Earnings');

  String get platformCommission => isTamil
      ? 'தளத் தரகுக் கட்டணம்'
      : (isSinhala ? 'වේදිකා කොමිස් මුදල' : 'Platform Commission');

  String get netLaborEarnings => isTamil
      ? 'நிகர வேலைக்கூலி வருமானம்'
      : (isSinhala ? 'ශුද්ධ ශ්‍රම ආදායම' : 'Net Labor Earnings');

  String get completedAndPaidJobs => isTamil
      ? 'முடிக்கப்பட்டு பணம் செலுத்தப்பட்ட பணிகள்'
      : (isSinhala ? 'සම්පූර්ණ කර ගෙවූ රැකියා' : 'Completed & Paid Jobs');

  String get pendingCustomerPayment => isTamil
      ? 'வாடிக்கையாளர் செலுத்த வேண்டிய தொகை'
      : (isSinhala ? 'පාරිභෝගිකයාගෙන් ලැබීමට ඇති ගෙවීම්' : 'Pending Customer Payment');

  String get commissionOutstanding => isTamil
      ? 'நிலுவைத் தரகுக் கட்டணம்'
      : (isSinhala ? 'ගෙවිය යුතු කොමිස් මුදල' : 'Commission Outstanding');

  String get commissionCollected => isTamil
      ? 'வசூலிக்கப்பட்ட தரகுக் கட்டணம்'
      : (isSinhala ? 'එකතු කරන ලද කොමිස් මුදල' : 'Commission Collected');

  String get pendingPaymentsTitle => isTamil
      ? 'நிலுவைப் பணப்பரிவர்த்தனைகள்'
      : (isSinhala ? 'පොරොත්තුවේ ඇති ගෙවීම්' : 'Pending Payments');

  String get outstandingCommissionTitle => isTamil
      ? 'நிலுவைத் தரகுக் கட்டணம்'
      : (isSinhala ? 'ගෙවිය යුතු කොමිස්' : 'Outstanding Commission');

  String get commissionHistoryTitle => isTamil
      ? 'தரகுக் கட்டண வரலாறு'
      : (isSinhala ? 'කොමිස් ඉතිහාසය' : 'Commission History');

  String get paymentDetailsTitle => isTamil
      ? 'பணப்பரிவர்த்தனை விவரங்கள்'
      : (isSinhala ? 'ගෙවීම් විස්තර' : 'Payment Details');

  String get earningsHistory => isTamil
      ? 'வருமான வரலாறு'
      : (isSinhala ? 'ඉපැයීම් ඉතිහාසය' : 'Earnings History');

  String get viewPaymentDetails => isTamil
      ? 'பணப்பரிவர்த்தனை விவரங்களைக் காண்க'
      : (isSinhala ? 'ගෙවීම් විස්තර බලන්න' : 'View Payment Details');

  String get recordCustomerPayment => isTamil
      ? 'வாடிக்கையாளர் கட்டணத்தைப் பதிவுசெய்க'
      : (isSinhala ? 'පාරිභෝගික ගෙවීම සටහන් කරන්න' : 'Record Customer Payment');

  String get markAsPaid => isTamil
      ? 'செலுத்தப்பட்டதாகக் குறிக்க'
      : (isSinhala ? 'ගෙවූ ලෙස සලකුණු කරන්න' : 'Mark as Paid');

  String get settleCommission => isTamil
      ? 'தரகுக் கட்டணத்தைச் செலுத்துக'
      : (isSinhala ? 'කොමිස් මුදල පියවන්න' : 'Settle Commission');

  String get settleNow => isTamil
      ? 'இப்போது செலுத்துக'
      : (isSinhala ? 'දැන් පියවන්න' : 'Settle Now');

  String get laborCharge => isTamil
      ? 'வேலைக்கூலி'
      : (isSinhala ? 'ශ්‍රම ගාස්තුව' : 'Labor Charge');

  String get materials => isTamil
      ? 'பொருட்கள்'
      : (isSinhala ? 'ද්‍රව්‍ය' : 'Materials');

  String get materialsDisclaimer => isTamil
      ? 'பொருட்களின் செலவிற்கு தளத் தரகுக் கட்டணத்தில் இருந்து 100% விலக்கு உண்டு'
      : (isSinhala
          ? 'ද්‍රව්‍ය පිරිවැය වේදිකා කොමිස් මුදලින් 100% නිදහස් කර ඇත'
          : 'Materials cost is 100% exempt from platform commission');

  String get jobInformation => isTamil
      ? 'பணி விவரங்கள்'
      : (isSinhala ? 'රැකියා තොරතුරු' : 'Job Information');

  String get customerPaymentInformation => isTamil
      ? 'வாடிக்கையாளர் கட்டண விவரங்கள்'
      : (isSinhala ? 'පාරිභෝගික ගෙවීම් තොරතුරු' : 'Customer Payment Information');

  String get platformCommissionCalculation => isTamil
      ? 'தளத் தரகுக் கட்டணக் கணக்கீடு'
      : (isSinhala ? 'வேදිකා කොමිස් ගණනය' : 'Platform Commission Calculation');

  String get providerEarnings => isTamil
      ? 'வழங்குநர் வருமானம்'
      : (isSinhala ? 'සේවා සපයන්නාගේ ආදායම' : 'Provider Earnings');

  String get paymentMethod => isTamil
      ? 'கட்டண முறை'
      : (isSinhala ? 'ගෙවීම් ක්‍රමය' : 'Payment Method');

  String get paymentStatus => isTamil
      ? 'கட்டண நிலை'
      : (isSinhala ? 'ගෙවීම් තත්ත්වය' : 'Payment Status');

  String get settlementStatus => isTamil
      ? 'தீர்வு நிலை'
      : (isSinhala ? 'පියවීම් තත්ත්වය' : 'Settlement Status');

  String get cash => isTamil
      ? 'ரொக்கம்'
      : (isSinhala ? 'මුදල්' : 'Cash');

  String get card => isTamil
      ? 'அட்டை'
      : (isSinhala ? 'කාඩ්පත' : 'Card');

  String get online => isTamil
      ? 'ஆன்லைன்'
      : (isSinhala ? 'මාර්ගගත' : 'Online');

  String get paid => isTamil
      ? 'பணம் செலுத்தப்பட்டது'
      : (isSinhala ? 'ගෙවා ඇත' : 'Paid');

  String get paymentPending => isTamil
      ? 'நிலுவையில் உள்ளது'
      : (isSinhala ? 'පොරොත්තුවේ' : 'Payment Pending');

  String get settled => isTamil
      ? 'தீர்க்கப்பட்டது'
      : (isSinhala ? 'පියවා ඇත' : 'Settled');

  String get unsettled => isTamil
      ? 'தீர்க்கப்படாதது'
      : (isSinhala ? 'පියවා නැත' : 'Unsettled');

  String get partiallySettled => isTamil
      ? 'பகுதி தீர்க்கப்பட்டது'
      : (isSinhala ? 'කොටසක් පියවා ඇත' : 'Partially Settled');

  String get filterToday => isTamil
      ? 'இன்று'
      : (isSinhala ? 'අද' : 'Today');

  String get filterThisWeek => isTamil
      ? 'இந்த வாரம்'
      : (isSinhala ? 'මෙම සතිය' : 'This Week');

  String get filterThisMonth => isTamil
      ? 'இந்த மாதம்'
      : (isSinhala ? 'මෙම මාසය' : 'This Month');

  String get filterAll => isTamil
      ? 'அனைத்தும்'
      : (isSinhala ? 'සියල්ල' : 'All');

  String get noEarningsRecords => isTamil
      ? 'வருமானப் பதிவுகள் எதுவும் காணப்படவில்லை'
      : (isSinhala ? 'ඉපැයීම් වාර්තා හමු නොවීය' : 'No earnings records found');

  String get noPendingPayments => isTamil
      ? 'வாடிக்கையாளர் நிலுவைக் கட்டணங்கள் எதுவும் இல்லை'
      : (isSinhala ? 'පොරොත්තුවේ ඇති ගෙවීම් නොමැත' : 'No pending customer payments');

  String get noOutstandingCommission => isTamil
      ? 'நிலுவைத் தரகுக் கட்டணம் எதுவும் இல்லை'
      : (isSinhala ? 'ගෙවිය යුතු කොමිස් නොමැත' : 'No commission outstanding');

  String get noCommissionCollected => isTamil
      ? 'இதுவரை தரகுக் கட்டணம் எதுவும் வசூலிக்கப்படவில்லை'
      : (isSinhala ? 'තවමත් කොමිස් එකතු කර නොමැත' : 'No commission collected yet');

  String get tier1Breakdown => isTamil
      ? 'அடுக்கு 1 (10% முதல் ரூ. 10,000)'
      : (isSinhala ? 'ස්ථරය 1 (පළමු රු. 10,000 සඳහා 10%)' : 'Tier 1 (10% on first LKR 10,000)');

  String get tier2Breakdown => isTamil
      ? 'அடுக்கு 2 (15% அடுத்த ரூ. 40,000)'
      : (isSinhala ? 'ස්ථරය 2 (ඊළඟ රු. 40,000 සඳහා 15%)' : 'Tier 2 (15% on next LKR 40,000)');

  String get tier3Breakdown => isTamil
      ? 'அடுக்கு 3 (20% ரூ. 50,000க்கு மேல்)'
      : (isSinhala ? 'ස්ථරය 3 (රු. 50,000ට වැඩි මුදල සඳහා 20%)' : 'Tier 3 (20% above LKR 50,000)');

  String get paymentRecordedSuccessfully => isTamil
      ? 'கட்டணம் வெற்றிகரமாகப் பதிவு செய்யப்பட்டது'
      : (isSinhala ? 'ගෙවීම සාර්ථකව සටහන් කරන ලදී' : 'Payment recorded successfully');

  String get commissionSettledSuccessfully => isTamil
      ? 'தரகுக் கட்டணம் வெற்றிகரமாகத் தீர்க்கப்பட்டது'
      : (isSinhala ? 'කොමිස් මුදල සාර්ථකව පියවන ලදී' : 'Commission settled successfully');

  String get settlementAmount => isTamil
      ? 'தீர்வுத் தொகை'
      : (isSinhala ? 'පියවීමේ මුදල' : 'Settlement Amount');

  String get referenceNumber => isTamil
      ? 'குறிப்பு எண்'
      : (isSinhala ? 'යොමු අංකය' : 'Reference Number');

  String get enterSettlementAmount => isTamil
      ? 'செலுத்த வேண்டிய தொகையை உள்ளிடவும்'
      : (isSinhala ? 'පියවීමට ඇති මුදල ඇතුළත් කරන්න' : 'Enter settlement amount');

  String get invalidAmount => isTamil
      ? 'தவறான தொகை'
      : (isSinhala ? 'වලංගු නොවන මුදලක්' : 'Invalid amount');

  String get fullSettlement => isTamil
      ? 'முழுத் தீர்வு'
      : (isSinhala ? 'සම්පූර්ණ පියවීම' : 'Full Settlement');

  String get partialSettlement => isTamil
      ? 'பகுதித் தீர்வு'
      : (isSinhala ? 'කොටසක් பියවීම' : 'Partial Settlement');
}

class _NearFixLocalizationsDelegate
    extends LocalizationsDelegate<NearFixLocalizations> {
  const _NearFixLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'si', 'ta'].contains(locale.languageCode);

  @override
  Future<NearFixLocalizations> load(Locale locale) {
    final instance = NearFixLocalizations(locale);
    NearFixLocalizations._current = instance;
    return SynchronousFuture<NearFixLocalizations>(instance);
  }

  @override
  bool shouldReload(_NearFixLocalizationsDelegate old) => true;
}
