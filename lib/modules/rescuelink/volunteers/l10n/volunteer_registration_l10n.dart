import 'package:flutter/material.dart';

import '../data/sri_lanka_location_l10n.dart';
import '../models/volunteer_registration_models.dart';

/// Supported languages for RescueLink LK Volunteer Registration (VOL-01..VOL-06).
enum VolunteerLanguage {
  en,
  ta,
  si;

  String get code {
    switch (this) {
      case VolunteerLanguage.en:
        return 'EN';
      case VolunteerLanguage.ta:
        return 'TA';
      case VolunteerLanguage.si:
        return 'SI';
    }
  }

  String get profileLanguageName {
    switch (this) {
      case VolunteerLanguage.en:
        return 'English';
      case VolunteerLanguage.ta:
        return 'Tamil';
      case VolunteerLanguage.si:
        return 'Sinhala';
    }
  }

  String get selectorDisplayLabel {
    switch (this) {
      case VolunteerLanguage.en:
        return 'English — EN';
      case VolunteerLanguage.ta:
        return 'தமிழ் — TA';
      case VolunteerLanguage.si:
        return 'සිංහල — SI';
    }
  }

  static VolunteerLanguage fromProfileName(String name) {
    final normalized = name.trim().toLowerCase();
    if (normalized == 'tamil' || normalized == 'ta') {
      return VolunteerLanguage.ta;
    }
    if (normalized == 'sinhala' || normalized == 'si') {
      return VolunteerLanguage.si;
    }
    return VolunteerLanguage.en;
  }
}

/// Canonical relationship keys preserving selection across language switches.
const List<String> kVolunteerRelationshipKeys = [
  'Father',
  'Mother',
  'Brother',
  'Sister',
  'Spouse',
  'Son',
  'Daughter',
  'Relative',
  'Friend',
  'Guardian',
  'Other',
];

/// Trilingual string provider (EN / TA / SI) for Volunteer Registration Screen 01.
class VolunteerRegistrationL10n {
  final VolunteerLanguage language;

  const VolunteerRegistrationL10n(this.language);

  bool get isEnglish => language == VolunteerLanguage.en;
  bool get isTamil => language == VolunteerLanguage.ta;

  TextStyle applyStyle(TextStyle base, {double? englishLetterSpacing}) {
    if (language == VolunteerLanguage.en) {
      return englishLetterSpacing != null
          ? base.copyWith(letterSpacing: englishLetterSpacing)
          : base;
    }
    return base.copyWith(
      letterSpacing: 0.0,
      fontFamilyFallback: [
        if (isTamil) 'NearFixNotoTamil',
        ...?base.fontFamilyFallback,
      ],
    );
  }

  String _pick(String en, String ta, String si) {
    switch (language) {
      case VolunteerLanguage.en:
        return en;
      case VolunteerLanguage.ta:
        return ta;
      case VolunteerLanguage.si:
        return si;
    }
  }

  String get backTooltip => _pick('Back', 'பின்செல்', 'ආපසු');
  String get selectLanguageTitle => _pick(
    'Select Language',
    'மொழியைத் தேர்ந்தெடுக்கவும்',
    'භාෂාව තෝරන්න',
  );

  // Header / Title / Stepper
  String get volunteerRegistrationEyebrow => _pick(
    'VOLUNTEER REGISTRATION',
    'தன்னார்வலர் பதிவு',
    'ස්වේච්ඡා ලියාපදිංචිය',
  );
  String get personalDetailsTitle => _pick(
    'Personal details',
    'தனிப்பட்ட விவரங்கள்',
    'පුද්ගලික විස්තර',
  );
  String get stepSubtitle => _pick(
    'Step 1 of 3 · Takes about 3 minutes',
    'படி 1 / 3 · சுமார் 3 நிமிடங்கள் ஆகும்',
    'පියවර 1 / 3 · මිනිත්තු 3ක් පමණ ගතවේ',
  );
  String get stepPersonal => _pick('Personal', 'தனிப்பட்ட', 'පුද්ගලික');
  String get stepSkills => _pick('Skills', 'திறன்கள்', 'කුසලතා');
  String get stepVerify => _pick('Verify', 'சரிபார்ப்பு', 'තහවුරු');

  // Account card
  String get emailLabel => _pick('Email', 'மின்னஞ்சல்', 'විද්‍යුත් තැපෑල');
  String get sendOtpLabel => _pick('Send OTP', 'OTP அனுப்பு', 'OTP එවන්න');
  String get verifiedBadgeLabel =>
      _pick('Verified', 'சரிபார்க்கப்பட்டது', 'තහවුරු කළා');

  // Email Verification Popup (Volunteer_02)
  String get emailVerificationEyebrow => _pick(
    'EMAIL VERIFICATION',
    'மின்னஞ்சல் சரிபார்ப்பு',
    'විද්‍යුත් තැපැල් තහවුරු කිරීම',
  );
  String get checkYourInboxTitle => _pick(
    'Check your inbox',
    'உங்கள் இன்பாக்ஸைச் சரிபார்க்கவும்',
    'ඔබගේ ඉන්බොක්ස් පරීක්ෂා කරන්න',
  );
  String get enter6DigitCodeSubtitle => _pick(
    'Enter the 6-digit code we sent to',
    'நாம் அனுப்பிய 6 இலக்கக் குறியீட்டை உள்ளிடவும்',
    'අප විසින් එවන ලද ඉලක්කම් 6 කේතය ඇතුළත් කරන්න',
  );
  String get verifyButtonLabel =>
      _pick('Verify', 'சரிபார்', 'තහවුරු කරන්න');
  String get resendCodeInPrefix => _pick(
    'Resend code in ',
    'குறியீட்டை மீண்டும் அனுப்ப ',
    'කේතය නැවත එවීමට ',
  );
  String get resendCodeActionLabel => _pick(
    'Resend code',
    'குறியீட்டை மீண்டும் அனுப்பு',
    'කේතය නැවත එවන්න',
  );
  String get expiresInFiveMinSuffix => _pick(
    ' · Expires in 5 min',
    ' · 5 நிமிடத்தில் காலாவதியாகும்',
    ' · මිනිත්තු 5කින් කල් ඉකුත් වේ',
  );
  String get invalidOtpError => _pick(
    'Invalid verification code. Please check and try again.',
    'தவறான சரிபார்ப்பு குறியீடு. சரிபார்த்து மீண்டும் முயற்சிக்கவும்.',
    'වලංගු නොවන තහවුරු කිරීමේ කේතයකි. පරීක්ෂා කර නැවත උත්සාහ කරන්න.',
  );
  String get expiredOtpError => _pick(
    'This OTP has expired. Please request a new code.',
    'இந்த OTP காலாவதியாகிவிட்டது. புதிய குறியீட்டைப் பெறவும்.',
    'මෙම OTP කේතය කල් ඉකුත් වී ඇත. නව කේතයක් ඉල්ලන්න.',
  );
  String get closeTooltip => _pick('Close', 'மூடு', 'වසන්න');
  String get fromYourAccountPrefix => _pick(
    'From your account · ',
    'உங்கள் கணக்கிலிருந்து · ',
    'ඔබගේ ගිණුමෙන් · ',
  );
  String get editInProfileLabel =>
      _pick('Edit in profile', 'சுயவிவரத்தில் திருத்து', 'පැතිකඩේ සංස්කරණය කරන්න');

  // Pending / unlocked status notices
  String get verifyEmailToUnlock => _pick(
    'Verify your email to unlock the form below.',
    'கீழுள்ள படிவத்தைத் திறக்க உங்கள் மின்னஞ்சலைச் சரிபார்க்கவும்.',
    'පහත පෝරමය විවෘත කිරීමට ඔබගේ විද්‍යුත් තැපෑල තහවුරු කරන්න.',
  );
  String get emailVerifiedUnlockedNotice => _pick(
    'Email verified. Complete the form below to continue.',
    'மின்னஞ்சல் சரிபார்க்கப்பட்டது. தொடர கீழுள்ள படிவத்தை நிரப்பவும்.',
    'විද්‍යුත් තැපෑල තහවුරු කරන ලදී. ඉදිරියට යාමට පහත පෝරමය සම්පූර්ණ කරන්න.',
  );
  String get otpPendingBackendMessage => _pick(
    'Email OTP verification service is pending backend integration.',
    'மின்னஞ்சல் OTP சரிபார்ப்பு சேவை பின்னணி இணைப்புக்காக காத்திருக்கிறது.',
    'විද්‍යුත් තැපැල් OTP තහවුරු කිරීමේ සේවාව පසුබිම් ඒකාබද්ධ කිරීම සඳහා පොරොත්තුවෙන් පවතී.',
  );
  String get editProfileInfoMessage => _pick(
    'Account profile editing is managed from your ARAN / RescueLink profile.',
    'கணக்கு விவரங்களை உங்கள் ARAN / RescueLink சுயவிவரத்தில் மாற்றலாம்.',
    'ගිණුම් විස්තර ඔබගේ ARAN / RescueLink පැතිකඩෙන් සංස්කරණය කළ හැක.',
  );

  // Location card
  String get locationSectionTitle =>
      _pick('LOCATION', 'இருப்பிடம்', 'ස්ථානය');
  String get districtLabel => _pick('District', 'மாவட்டம்', 'දිස්ත්‍රික්කය');
  String get selectDistrictPlaceholder =>
      _pick('Select district', 'மாவட்டத்தைத் தேர்ந்தெடுக்கவும்', 'දිස්ත්‍රික්කය තෝරන්න');
  String get selectDistrictModalTitle =>
      _pick('Select District', 'மாவட்டத்தைத் தேர்ந்தெடுக்கவும்', 'දිස්ත්‍රික්කය තෝරන්න');
  String get dsDivisionLabel => _pick(
    'DS Division',
    'பிரதேச செயலகம் (DS)',
    'ප්‍රාදේශීය ලේකම් කොට්ඨාසය',
  );
  String get selectDistrictFirstPlaceholder => _pick(
    'Select a district first',
    'முதலில் மாவட்டத்தைத் தேர்ந்தெடுக்கவும்',
    'පළමුව දිස්ත්‍රික්කයක් තෝරන්න',
  );
  String get selectDsDivisionPlaceholder => _pick(
    'Select DS Division',
    'பிரதேச செயலகத்தைத் தேர்ந்தெடுக்கவும்',
    'ප්‍රාදේශීය ලේකම් කොට්ඨාසය තෝරන්න',
  );
  String get selectDsDivisionModalTitle => _pick(
    'Select DS Division',
    'பிரதேச செயலகத்தைத் தேர்ந்தெடுக்கவும்',
    'ප්‍රාදේශීය ලේකම් කොට්ඨාසය තෝරන්න',
  );
  String get currentAddressLabel =>
      _pick('Current address', 'தற்போதைய முகவரி', 'වත්මන් ලිපිනය');
  String get currentAddressPlaceholder => _pick(
    'House no, street, town',
    'வீட்டு எண், தெரு, நகரம்',
    'නිවසේ අංකය, වීදිය, නගරය',
  );

  // Emergency contact card
  String get emergencyContactSectionTitle => _pick(
    'EMERGENCY CONTACT',
    'அவசர தொடர்பு',
    'හදිසි සම්බන්ධතා',
  );
  String additionalContactHeader(int number) => _pick(
    'Additional contact $number',
    'கூடுதல் தொடர்பு $number',
    'අමතර සම්බන්ධතාව $number',
  );
  String get contactNameLabel =>
      _pick('Contact name', 'தொடர்பு பெயர்', 'සම්බන්ධතා නම');
  String get contactNamePlaceholder =>
      _pick('Full name', 'முழுப் பெயர்', 'සම්පූර්ණ නම');
  String get relationshipLabel =>
      _pick('Relationship', 'உறவுமுறை', 'සම්බන්ධතාවය');
  String get selectRelationshipPlaceholder => _pick(
    'Select relationship',
    'உறவுமுறையைத் தேர்ந்தெடுக்கவும்',
    'සම්බන්ධතාවය තෝරන්න',
  );
  String get selectRelationshipModalTitle => _pick(
    'Select Relationship',
    'உறவுமுறையைத் தேர்ந்தெடுக்கவும்',
    'සම්බන්ධතාවය තෝරන්න',
  );
  String get specifyRelationshipLabel => _pick(
    'Specify relationship',
    'உறவுமுறையைக் குறிப்பிடவும்',
    'සම්බන්ධතාවය සඳහන් කරන්න',
  );
  String get specifyRelationshipPlaceholder => _pick(
    'Enter relationship',
    'உறவுமுறையை உள்ளிடவும்',
    'සම්බන්ධතාවය ඇතුළත් කරන්න',
  );
  String get contactNumberLabel =>
      _pick('Contact number', 'தொடர்பு எண்', 'දුරකථන අංකය');
  String get contactNumberPlaceholder => '7X XXX XXXX';

  String get accountHolderFallback => _pick(
        'Account Holder',
        'கணக்கு வைத்திருப்பவர்',
        'ගිණුම් හිමියා',
      );
  String get notAddedFallback =>
      _pick('Not added', 'சேர்க்கப்படவில்லை', 'එක් කර නැත');
  String get volunteerDefaultName =>
      _pick('Volunteer', 'தன்னார்வலர்', 'ස්වේච්ඡා සේවකයා');

  String districtDisplayName(String canonicalDistrict) {
    final trimmed = canonicalDistrict.trim();
    if (trimmed.isEmpty || isEnglish) return trimmed;
    final entry = kSriLankaDistrictTranslations[trimmed];
    if (entry == null) return trimmed;
    return isTamil ? entry.ta : entry.si;
  }

  String dsDivisionDisplayName(
    String canonicalDivision, {
    String? district,
  }) {
    final trimmed = canonicalDivision.trim();
    if (trimmed.isEmpty || isEnglish) return trimmed;
    final entry = kSriLankaDsDivisionTranslations[trimmed] ??
        kSriLankaDistrictTranslations[trimmed];
    if (entry == null) return trimmed;
    return isTamil ? entry.ta : entry.si;
  }

  String areaOrLocationDisplayName(String rawLocation) {
    final trimmed = rawLocation.trim();
    if (trimmed.isEmpty || isEnglish) return trimmed;
    final direct = kSriLankaDsDivisionTranslations[trimmed] ??
        kSriLankaDistrictTranslations[trimmed];
    if (direct != null) {
      return isTamil ? direct.ta : direct.si;
    }
    if (trimmed.contains(' · ')) {
      return trimmed
          .split(' · ')
          .map((part) => dsDivisionDisplayName(part))
          .join(' · ');
    }
    if (trimmed.contains(', ')) {
      return trimmed
          .split(', ')
          .map((part) => dsDivisionDisplayName(part))
          .join(', ');
    }
    return trimmed;
  }

  String sosLocationDisplayTitle(VolunteerSosLocationSnapshot location) {
    return [
      if (location.area.trim().isNotEmpty)
        areaOrLocationDisplayName(location.area.trim()),
      if (location.district.trim().isNotEmpty)
        districtDisplayName(location.district.trim()),
    ].join(', ');
  }
  String get addAnotherContact => _pick(
    'Add another contact',
    'மற்றொரு தொடர்பைச் சேர்க்கவும்',
    'තවත් සම්බන්ධතාවක් එක් කරන්න',
  );
  String get removeContactTooltip =>
      _pick('Remove contact', 'தொடர்பை நீக்கவும்', 'සම්බන්ධතාව ඉවත් කරන්න');

  // Continue CTA
  String get continueButtonLabel =>
      _pick('Continue', 'தொடரவும்', 'ඉදිරියට යන්න');

  // Validation messages
  String get districtRequiredError => _pick(
    'Please select your district',
    'தயவுசெய்து உங்கள் மாவட்டத்தைத் தேர்ந்தெடுக்கவும்',
    'කරුණාකර ඔබගේ දිස්ත්‍රික්කය තෝරන්න',
  );
  String get dsDivisionRequiredError => _pick(
    'Please select your DS Division',
    'தயவுசெய்து உங்கள் பிரதேச செயலகத்தைத் தேர்ந்தெடுக்கவும்',
    'කරුණාකර ඔබගේ ප්‍රාදේශීය ලේකම් කොට්ඨාසය තෝරන්න',
  );
  String get addressRequiredError => _pick(
    'Please enter your current address',
    'தயவுசெய்து உங்கள் தற்போதைய முகவரியை உள்ளிடவும்',
    'කරුණාකර ඔබගේ වත්මන් ලිපිනය ඇතුළත් කරන්න',
  );
  String get contactNameRequiredError => _pick(
    'Please enter emergency contact name',
    'தயவுசெய்து அவசர தொடர்பு பெயரை உள்ளிடவும்',
    'කරුණාකර හදිසි සම්බන්ධතා නම ඇතුළත් කරන්න',
  );
  String get relationshipRequiredError => _pick(
    'Please select a relationship',
    'தயவுசெய்து உறவுமுறையைத் தேர்ந்தெடுக்கவும்',
    'කරුණාකර සම්බන්ධතාවය තෝරන්න',
  );
  String get customRelationshipRequiredError => _pick(
    'Please specify the relationship',
    'தயவுசெய்து உறவுமுறையைக் குறிப்பிடவும்',
    'කරුණාකර සම්බන්ධතාවය සඳහන් කරන්න',
  );
  String get contactPhoneRequiredError => _pick(
    'Please enter a valid Sri Lankan mobile number (+94 7X XXX XXXX)',
    'தயவுசெய்து சரியான இலங்கை கைபேசி எண்ணை உள்ளிடவும் (+94 7X XXX XXXX)',
    'කරුණාකර වලංගු ශ්‍රී ලංකා ජංගම දුරකථන අංකයක් ඇතුළත් කරන්න (+94 7X XXX XXXX)',
  );

  String relationshipDisplayLabel(String canonicalKey) {
    switch (canonicalKey) {
      case 'Father':
        return _pick('Father', 'தந்தை', 'පියා');
      case 'Mother':
        return _pick('Mother', 'தாய்', 'මව');
      case 'Brother':
        return _pick('Brother', 'சகோதரன்', 'සහෝදරයා');
      case 'Sister':
        return _pick('Sister', 'சகோதரி', 'සහෝදරිය');
      case 'Spouse':
        return _pick('Spouse', 'வாழ்க்கைத் துணை', 'කලත්‍රයා');
      case 'Son':
        return _pick('Son', 'மகன்', 'පුතා');
      case 'Daughter':
        return _pick('Daughter', 'மகள்', 'දුව');
      case 'Relative':
        return _pick('Relative', 'உறவினர்', 'ඥාතියා');
      case 'Friend':
        return _pick('Friend', 'நண்பர்', 'මිතුරා');
      case 'Guardian':
        return _pick('Guardian', 'பாதுகாவலர்', 'භාරකරු');
      case 'Other':
        return _pick('Other', 'மற்றவை', 'වෙනත්');
      default:
        return canonicalKey;
    }
  }

  // Skills & Availability (VOL-04)
  String get skillsAvailabilityTitle => _pick(
    'Skills & availability',
    'திறன்கள் & நேரம்',
    'කුසලතා සහ ලබාගත හැකි වේලාවන්',
  );
  String get skillsStepSubtitle => _pick(
    'Step 2 of 3 · Helps us match you to the right tasks',
    'படி 2 / 3 · சரியான பணிகளைப் பொருத்த உதவுகிறது',
    'පියවර 2 / 3 · ඔබට සුදුසු කාර්යයන් ගැලපීමට උපකාරී වේ',
  );
  String get skillsSectionTitle =>
      _pick('SKILLS', 'திறன்கள்', 'කුසලතා');
  String get whatCanYouHelpWithLabel => _pick(
    'What can you help with?',
    'நீங்கள் எதில் உதவ முடியும்?',
    'ඔබට උදව් කළ හැක්කේ කුමන දේ සඳහාද?',
  );
  String get vehicleAvailableLabel => _pick(
    'Vehicle available (for driving)',
    'உள்ள வாகனம் (ஓட்டுதலுக்கு)',
    'පවතින වාහනය (රිය පැදවීම සඳහා)',
  );
  String get vehicleAvailablePlaceholder => _pick(
    'e.g. Three-wheeler, van, lorry',
    'எ.கா. முச்சக்கர வண்டி, வேன், லாரி',
    'උදා: ත්‍රිරෝද රථය, වෑන්, ලොරි',
  );
  String get pleaseSpecifyOtherLabel => _pick(
    'Please specify (for other)',
    'தயவுசெய்து குறிப்பிடவும் (மற்றவை)',
    'කරුණාකර සඳහන් කරන්න (වෙනත්)',
  );

  String get skillsRequiredValidationError => _pick(
    'Please select at least one skill.',
    'தயவுசெய்து குறைந்தது ஒரு திறமையையாவது தேர்ந்தெடுக்கவும்.',
    'කරුණාකර අවම වශයෙන් එක් කුසලතාවක්වත් තෝරන්න.',
  );

  String get availabilityRequiredValidationError => _pick(
    'Please select when you are usually free.',
    'நீங்கள் எப்போது கிடைப்பீர்கள் என்பதைத் தேர்ந்தெடுக்கவும்.',
    'ඔබ සාමාන්‍යයෙන් නිදහස් වේලාව තෝරන්න.',
  );

  String get travelDistanceRequiredValidationError => _pick(
    'Please select how far you can travel.',
    'நீங்கள் எவ்வளவு தூரம் பயணிக்க முடியும் என்பதைத் தேர்ந்தெடுக்கவும்.',
    'ඔබට ගමන් කළ හැකි දුර තෝරන්න.',
  );

  String get vehicleDetailsRequiredValidationError => _pick(
    'Please enter the vehicle available for driving.',
    'ஓட்டுவதற்கு உள்ள வாகன விவரத்தை உள்ளிடவும்.',
    'රිය පැදවීම සඳහා ඇති වාහනය සඳහන් කරන්න.',
  );

  String get otherSkillDetailsRequiredValidationError => _pick(
    'Please specify your other skill.',
    'உங்கள் மற்ற திறமையைக் குறிப்பிடவும்.',
    'කරුණාකර ඔබේ වෙනත් කුසලතාව සඳහන් කරන්න.',
  );
  String get pleaseSpecifyOtherPlaceholder => _pick(
    'e.g. cooking, counselling',
    'எ.கா. சமையல், ஆலோசனை',
    'උදා: ඉවුම් පිහුම්, උපදේශනය',
  );
  String get availabilitySectionTitle =>
      _pick('AVAILABILITY', 'கிடைக்கும் நேரம்', 'ලබාගත හැකි බව');
  String get whenFreeLabel => _pick(
    'When are you usually free?',
    'நீங்கள் எப்போது பொதுவாக ஓய்வாக இருப்பீர்கள்?',
    'ඔබ සාමාන්‍යයෙන් නිදහස් වන්නේ කවදාද?',
  );
  String get howFarTravelLabel => _pick(
    'How far can you travel?',
    'நீங்கள் எவ்வளவு தூரம் பயணிக்க முடியும்?',
    'ඔබට කොපමණ දුරක් ගමන් කළ හැකිද?',
  );

  String skillDisplayLabel(String canonicalKey) {
    switch (canonicalKey) {
      case 'First aid / Medical':
        return _pick(
          'First aid / Medical',
          'முதலுதவி / மருத்துவம்',
          'ප්‍රථමාධාර / වෛද්‍ය',
        );
      case 'First Aid':
        return _pick('First Aid', 'முதலுதவி', 'ප්‍රථමාධාර');
      case 'Swimming / Water rescue':
        return _pick(
          'Swimming / Water rescue',
          'நீச்சல் / நீர் மீட்பு',
          'පිහිනීම / ජල මුදාගැනීම',
        );
      case 'Driving':
        return _pick('Driving', 'வாகனம் ஓட்டுதல்', 'රිය පැදවීම');
      case 'Logistics & packing':
        return _pick(
          'Logistics & packing',
          'தளவாடங்கள் & பேக்கிங்',
          'සැපයුම් සහ ඇසුරුම්',
        );
      case 'Other':
        return _pick('Other', 'மற்றவை', 'වෙනත්');
      default:
        return canonicalKey;
    }
  }

  String vehicleDisplayLabel(String rawVehicle) {
    final trimmed = rawVehicle.trim();
    if (trimmed.isEmpty || isEnglish) return trimmed;
    switch (trimmed.toLowerCase()) {
      case 'van or three-wheeler':
        return _pick(
          trimmed,
          'வேன் அல்லது முச்சக்கர வண்டி',
          'වෑන් රථයක් හෝ ත්‍රිරෝද රථයක්',
        );
      case 'three-wheeler':
        return _pick(trimmed, 'முச்சக்கர வண்டி', 'ත්‍රිරෝද රථය');
      case 'van':
        return _pick(trimmed, 'வேன்', 'වෑන් රථය');
      case 'lorry':
        return _pick(trimmed, 'லாரி', 'ලොරිය');
      case 'car':
        return _pick(trimmed, 'கார்', 'මෝටර් රථය');
      case 'motorbike':
      case 'motorcycle':
        return _pick(trimmed, 'மோட்டார் சைக்கிள்', 'යතුරුපැදිය');
      default:
        return trimmed;
    }
  }

  String availabilityDisplayLabel(String canonicalKey) {
    switch (canonicalKey) {
      case 'Weekdays':
        return _pick('Weekdays', 'வார நாட்கள்', 'සතියේ දින');
      case 'Weekends':
        return _pick('Weekends', 'வார இறுதி நாட்கள்', 'සති අන්ත');
      case 'Anytime':
        return _pick('Anytime', 'எப்போது வேண்டுமானாலும்', 'ඕනෑම වේලාවක');
      case 'Nights only':
        return _pick('Nights only', 'இரவுகளில் மட்டும்', 'රාත්‍රී කාලයේ පමණි');
      default:
        return canonicalKey;
    }
  }

  String travelDistanceDisplayLabel(String canonicalKey) {
    switch (canonicalKey) {
      case 'Up to 5 km':
        return _pick('Up to 5 km', '5 கி.மீ வரை', 'කි.මී. 5 දක්වා');
      case 'Up to 25 km':
        return _pick('Up to 25 km', '25 கி.மீ வரை', 'කි.මී. 25 දක්වා');
      case 'Whole district':
        return _pick('Whole district', 'மாவட்டம் முழுவதும்', 'මුළු දිස්ත්‍රික්කයම');
      case 'Anywhere':
        return _pick('Anywhere', 'எங்கும்', 'ඕනෑම තැනකට');
      default:
        return canonicalKey;
    }
  }

  // --- VOL-05 Identity Verification ---

  String get volunteerRegistrationHeadline => _pick(
        'Volunteer Registration',
        'தன்னார்வலர் பதிவு',
        'ස්වේච්ඡා සේවක ලියාපදිංචිය',
      );

  String get step3Subtitle => _pick(
        'Step 3 of 3 · Identity verification',
        'படி 3 / 3 · அடையாள சரிபார்ப்பு',
        'පියවර 3 / 3 · අනන්‍යතා තහවුරු කිරීම',
      );

  String get idSecurityNotice => _pick(
        'Your ID and photo are encrypted and used only to confirm you are a real volunteer. They are never shown publicly.',
        'நீங்கள் உண்மையான தன்னார்வலர் என்பதை உறுதிப்படுத்த மட்டுமே உங்கள் அடையாள அட்டையும் புகைப்படமும் பயன்படுத்தப்படுகின்றன. அவை பொதுவில் காட்டப்படாது.',
        'ඔබ සැබෑ ස්වේච්ඡා සේවකයෙකු බව තහවුරු කිරීමට පමණක් ඔබේ හැඳුනුම්පත සහ ඡායාරූපය භාවිත කෙරේ. ඒවා ප්‍රසිද්ධියේ නොපෙන්වයි.',
      );

  String get identityDocumentSectionTitle => _pick(
        'Identity Document',
        'அடையாள ஆவணம்',
        'අනන්‍යතා ලේඛනය',
      );

  String get idTypeLabel => _pick('ID type', 'அடையாள வகை', 'හැඳුනුම්පත් වර්ගය');

  String idTypeDisplayName(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return _pick(
          'National Identity Card (NIC)',
          'தேசிய அடையாள அட்டை (NIC)',
          'ජාතික හැඳුනුම්පත (NIC)',
        );
      case VolunteerIdType.passport:
        return _pick('Passport', 'கடவுச்சீட்டு', 'ගමන් බලපත්‍රය');
      case VolunteerIdType.drivingLicence:
        return _pick(
          'Driving Licence',
          'சாரதி அனுமதிப்பத்திரம்',
          'රියදුරු බලපත්‍රය',
        );
    }
  }

  String documentNumberLabel(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return _pick('NIC number', 'NIC இலக்கம்', 'NIC අංකය');
      case VolunteerIdType.passport:
        return _pick(
          'Passport number',
          'கடவுச்சீட்டு இலக்கம்',
          'ගමන් බලපත්‍ර අංකය',
        );
      case VolunteerIdType.drivingLicence:
        return _pick(
          'Driving licence number',
          'சாரதி அனுமதிப்பத்திர இலக்கம்',
          'රියදුරු බලපත්‍ර අංකය',
        );
    }
  }

  String documentNumberHint(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return _pick(
          'e.g. 200012345678',
          'எ.கா. 200012345678',
          'උදා. 200012345678',
        );
      case VolunteerIdType.passport:
        return _pick('e.g. P1234567', 'எ.கா. P1234567', 'උදා. P1234567');
      case VolunteerIdType.drivingLicence:
        return _pick(
          'e.g. B1234567 or 1234567',
          'எ.கா. B1234567 அல்லது 1234567',
          'උදා. B1234567 හෝ 1234567',
        );
    }
  }

  String documentNumberHelper(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return _pick(
          'Old format: 9 digits + V/X · New format: 12 digits',
          'பழைய வடிவம்: 9 இலக்கங்கள் + V/X · புதிய வடிவம்: 12 இலக்கங்கள்',
          'පැරණි ආකෘතිය: ඉලක්කම් 9 + V/X · නව ආකෘතිය: ඉලක්කම් 12',
        );
      case VolunteerIdType.passport:
        return _pick(
          'Ordinary: P + 7 digits · Official: OL + digits · Diplomatic: D + digits',
          'சாதாரணம்: P + 7 இலக்கங்கள் · அலுவல்: OL + இலக்கங்கள் · இராஜதந்திர: D + இலக்கங்கள்',
          'සාමාන්‍ය: P + ඉලක්කම් 7 · නිල: OL + ඉලක්කම් · රාජ්‍යතාන්ත්‍රික: D + ඉලක්කම්',
        );
      case VolunteerIdType.drivingLicence:
        return _pick(
          'Old format: 7 digits · Smart card: 1 letter + 7 digits',
          'பழைய வடிவம்: 7 இலக்கங்கள் · ஸ்மார்ட் அட்டை: 1 எழுத்து + 7 இலக்கங்கள்',
          'පැරණි ආකෘතිය: ඉලක්කම් 7 · ස්මාර්ට් කාඩ්: අකුරු 1 + ඉලක්කම් 7',
        );
    }
  }

  String documentNumberError(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return _pick(
          'Enter a valid NIC (9 digits + V/X or 12 digits)',
          'சரியான NIC இலக்கத்தை உள்ளிடவும் (9 இலக்கங்கள் + V/X அல்லது 12 இலக்கங்கள்)',
          'වලංගු NIC අංකයක් ඇතුළත් කරන්න (ඉලක්කම් 9 + V/X හෝ ඉලක්කම් 12)',
        );
      case VolunteerIdType.passport:
        return _pick(
          'Please enter a valid passport number.',
          'தயவுசெய்து சரியான கடவுச்சீட்டு இலக்கத்தை உள்ளிடவும்.',
          'කරුණාකර වලංගු ගමන් බලපත්‍ර අංකයක් ඇතුළත් කරන්න.',
        );
      case VolunteerIdType.drivingLicence:
        return _pick(
          'Please enter a valid driving licence number.',
          'தயவுசெய்து சரியான சாரதி அனுமதிப்பத்திர இலக்கத்தை உள்ளிடவும்.',
          'කරුණාකර වලංගු රියදුරු බලපත්‍ර අංකයක් ඇතුළත් කරන්න.',
        );
    }
  }

  String frontDocumentTitle(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return _pick('Front of NIC', 'NIC முன்பக்கம்', 'NIC ඉදිරිපස');
      case VolunteerIdType.passport:
        return _pick(
          'Front of Passport',
          'கடவுச்சீட்டு முன்பக்கம்',
          'ගමන් බලපත්‍රයේ ඉදිරිපස',
        );
      case VolunteerIdType.drivingLicence:
        return _pick(
          'Front of Licence',
          'அனுமதிப்பத்திர முன்பக்கம்',
          'බලපත්‍රයේ ඉදිරිපස',
        );
    }
  }

  String backDocumentTitle(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return _pick('Back of NIC', 'NIC பின்பக்கம்', 'NIC පිටුපස');
      case VolunteerIdType.passport:
        return _pick(
          'Back of Passport',
          'கடவுச்சீட்டு பின்பக்கம்',
          'ගමන් බලපත්‍රයේ පිටුපස',
        );
      case VolunteerIdType.drivingLicence:
        return _pick(
          'Back of Licence',
          'அனுமதிப்பத்திர பின்பக்கம்',
          'බලපත්‍රයේ පිටුපස',
        );
    }
  }

  String get tapToUploadOrScan => _pick(
        'Tap to upload or scan',
        'பதிவேற்ற அல்லது ஸ்கேன் செய்ய தட்டவும்',
        'උඩුගත කිරීමට හෝ ස්කෑන් කිරීමට තට්ටු කරන්න',
      );

  String get uploadedTapToRetake => _pick(
        'Uploaded · Tap to retake',
        'தேர்ந்தெடுக்கப்பட்டது · மீண்டும் எடுக்க தட்டவும்',
        'තෝරාගන්නා ලදී · නැවත ගැනීමට තට්ටු කරන්න',
      );

  String get chooseDocumentSourceTitle => _pick(
        'Select Document Image',
        'ஆவணப் படத்தைத் தேர்ந்தெடுக்கவும்',
        'ලේඛන රූපය තෝරන්න',
      );

  String get takePhotoWithCameraOption => _pick(
        'Take photo with camera',
        'கேமரா மூலம் படம் எடுக்கவும்',
        'කැමරාවෙන් ඡායාරූපයක් ගන්න',
      );

  String get chooseFromGalleryOption => _pick(
        'Choose from gallery',
        'கேலரியில் இருந்து தேர்ந்தெடுக்கவும்',
        'ගැලරියෙන් තෝරන්න',
      );

  String get removeImageOption => _pick(
        'Remove selected image',
        'தேர்ந்தெடுத்த படத்தை அகற்று',
        'තෝරාගත් රූපය ඉවත් කරන්න',
      );

  String get unsupportedImageFormatError => _pick(
        'Unsupported file type. Use JPG, PNG, or WebP.',
        'ஆதரிக்கப்படாத கோப்பு வகை. JPG, PNG அல்லது WebP ஐப் பயன்படுத்தவும்.',
        'සහාය නොදක්වන ගොනු වර්ගයකි. JPG, PNG හෝ WebP භාවිත කරන්න.',
      );

  String get imageTooLargeError => _pick(
        'Image file is too large. Maximum size is 5 MB.',
        'படக் கோப்பு மிகப் பெரியது. அதிகபட்சம் 5 MB.',
        'රූප ගොනුව ඉතා විශාලයි. උපරිම ප්‍රමාණය 5 MB වේ.',
      );

  String get imagePickerUnavailableError => _pick(
        'Could not open image picker or read the selected file.',
        'படத் தேர்வியைத் திறக்க அல்லது கோப்பைப் படிக்க முடியவில்லை.',
        'රූප තේරීම විවෘත කිරීමට හෝ ගොනුව කියවීමට නොහැකි විය.',
      );

  String get liveFacePhotoTitle => _pick(
        'Live Face Photo',
        'நேரடி முகப் புகைப்படம்',
        'සජීවී මුහුණු ඡායාරූපය',
      );

  String get liveFacePhotoHelper => _pick(
        'Face the camera in good light. No caps or sunglasses.',
        'நல்ல வெளிச்சத்தில் கேமராவை நோக்கவும். தொப்பி அல்லது கூலிங் கிளாஸ் வேண்டாம்.',
        'හොඳ ආලෝකය යටතේ කැමරාව දෙස බලන්න. තොප්පි හෝ අව් කණ්ණාඩි පැළඳ නොසිටින්න.',
      );

  String get takePhotoButton =>
      _pick('Take photo', 'புகைப்படம் எடுக்கவும்', 'ඡායාරූපයක් ගන්න');

  String get retakePhotoButton => _pick(
        'Retake photo',
        'மீண்டும் புகைப்படம் எடுக்கவும்',
        'ඡායාරූපය නැවත ගන්න',
      );

  String get facePhotoCapturedBadge => _pick(
        'Face photo captured',
        'முகப் புகைப்படம் எடுக்கப்பட்டது',
        'මුහුණු ඡායාරූපය ගන්නා ලදී',
      );

  String get cameraCaptureSubtitle => _pick(
        'Look directly at the front camera in good lighting.',
        'நல்ல வெளிச்சத்தில் முன்பக்க கேமராவை நேராகப் பார்க்கவும்.',
        'හොඳ ආලෝකය යටතේ ඉදිරිපස කැමරාව දෙස කෙලින් බලන්න.',
      );

  String get cameraDocumentCaptureSubtitle => _pick(
        'Place your identity document clearly inside the frame in good lighting.',
        'நல்ல வெளிச்சத்தில் உங்கள் அடையாள ஆவணத்தை சட்டத்திற்குள் தெளிவாக வைக்கவும்.',
        'හොඳ ආලෝකය යටතේ ඔබේ හැඳුනුම්පත් ලේඛනය රාමුව තුළ පැහැදිලිව තබන්න.',
      );

  String get cameraDocumentUnavailableError => _pick(
        'Camera is unavailable on this device. Please ensure a camera is connected.',
        'இந்த சாதனத்தில் கேமரா கிடைக்கவில்லை. கேமரா இணைக்கப்பட்டுள்ளதா என்பதை உறுதிப்படுத்தவும்.',
        'මෙම උපාංගයේ කැමරාව නොමැත. කැමරාවක් සම්බන්ධ කර ඇති බව තහවුරු කරන්න.',
      );

  String get cameraDocumentPermissionDeniedError => _pick(
        'Camera permission denied. Allow camera access to capture your identity document.',
        'கேமரா அனுமதி மறுக்கப்பட்டது. அடையாள ஆவணத்தைப் படம்பிடிக்க கேமரா அணுகலை அனுமதிக்கவும்.',
        'කැමරා අවසරය ප්‍රතික්ෂේප විය. හැඳුනුම්පත ඡායාරූපගත කිරීමට කැමරා අවසරය ලබා දෙන්න.',
      );

  String get cameraPreviewInstruction => _pick(
        'Review your photo. Make sure details are clear and readable.',
        'உங்கள் புகைப்படத்தைச் சரிபார்க்கவும். விவரங்கள் தெளிவாக இருப்பதை உறுதிசெய்யவும்.',
        'ඔබගේ ඡායාරූපය පරීක්ෂා කරන්න. විස්තර පැහැදිලිව පෙනෙන බව තහවුරු කරන්න.',
      );

  String get retakeCameraPhotoButton =>
      _pick('Retake', 'மீண்டும் எடு', 'නැවත ගන්න');

  String get confirmCameraPhotoButton =>
      _pick('Use Photo', 'படத்தைப் பயன்படுத்து', 'ඡායාරූපය භාවිත කරන්න');

  String get cameraFrontUnavailableError => _pick(
        'Front camera is unavailable on this device.',
        'இந்த சாதனத்தில் முன்பக்க கேமரா கிடைக்கவில்லை.',
        'මෙම උපාංගයේ ඉදිරිපස කැමරාව නොමැත.',
      );

  String get cameraPermissionDeniedError => _pick(
        'Camera permission denied. Enable camera access to capture your live face photo.',
        'கேமரா அனுமதி மறுக்கப்பட்டது. நேரடி முகப் புகைப்படம் எடுக்க கேமரா அணுகலை இயக்கவும்.',
        'කැමරා අවසරය ප්‍රතික්ෂේප විය. සජීවී මුහුණු ඡායාරූපය ගැනීමට කැමරා අවසරය ලබා දෙන්න.',
      );

  String get cameraCaptureFailedError => _pick(
        'Could not capture face photo. Please try again.',
        'முகப் புகைப்படத்தை எடுக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
        'මුහුණු ඡායාරූපය ගැනීමට නොහැකි විය. කරුණාකර නැවත උත්සාහ කරන්න.',
      );

  String get confirmationCheckboxLabel => _pick(
        'I confirm these details are accurate and I am willing to volunteer during emergencies.',
        'இந்த விவரங்கள் துல்லியமானவை என்றும் அவசர காலங்களில் தன்னார்வத் தொண்டு செய்யத் தயாராக உள்ளேன் என்றும் உறுதிப்படுத்துகிறேன்.',
        'මෙම විස්තර නිවැරදි බවත් හදිසි අවස්ථාවලදී ස්වේච්ඡාවෙන් සේවය කිරීමට කැමති බවත් මම තහවුරු කරමි.',
      );

  String get byContinuingPrefix => _pick(
        'By continuing you agree to our ',
        'தொடர்வதன் மூலம் எங்கள் ',
        'ඉදිරියට යාමෙන් ඔබ අපගේ ',
      );

  String get privacyNoticeLinkText => _pick(
        'Privacy Notice',
        'தனியுரிமை அறிவிப்பு',
        'රහස්‍යතා දැන්වීම',
      );

  String get privacyNoticePendingTitle => _pick(
        'Privacy Notice',
        'தனியுரிமை அறிவிப்பு',
        'රහස්‍යතා දැන්වීම',
      );

  String get privacyNoticePendingBody => _pick(
        'Terms & Privacy Policy content is pending official approval.',
        'விதிமுறைகள் & தனியுரிமைக் கொள்கை உள்ளடக்கம் அதிகாரப்பூர்வ ஒப்புதலுக்காக நிலுவையில் உள்ளது.',
        'නියමයන් සහ රහස්‍යතා ප්‍රතිපත්ති අන්තර්ගතය නිල අනුමැතිය සඳහා බලාපොරොත්තු වේ.',
      );

  String get closeDialogButton => _pick('Close', 'மூடு', 'වසන්න');

  String missingIdNumberToken(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return _pick('NIC number', 'NIC இலக்கம்', 'NIC අංකය');
      case VolunteerIdType.passport:
        return _pick(
          'passport number',
          'கடவுச்சீட்டு இலக்கம்',
          'ගමන් බලපත්‍ර අංකය',
        );
      case VolunteerIdType.drivingLicence:
        return _pick(
          'licence number',
          'அனுமதிப்பத்திர இலக்கம்',
          'බලපත්‍ර අංකය',
        );
    }
  }

  String missingFrontDocumentToken(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return _pick('front of NIC', 'NIC முன்பக்கம்', 'NIC ඉදිරිපස');
      case VolunteerIdType.passport:
        return _pick(
          'front of passport',
          'கடவுச்சீட்டு முன்பக்கம்',
          'ගමන් බලපත්‍ර ඉදිරිපස',
        );
      case VolunteerIdType.drivingLicence:
        return _pick(
          'front of licence',
          'அனுமதிப்பத்திர முன்பக்கம்',
          'බලපත්‍ර ඉදිරිපස',
        );
    }
  }

  String missingBackDocumentToken(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return _pick('back of NIC', 'NIC பின்பக்கம்', 'NIC පිටුපස');
      case VolunteerIdType.passport:
        return _pick(
          'back of passport',
          'கடவுச்சீட்டு பின்பக்கம்',
          'ගමන් බලපත්‍ර පිටුපස',
        );
      case VolunteerIdType.drivingLicence:
        return _pick(
          'back of licence',
          'அனுமதிப்பத்திர பின்பக்கம்',
          'බලපත්‍ර පිටුපස',
        );
    }
  }

  String get missingFacePhotoToken =>
      _pick('face photo', 'முகப் புகைப்படம்', 'මුහුණු ඡායාරූපය');

  String get missingConfirmationToken =>
      _pick('confirmation', 'உறுதிப்படுத்தல்', 'තහවුරු කිරීම');

  String stillNeededSummary(List<String> items) {
    final prefix = _pick(
      'Still needed: ',
      'இன்னும் தேவை: ',
      'තවමත් අවශ්‍ය: ',
    );
    return '$prefix${items.join(', ')}';
  }

  String get submitButton => _pick('Submit', 'சமர்ப்பி', 'ඉදිරිපත් කරන්න');

  String get submittingButton =>
      _pick('Submitting...', 'சமர்ப்பிக்கிறது...', 'ඉදිරිපත් කරමින්...');

  String get submitBackendPendingMessage => _pick(
        'Volunteer application submission API is not connected yet. Your form entries remain saved here.',
        'தன்னார்வலர் விண்ணப்பச் சமர்ப்பிப்பு API இன்னும் இணைக்கப்படவில்லை. உங்கள் விவரங்கள் இங்கே பாதுகாக்கப்பட்டுள்ளன.',
        'ස්වේච්ඡා අයදුම්පත් ඉදිරිපත් කිරීමේ API තවමත් සම්බන්ධ කර නැත. ඔබේ විස්තර මෙහි සුරැකී ඇත.',
      );

  String get submitFailedMessage => _pick(
        'Could not submit application. Your entered details have been kept—please try again.',
        'விண்ணப்பத்தைச் சமர்ப்பிக்க முடியவில்லை. உங்கள் விவரங்கள் சேமிக்கப்பட்டுள்ளன—மீண்டும் முயற்சிக்கவும்.',
        'අයදුම්පත ඉදිරිපත් කිරීමට නොහැකි විය. ඔබ ඇතුළත් කළ විස්තර සුරැකී ඇත—නැවත උත්සාහ කරන්න.',
      );

  // --- VOL-06 Application Submitted ---

  String get applicationSubmittedHeading => _pick(
        'Application Submitted',
        'விண்ணப்பம் சமர்ப்பிக்கப்பட்டது',
        'අයදුම්පත ඉදිරිපත් කරන ලදී',
      );

  String get applicationSubmittedSubtitle => _pick(
        'Our team is checking your details. Your volunteer application is recorded for identity review.',
        'எங்கள் குழு உங்கள் விவரங்களைச் சரிபார்க்கிறது. உங்கள் தன்னார்வலர் விண்ணப்பம் அடையாள மதிப்பாய்விற்காகப் பதிவு செய்யப்பட்டுள்ளது.',
        'අපගේ කණ්ඩායම ඔබේ විස්තර පරීක්ෂා කරමින් සිටී. ඔබේ ස්වේච්ඡා අයදුම්පත අනන්‍යතා සමාලෝචනය සඳහා සටහන් කර ඇත.',
      );

  String get simulatedPreviewStatusBadge => _pick(
        'Preview Simulation · Live backend review not connected yet',
        'முன்னோட்ட மாதிரி · நேரடி சர்வர் மதிப்பாய்வு இன்னும் இணைக்கப்படவில்லை',
        'පෙරදසුන් අනුකරණය · සජීවී සේවාදායක සමාලෝචනය තවම සම්බන්ධ නැත',
      );

  String get timelineSubmittedTitle => _pick(
        'Application submitted',
        'விண்ணப்பம் சமர்ப்பிக்கப்பட்டது',
        'අයදුම්පත ඉදිරිපත් කරන ලදී',
      );

  String get timelineAdminReviewTitle => _pick(
        'Admin identity review',
        'நிர்வாக அடையாள மதிப்பாய்வு',
        'පරිපාලක අනන්‍යතා සමාලෝචනය',
      );

  String get timelineAdminReviewSubtitle => _pick(
        'In review',
        'மதிப்பாய்வில் உள்ளது',
        'සමාලෝචනය කෙරෙමින් පවතී',
      );

  String get timelineDashboardTitle => _pick(
        'Volunteer dashboard',
        'தன்னார்வலர் டாஷ்போர்டு',
        'ස්වේච්ඡා උපකරණ පුවරුව',
      );

  String get timelineDashboardLockedSubtitle => _pick(
        'Unlocks after approval',
        'ஒப்புதலுக்குப் பிறகு திறக்கும்',
        'අනුමැතියෙන් පසු විවෘත වේ',
      );

  String get submittedDetailsCardTitle => _pick(
        'Submitted Details',
        'சமர்ப்பிக்கப்பட்ட விவரங்கள்',
        'ඉදිරිපත් කළ විස්තර',
      );

  String get summaryNameLabel => _pick('Name', 'பெயர்', 'නම');

  String get summaryPhoneLabel =>
      _pick('Phone', 'தொலைபேசி', 'දුරකථනය');

  String get summaryApplicantLabel => summaryNameLabel;

  String get summaryLocationLabel => _pick('Location', 'இடம்', 'ස්ථානය');

  String get summarySkillsLabel => _pick('Skills', 'திறன்கள்', 'කුසලතා');

  String get summaryAvailabilityLabel =>
      _pick('Availability', 'கிடைக்கும் நேரம்', 'ලබා ගත හැකි වේලාව');

  String get summaryIdLabel => _pick('ID', 'அடையாள எண்', 'හැඳුනුම්පත');

  String get summaryIdTypeLabel => summaryIdLabel;

  String idShortLabel(VolunteerIdType idType) {
    switch (idType) {
      case VolunteerIdType.nic:
        return 'NIC';
      case VolunteerIdType.passport:
        return _pick('Passport', 'கடவுச்சீட்டு', 'ගමන් බලපත්‍රය');
      case VolunteerIdType.drivingLicence:
        return _pick('Licence', 'உரிமம்', 'බලපත්‍රය');
    }
  }

  String formatSubmittedDateTime(DateTime dt) {
    final local = dt.toLocal();
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    if (isEnglish) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final monthName = months[local.month - 1];
      final period = local.hour >= 12 ? 'PM' : 'AM';
      return '${local.day} $monthName ${local.year} · $hour12:$minute $period';
    }
    final yyyy = local.year.toString().padLeft(4, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final period = isTamil
        ? (local.hour >= 12 ? 'பி.ப' : 'மு.ப')
        : (local.hour >= 12 ? 'ප.ව.' : 'පෙ.ව.');
    return '$yyyy-$mm-$dd · $hour12:$minute $period';
  }

  String get summaryStatusLabel => _pick('Status', 'நிலை', 'තත්ත්වය');

  String get statusPendingAdminReview => _pick(
        'Pending Admin Review',
        'நிர்வாக மதிப்பாய்வில்',
        'පරිපාලක සමාලෝචනය බලාපොරොත්තුවෙන්',
      );

  String get statusWithdrawn =>
      _pick('Withdrawn', 'திரும்பப் பெறப்பட்டது', 'ඉවත් කර ගන්නා ලදී');

  String get keepUsingRescueLinkMessage => _pick(
        'You can keep using RescueLink while you wait.',
        'நீங்கள் காத்திருக்கும்போது RescueLink ஐத் தொடர்ந்து பயன்படுத்தலாம்.',
        'ඔබ බලා සිටින අතරතුර RescueLink දිගටම භාවිත කළ හැකිය.',
      );

  String get goToHomeButton => _pick(
        'Go to Home',
        'முகப்புக்குச் செல்லவும்',
        'මුල් පිටුවට යන්න',
      );

  String get withdrawAndReportLink => _pick(
        'Not you? Withdraw & report',
        'நீங்கள் இல்லையா? திரும்பப் பெற்று புகாரளிக்கவும்',
        'ඔබ නොවේද? ඉවත් කර වාර්තා කරන්න',
      );

  String get withdrawConfirmTitle => _pick(
        'Withdraw & report application?',
        'விண்ணப்பத்தைத் திரும்பப் பெற்று புகாரளிக்கவா?',
        'අයදුම්පත ඉවත් කර වාර්තා කරන්නද?',
      );

  String get withdrawConfirmBody => _pick(
        'Withdraw this pending volunteer application if you did not submit it. Your regular RescueLink user account will remain active.',
        'நீங்கள் சமர்ப்பிக்காத பட்சத்தில் இந்த நிலுவையிலுள்ள தன்னார்வலர் விண்ணப்பத்தைத் திரும்பப் பெறவும். உங்கள் சாதாரண RescueLink கணக்கு தொடரும்.',
        'ඔබ මෙය ඉදිරිපත් නොකළේ නම් මෙම පොරොත්තු ස්වේච්ඡා අයදුම්පත ඉවත් කරන්න. ඔබේ සාමාන්‍ය RescueLink ගිණුම සක්‍රීයව පවතී.',
      );

  String get withdrawCancelButton =>
      _pick('Cancel', 'ரத்து செய்', 'අවලංගු කරන්න');

  String get withdrawConfirmButton => _pick(
        'Withdraw & report',
        'திரும்பப் பெற்று புகாரளிக்கவும்',
        'ඉවත් කර වාර්තා කරන්න',
      );

  String get withdrawBackendPendingMessage => _pick(
        'Withdraw & report requires backend integration before modifying server applications.',
        'விண்ணப்பத்தைத் திரும்பப் பெற சர்வர் API இணைப்பு தேவை.',
        'අයදුම්පත ඉවත් කිරීම සඳහා සේවාදායක API සම්බන්ධතාවය අවශ්‍ය වේ.',
      );

  String get withdrawSimulatedCompletedMessage => _pick(
        'Preview application withdrawn locally (no account deleted).',
        'முன்னோட்ட விண்ணப்பம் உள்ளூரில் திரும்பப் பெறப்பட்டது.',
        'පෙරදසුන් අයදුම්පත දේශීයව ඉවත් කර ගන්නා ලදී.',
      );

  // --- VOL-07 Application Approved ---

  String get applicationApprovedHeading => _pick(
        "You're a volunteer!",
        'நீங்கள் இப்போது தன்னார்வலர்!',
        'ඔබ දැන් ස්වේච්ඡා සේවකයෙකි!',
      );

  String applicationApprovedSubtitle(String name) => _pick(
        'Thank you, $name. Your identity is verified and you can receive eligible nearby assistance tasks when you are available.',
        'நன்றி, $name. உங்கள் அடையாளம் சரிபார்க்கப்பட்டது; நீங்கள் தயாராக இருக்கும்போது அருகிலுள்ள தகுதியான உதவிப் பணிகளைப் பெறலாம்.',
        'ස්තුතියි, $name. ඔබේ අනන්‍යතාව තහවුරු කර ඇති අතර ඔබ ලබා ගත හැකි විට අවට සුදුසු උපකාරක කාර්යයන් ලබා ගත හැකිය.',
      );

  String get yourVolunteerProfileHeading => _pick(
        'Your volunteer profile',
        'உங்கள் தன்னார்வலர் சுயவிவரம்',
        'ඔබේ ස්වේච්ඡා පැතිකඩ',
      );

  String approvedOnAndVolunteerId(String formattedDate, String volunteerId) =>
      _pick(
        'Approved on $formattedDate · Volunteer ID $volunteerId',
        '$formattedDate அன்று ஒப்புதல் · தன்னார்வலர் ID $volunteerId',
        '$formattedDate දින අනුමතයි · ස්වේච්ඡා හැඳුනුම්පත $volunteerId',
      );

  String get whatHappensNextHeading => _pick(
        'What happens next',
        'அடுத்து என்ன நடக்கும்',
        'ඊළඟට සිදුවන්නේ කුමක්ද',
      );

  String get whatHappensNextStep1 => _pick(
        'Eligible nearby assistance or donation tasks may be offered when you are available.',
        'நீங்கள் தயாராக இருக்கும்போது அருகிலுள்ள தகுதியான உதவி அல்லது நன்கொடைப் பணிகள் வழங்கப்படலாம்.',
        'ඔබ ලබා ගත හැකි විට අවට සුදුසු උපකාරක හෝ පරිත්‍යාග කාර්යයන් ලබා දිය හැකිය.',
      );

  String get whatHappensNextStep2 => _pick(
        'You can set your availability anytime from the dashboard.',
        'டாஷ்போர்டில் இருந்து எப்போது வேண்டுமானாலும் உங்கள் நேரத்தை அமைக்கலாம்.',
        'ඕනෑම වේලාවක උපකරණ පුවරුවෙන් ඔබේ ලබා ගත හැකි බව සැකසිය හැකිය.',
      );

  String get openVolunteerDashboardButton => _pick(
        'Open Volunteer Dashboard',
        'தன்னார்வலர் டாஷ்போர்டைத் திறக்கவும்',
        'ස්වේච්ඡා උපකරණ පුවරුව විවෘත කරන්න',
      );

  String get volunteerDashboardPendingIntegrationMessage => _pick(
        'Volunteer Dashboard screen is not integrated yet.',
        'தன்னார்வலர் டாஷ்போர்டு திரை இன்னும் இணைக்கப்படவில்லை.',
        'ස්වේච්ඡා උපකරණ පුවරුව තවමත් සම්බන්ධ කර නැත.',
      );

  String get volunteerApprovalRequiredError => _pick(
        'Approved Volunteer status and verified role are required to access the Volunteer Dashboard.',
        'தன்னார்வலர் டாஷ்போர்டை அணுக ஒப்புதல் பெற்ற தன்னார்வலர் நிலை தேவை.',
        'ස්වේච්ඡා උපකරණ පුවරුවට පිවිසීමට අනුමත ස්වේච්ඡා තත්ත්වය අවශ්‍ය වේ.',
      );

  String formatApprovedDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    if (language == VolunteerLanguage.en) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${local.day} ${months[local.month - 1]} ${local.year}';
    }
    final yyyy = local.year.toString().padLeft(4, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  // --- VOL-08 Application Correction Required ---

  String get applicationCorrectionHeading => _pick(
        'We need a little more',
        'மேலும் சிறிய தகவல் தேவை',
        'අපට තව ටිකක් අවශ්‍යයි',
      );

  String get applicationCorrectionSubtitle => _pick(
        "Your application isn't approved yet. Fix the item below and resubmit. The rest of your details are saved.",
        'உங்கள் விண்ணப்பம் இன்னும் ஒப்புதல் பெறவில்லை. கீழே உள்ளதை சரிசெய்து மீண்டும் சமர்ப்பிக்கவும். மற்ற விவரங்கள் சேமிக்கப்பட்டுள்ளன.',
        'ඔබේ අයදුම්පත තවම අනුමත වී නැත. පහත අයිතමය නිවැරදි කර නැවත ඉදිරිපත් කරන්න. අනෙක් විස්තර සුරකින ලදී.',
      );

  String get messageFromReviewTeamHeading => _pick(
        'Message from the review team',
        'மதிப்பாய்வுக் குழுவின் செய்தி',
        'සමාලෝචන කණ්ඩායමේ පණිවිඩය',
      );

  String reviewedOnDateText(DateTime reviewedAt) {
    final date = formatApprovedDate(reviewedAt);
    return _pick(
      'Reviewed on $date',
      'மதிப்பாய்வு செய்த தேதி: $date',
      'සමාලෝචනය කළ දිනය: $date',
    );
  }

  String get toFixHeading => _pick(
        'To fix',
        'சரிசெய்ய வேண்டியவை',
        'නිවැරදි කළ යුතු දෑ',
      );

  String get retakeButton => _pick(
        'Retake',
        'மீண்டும் எடு',
        'නැවත ගන්න',
      );

  String get retakenReadyStatus => _pick(
        'Retaken · Ready to submit',
        'மீண்டும் எடுக்கப்பட்டது · தயார்',
        'නැවත ගන්නා ලදී · සූදානම්',
      );

  String get alreadyAcceptedHeading => _pick(
        'Already accepted',
        'ஏற்கனவே ஏற்றுக்கொள்ளப்பட்டது',
        'දැනටමත් පිළිගෙන ඇත',
      );

  String get resubmitForReviewButton => _pick(
        'Resubmit for review',
        'மதிப்பாய்விற்கு மீண்டும் சமர்ப்பிக்கவும்',
        'සමාලෝචනය සඳහා නැවත ඉදිරිපත් කරන්න',
      );

  String correctionItemTitle(
    VolunteerCorrectionItemType itemType,
    VolunteerIdType idType,
  ) {
    switch (itemType) {
      case VolunteerCorrectionItemType.frontDocument:
        return frontDocumentTitle(idType);
      case VolunteerCorrectionItemType.backDocument:
        return backDocumentTitle(idType);
      case VolunteerCorrectionItemType.facePhoto:
        return liveFacePhotoTitle;
    }
  }

  String acceptedItemLabel(
    VolunteerAcceptedItemType itemType,
    VolunteerIdType idType,
  ) {
    switch (itemType) {
      case VolunteerAcceptedItemType.personalDetails:
        return _pick('Personal details', 'தனிப்பட்ட விவரங்கள்', 'පුද්ගலික විස්තර');
      case VolunteerAcceptedItemType.skillsAndAvailability:
        return skillsAvailabilityTitle;
      case VolunteerAcceptedItemType.frontDocument:
        return frontDocumentTitle(idType);
      case VolunteerAcceptedItemType.backDocument:
        return backDocumentTitle(idType);
      case VolunteerAcceptedItemType.facePhoto:
        return liveFacePhotoTitle;
    }
  }

  String get correctionResubmitSuccessMessage => _pick(
        'Updated details submitted for admin review.',
        'புதுப்பிக்கப்பட்ட விவரங்கள் மதிப்பாய்விற்காக சமர்ப்பிக்கப்பட்டன.',
        'යාවත්කාලීන කළ විස්තර සමාලෝචනය සඳහා ඉදිරිපත් කරන ලදී.',
      );

  String get correctionResubmitErrorMessage => _pick(
        'Could not resubmit right now. Your captured updates are saved.',
        'இப்போது சமர்ப்பிக்க முடியவில்லை. உங்கள் புதுப்பிப்புகள் சேமிக்கப்பட்டுள்ளன.',
        'දැන් නැවත ඉදිරිපත් කළ නොහැක. ඔබේ යාවත්කාලීන සුරැකී ඇත.',
      );

  String get correctionNoFeedbackFallback => _pick(
        'No correction instructions are currently active for this application.',
        'இந்த விண்ணப்பத்திற்கு திருத்த வழிமுறைகள் எதுவும் இல்லை.',
        'මෙම අයදුම්පත සඳහා නිවැරදි කිරීමේ උපදෙස් කිසිවක් නොමැත.',
      );

  // --- VOL-09 Volunteer Home Dashboard ---

  String helloVolunteerGreeting(String firstName) => _pick(
        'Hello, $firstName',
        'வணக்கம், $firstName',
        'ආයුබෝවන්, $firstName',
      );

  String get youreOfflineLabel => _pick(
        "You're offline",
        'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள்',
        'ඔබ නොබැඳිව ඇත',
      );

  String get goOnlineLabel => _pick(
        'Go Online',
        'ஆன்லைன் செல்க',
        'සබැඳි වන්න',
      );

  String get goOnlineToReceiveHelper => _pick(
        'Go online to receive nearby requests',
        'அருகிலுள்ள கோரிக்கைகளைப் பெற ஆன்லைன் செல்லவும்',
        'අවට ඉල්ලීම් ලබා ගැනීමට සබැඳි වන්න',
      );

  String get swipeToGoOnlinePrompt => _pick(
        'Swipe to go online',
        'ஆன்லைன் செல்ல ஸ்வைப் செய்யவும்',
        'සබැඳි වීමට ස්වයිප් කරන්න',
      );

  String get visibleToCoordinatorsSuffix => _pick(
        'Visible to coordinators',
        'ஒருங்கிணைப்பாளர்களுக்குத் தெரியும்',
        'සම්බන්ධීකාරකයින්ට දෘශ්‍යමානයි',
      );

  String get onlineStatusLabel => _pick(
        'Online',
        'ஆன்லைன்',
        'සබැඳි',
      );

  String get offlineStatusLabel => _pick(
        'Offline',
        'ஆஃப்லைன்',
        'නොබැඳි',
      );

  String get onlineAvailabilityBanner => _pick(
        "You're online",
        'நீங்கள் ஆன்லைனில் உள்ளீர்கள்',
        'ඔබ සබැඳිව ඇත',
      );

  String onlineForDurationText(Duration duration) {
    final totalMinutes = duration.inMinutes.clamp(0, 100000);
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (isEnglish) {
      final formatted = hours > 0 ? '${hours}h ${mins}m' : '${mins}m';
      return 'Online for $formatted';
    }
    if (isTamil) {
      final formatted = hours > 0 ? '$hoursம $minsநி' : '$minsநி';
      return '$formatted ஆன்லைனில்';
    }
    final formatted = hours > 0 ? 'පැය $hours මි. $mins' : 'මි. $mins';
    return '$formatted සබැඳිව';
  }

  String get sharingLiveLocationText => _pick(
        'Sharing live location',
        'நேரடி இருப்பிடம் பகிரப்படுகிறது',
        'සජීවී ස්ථානය බෙදාගනී',
      );

  String get locationSharingOffText => _pick(
        'Live location off',
        'நேரடி இருப்பிடம் நிறுத்தப்பட்டது',
        'සජීවී ස්ථානය අක්‍රියයි',
      );

  String get swipeToGoOfflinePrompt => _pick(
        'Swipe to go offline',
        'ஆஃப்லைன் செல்ல ஸ்வைப் செய்யவும்',
        'නොබැඳි වීමට ස්වයිප් කරන්න',
      );

  String get swipeToGoOfflineHelper => _pick(
        'Assigned active tasks stay safe',
        'ஒதுக்கப்பட்ட பணிகள் பாதுகாப்பாக இருக்கும்',
        'පැවරුණු සක්‍රීය කාර්යයන් ආරක්ෂිතව පවතී',
      );

  String get viewTaskButton => _pick(
        'View',
        'பார்க்கவும்',
        'බලන්න',
      );

  String taskCategoryLabel(VolunteerTaskCategory category) {
    switch (category) {
      case VolunteerTaskCategory.donationPickup:
        return _pick(
          'Donation pickup',
          'நன்கொடை சேகரிப்பு',
          'පරිත්‍යාග එකතු කිරීම',
        );
      case VolunteerTaskCategory.reliefDelivery:
        return _pick(
          'Relief delivery',
          'நிவாரண விநியோகம்',
          'සහන බෙදාහැරීම',
        );
      case VolunteerTaskCategory.shelterSupport:
        return _pick(
          'Shelter support',
          'முகாம் உதவி',
          'නිවාස සහාය',
        );
      case VolunteerTaskCategory.fieldAssistance:
        return _pick(
          'Community support',
          'சமூக உதவி',
          'ප්‍රජා සහාය',
        );
    }
  }

  String formatRelativeTimeAgo(DateTime createdAt, DateTime now) {
    final diff = now.difference(createdAt);
    final mins = diff.inMinutes.clamp(0, 100000);
    if (mins < 1) {
      return _pick('Just now', 'இப்போது', 'දැන්');
    }
    if (mins < 60) {
      return _pick('$mins min ago', '$mins நிமிடம் முன்', 'මිනි. $mins කට පෙර');
    }
    final hours = diff.inHours;
    if (hours < 24) {
      return _pick('$hours hr ago', '$hours மணி முன்', 'පැය $hours කට පෙර');
    }
    final days = diff.inDays;
    return _pick('$days d ago', '$days நாள் முன்', 'දින $days කට පෙර');
  }

  String nearbyTasksOfflineWaitingPreview(int count, String area) => _pick(
        '$count nearby task(s) in $area · Go online to view and accept',
        '$area பகுதியில் $count பணி(கள்) · பார்க்க ஆன்லைன் செல்லவும்',
        '$area ප්‍රදේශයේ කාර්යයන් $count ක් · බැලීමට සබැඳි වන්න',
      );

  String get availabilityCancelAction => _pick(
        'Cancel',
        'ரத்து செய்',
        'අවලංගු කරන්න',
      );

  String get availabilityUpdateFailedError => _pick(
        'Could not update availability right now. Please check connection and retry.',
        'இப்போது நிலையை மாற்ற முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
        'දැන් ලබා ගත හැකි තත්ත්වය යාවත්කාලීන කළ නොහැක.',
      );

  String get internetDisconnectedNotice => _pick(
        'No internet connection · Availability updates require network',
        'இணைய இணைப்பு இல்லை · நிலையை மாற்ற இணையம் தேவை',
        'අන්තර්ජාල සම්බන්ධතාව නොමැත · යාවත්කාලීන කිරීමට ජාලය අවශ්‍යයි',
      );

  String get completedTodayLabel => _pick(
        'Completed today',
        'இன்று முடித்தவை',
        'අද සම්පූර්ණ කළ',
      );

  String get activeTaskLabel => _pick(
        'Active task',
        'தற்போதைய பணி',
        'සක්‍රීය කාර්යය',
      );

  String get noneRightNowLabel => _pick(
        'None right now',
        'தற்போது எதுவுமில்லை',
        'දැනට කිසිවක් නැත',
      );

  String get reportGroundIncidentLabel => _pick(
        'Report Ground Incident',
        'தள சம்பவத்தைப் புகாரளி',
        'භූමි සිදුවීමක් වාර්තා කරන්න',
      );

  String get nearbyTasksHeading => _pick(
        'Nearby Tasks',
        'அருகிலுள்ள பணிகள்',
        'අවට කාර්යයන්',
      );

  String get goOnlineToReceiveNearbyTasksTitle => _pick(
        "You're offline",
        'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள்',
        'ඔබ නොබැඳිව ඇත',
      );

  String get goOnlineToReceiveNearbyTasksSubtitle => _pick(
        'Go online to receive nearby relief delivery and donation pickup tasks.',
        'அருகிலுள்ள நிவாரணப் பணிகளைப் பெற ஆன்லைன் செல்லவும்.',
        'අවට සහන සහ පරිත්‍යාග කාර්යයන් ලබා ගැනීමට සබැඳි වන්න.',
      );

  String get noNearbyTasksTitle => _pick(
        'No nearby tasks right now',
        'தற்போது அருகிலுள்ள பணிகள் இல்லை',
        'දැනට අවට කාර්යයන් නොමැත',
      );

  String get noNearbyTasksSubtitle => _pick(
        'Check back soon. Verified assistance tasks in your area will appear here.',
        'விரைவில் மீண்டும் பார்க்கவும். உங்கள் பகுதிக்கான பணிகள் இங்கே தோன்றும்.',
        'මඳ වේලාවකින් නැවත පරීක්ෂා කරන්න. ඔබේ ප්‍රදේශයේ සත්‍යාපිත කාර්යයන් මෙහි පෙන්වනු ඇත.',
      );

  String get acceptTaskButton => _pick(
        'Accept',
        'ஏற்கவும்',
        'පිළිගන්න',
      );

  String get acceptedStatusLabel => _pick(
        'Assigned',
        'ஒதுக்கப்பட்டது',
        'පවරා ඇත',
      );

  String get freeVolunteerServiceLabel => _pick(
        'Free humanitarian assistance',
        'இலவச மனிதநேய உதவி',
        'නොමිලේ මානුෂීය උපකාරය',
      );

  String get notificationsHeading => _pick(
        'Notifications',
        'அறிவிப்புகள்',
        'දැනුම්දීම්',
      );

  String get noNotificationsMessage => _pick(
        'No notifications right now.',
        'தற்போது அறிவிப்புகள் எதுவும் இல்லை.',
        'දැනට දැනුම්දීම් කිසිවක් නැත.',
      );

  String get volunteerNavHome => _pick('Home', 'முகப்பு', 'මුල් පිටුව');
  String get volunteerNavMyTasks =>
      _pick('My Tasks', 'என் பணிகள்', 'මගේ කාර්යයන්');
  String get volunteerNavSos => 'SOS';
  String get volunteerNavHold3s =>
      _pick('Hold 3s', '3 வி. அழுத்துக', 'තත්. 3 ඔබන්න');
  String get volunteerNavMap => _pick('Map', 'வரைபடம்', 'සිතියම');
  String get volunteerNavProfile =>
      _pick('Profile', 'சுயவிவரம்', 'පැතිකඩ');

  String get sosHoldHintMessage => _pick(
        'Hold the red SOS button for 3 seconds to trigger emergency assistance.',
        'அவசர உதவிக்கு சிவப்பு SOS பொத்தானை 3 விநாடிகள் அழுத்திப் பிடிக்கவும்.',
        'හදිසි උපකාර සඳහා රතු SOS බොත්තම තත්පර 3ක් ඔබාගෙන සිටින්න.',
      );

  // --- VOL-13 & VOL-14 Emergency SOS & Countdown ---

  String get volunteerNavActive => _pick(
        'Active',
        'செயலில்',
        'සක්‍රීයයි',
      );

  String get emergencySosTitle => _pick(
        'Emergency SOS',
        'அவசர SOS',
        'හදිසි SOS',
      );

  String get emergencySosSubtitle => _pick(
        "Tell us what's happening. Share your location with your emergency request.",
        'என்ன நடக்கிறது என்று சொல்லுங்கள். அவசர கோரிக்கையுடன் உங்கள் இடத்தைப் பகிரவும்.',
        'සිදුවන්නේ කුමක්දැයි අපට කියන්න. ඔබේ හදිසි ඉල්ලීම සමඟ ඔබේ ස්ථානය බෙදාගන්න.',
      );

  String get selectEmergencyTypeSubtitle => _pick(
        'Select emergency type',
        'அவசர வகையைத் தேர்ந்தெடுக்கவும்',
        'හදිසි වර්ගය තෝරන්න',
      );

  String get specifyEmergencyOptionalLabel => _pick(
        'Specify emergency (optional)',
        'அவசர நிலையைக் குறிப்பிடவும் (விருப்பத்தேர்வு)',
        'හදිසි තත්ත්වය සඳහන් කරන්න (විකල්ප)',
      );

  String get specifyEmergencyPlaceholder => _pick(
        'Briefly describe your emergency...',
        'உங்கள் அவசர நிலையைச் சுருக்கமாக விவரிக்கவும்...',
        'ඔබේ හදිසි තත්ත්වය කෙටියෙන් විස්තර කරන්න...',
      );

  String get simulatedPreviewSosLabel => _pick(
        'Preview Simulation · Simulated SOS request (no live dispatch)',
        'முன்னோட்ட உருவகப்படுத்துதல் · மாதிரி SOS கோரிக்கை (நேரடி அனுப்புதல் இல்லை)',
        'පෙරදසුන් අනුකරණය · ආදර්ශ SOS ඉල්ලීම (සජීවී යැවීමක් නැත)',
      );

  String get emergencyTypeEyebrow => _pick(
        'EMERGENCY TYPE',
        'அவசர வகை',
        'හදිසි වර්ගය',
      );

  String sosTypeLabel(VolunteerSosType type) {
    switch (type) {
      case VolunteerSosType.medical:
        return _pick('Medical', 'மருத்துவம்', 'වෛද්‍ය');
      case VolunteerSosType.accident:
        return _pick('Accident', 'விபத்து', 'අනතුරු');
      case VolunteerSosType.trapped:
        return _pick('Trapped', 'சிக்கியுள்ளார்', 'සිරවී ඇත');
      case VolunteerSosType.other:
        return _pick('Other', 'மற்றவை', 'වෙනත්');
    }
  }

  String get emergencyTypeRequiredError => _pick(
        'Please select an emergency type first.',
        'முதலில் அவசர வகையைத் தேர்ந்தெடுக்கவும்.',
        'පළමුව හදිසි වර්ගය තෝරන්න.',
      );

  String get yourLocationEyebrow => _pick(
        'YOUR LOCATION',
        'உங்கள் இடம்',
        'ඔබේ ස්ථානය',
      );

  String get locationNotSetLabel => _pick(
        'Location not set',
        'இடம் அமைக்கப்படவில்லை',
        'ස්ථානය සකසා නැත',
      );

  String get detectingLocationLabel => _pick(
        'Detecting location...',
        'இடம் கண்டறியப்படுகிறது...',
        'ස්ථානය හඳුනාගනිමින්...',
      );

  String get locationPermissionDeniedSubtitle => _pick(
        'Location permission denied · Tap Change to select manually',
        'இட அனுமதி மறுக்கப்பட்டது · கையால் தேர்ந்தெடுக்க Change ஐத் தட்டவும்',
        'ස්ථාන අවසරය ප්‍රතික්ෂේප විය · අතින් තේරීමට Change තට්ටු කරන්න',
      );

  String get locationUnavailableSubtitle => _pick(
        'GPS unavailable · Tap Change to select location',
        'GPS கிடைக்கவில்லை · இடத்தைத் தேர்ந்தெடுக்க Change ஐத் தட்டவும்',
        'GPS නොමැත · ස්ථානය තේරීමට Change තට්ටු කරන්න',
      );

  String gpsAccuracyMetersText(double meters) => _pick(
        'GPS accuracy ±${meters.round()} m',
        'GPS துல்லியம் ±${meters.round()} m',
        'GPS නිරවද්‍යතාව ±${meters.round()} m',
      );

  String get manualLocationTag => _pick(
        'Selected manually',
        'கையால் தேர்ந்தெடுக்கப்பட்டது',
        'අතින් තෝරන ලදී',
      );

  String updatedTimeLabel(DateTime updatedAt, DateTime now) {
    final diff = now.difference(updatedAt);
    final mins = diff.inMinutes;
    if (mins <= 0) {
      return _pick('Updated just now', 'இப்போது புதுப்பிக்கப்பட்டது', 'දැන් යාවත්කාලීන විය');
    }
    if (mins < 60) {
      return _pick(
        'Updated $mins min ago',
        '$mins நிமிடம் முன் புதுப்பிக்கப்பட்டது',
        'මිනි. $mins කට පෙර යාවත්කාලීන විය',
      );
    }
    return _pick(
      'Updated ${diff.inHours} hr ago',
      '${diff.inHours} மணி முன் புதுப்பிக்கப்பட்டது',
      'පැය ${diff.inHours} කට පෙර යාවත්කාලීන විය',
    );
  }

  String get changeLocationButton => _pick(
        'Change',
        'மாற்று',
        'වෙනස් කරන්න',
      );

  String get selectEmergencyLocationTitle => _pick(
        'Select Emergency Location',
        'அவசர இடத்தைத் தேர்ந்தெடுக்கவும்',
        'හදිසි ස්ථානය තෝරන්න',
      );

  String get useCurrentGpsButton => _pick(
        'Use current GPS',
        'தற்போதைய GPS ஐப் பயன்படுத்து',
        'වත්මන් GPS භාවිත කරන්න',
      );

  String get confirmLocationButton => _pick(
        'Confirm location',
        'இடத்தை உறுதிப்படுத்து',
        'ස්ථානය තහවුරු කරන්න',
      );

  String get areaOrLandmarkLabel => _pick(
        'Area / Landmark',
        'பகுதி / அடையாளம்',
        'ප්‍රදේශය / සලකුණ',
      );

  String get areaOrLandmarkPlaceholder => _pick(
        'Enter village, street or landmark',
        'கிராமம், தெரு அல்லது அடையாளத்தை உள்ளிடவும்',
        'ගම, වීදිය හෝ සලකුණ ඇතුළත් කරන්න',
      );

  String get locationRequiredError => _pick(
        'Please set your emergency location before sending SOS.',
        'SOS அனுப்பும் முன் உங்கள் இடத்தை அமைக்கவும்.',
        'SOS යැවීමට පෙර ඔබේ ස්ථානය සකසන්න.',
      );

  String get moreDetailsEyebrow => _pick(
        'MORE DETAILS',
        'மேலும் விவரங்கள்',
        'වැඩි විස්තර',
      );

  String get optionalParenthetical => _pick(
        '(optional)',
        '(விருப்பத்தேர்வு)',
        '(විකල්ප)',
      );

  String sosDetailLabel(VolunteerSosDetailFlag flag) {
    switch (flag) {
      case VolunteerSosDetailFlag.twoOrMorePeople:
        return _pick(
          '2 or more people',
          '2 அல்லது அதற்கு மேற்பட்டோர்',
          'පුද්ගලයින් 2 හෝ ඊට වැඩි',
        );
      case VolunteerSosDetailFlag.someoneInjured:
        return _pick(
          'Someone injured',
          'ஒருவருக்கு காயம்',
          'කෙනෙකුට තුවාල සිදුව ඇත',
        );
    }
  }

  String get sendSosButton => _pick(
        'Send SOS',
        'SOS அனுப்பு',
        'SOS යවන්න',
      );

  String get sendingSosInTitle => _pick(
        'Sending SOS in...',
        'SOS அனுப்பப்படுகிறது...',
        'SOS යැවෙමින් පවතී...',
      );

  String get sendingSosNowTitle => _pick(
        'Sending SOS...',
        'SOS அனுப்பப்படுகிறது...',
        'SOS යවමින් පවතී...',
      );

  String get tapUndoIfMistakeHint => _pick(
        'Tap undo if this was a mistake.',
        'தவறுதலாக அழுத்தினால் Undo ஐத் தட்டவும்.',
        'වැරදීමකින් නම් Undo තට්ටු කරන්න.',
      );

  String get undoButton => _pick(
        'Undo',
        'செயல்தவிர்',
        'අවලංගු කරන්න',
      );

  String get sendNowButton => _pick(
        'Send now',
        'இப்போதே அனுப்பு',
        'දැන් යවන්න',
      );

  String get sosNotSentLabel => _pick(
        'Not sent',
        'அனுப்பப்படவில்லை',
        'නොයවන ලදී',
      );

  String get sosOfflineQueuedMessage => _pick(
        'Not sent · Offline connection. Saved locally for retry when internet returns.',
        'அனுப்பப்படவில்லை · இணைய இணைப்பு இல்லை. இணைப்பு வந்ததும் மீண்டும் முயற்சிக்க சேமிக்கப்பட்டது.',
        'නොයවන ලදී · අන්තර්ජාලය නොමැත. සම්බන්ධතාව ලැබුණු විට නැවත උත්සාහ කිරීමට සුරකින ලදී.',
      );

  String get sosNoBackendConfiguredMessage => _pick(
        'Not sent · Saved locally in offline queue. Live server acknowledgement unavailable in this mode.',
        'அனுப்பப்படவில்லை · உள்ளூர் வரிசையில் சேமிக்கப்பட்டது.',
        'නොයවන ලදී · දේශීයව සුරකින ලදී.',
      );

  String sosReceivedByServerMessage(String requestId) => _pick(
        'SOS received ($requestId). Coordinators can review your emergency request.',
        'SOS பெறப்பட்டது ($requestId). ஒருங்கிணைப்பாளர்கள் உங்கள் கோரிக்கையைப் பார்ப்பார்கள்.',
        'SOS ලැබුණි ($requestId). සම්බන්ධීකාරකයින් ඔබේ ඉල්ලීම සමාලෝචනය කරනු ඇත.',
      );

  // --- VOL-15 SOS Sent ---

  String get sosSentHeading => _pick(
        'SOS sent',
        'SOS அனுப்பப்பட்டது',
        'SOS යවන ලදී',
      );

  String get sosWithCoordinatorsSubtitle => _pick(
        'Your request is with the coordinators.',
        'உங்கள் கோரிக்கை ஒருங்கிணைப்பாளர்களிடம் உள்ளது.',
        'ඔබේ ඉල්ලීම සම්බන්ධීකාරකයින් වෙත යොමු කර ඇත.',
      );

  String get sosReceivedSubtitleFallback => _pick(
        'Your SOS has been received. Please wait for further updates.',
        'உங்கள் SOS பெறப்பட்டது. மேலும் தகவல்களுக்கு காத்திருக்கவும்.',
        'ඔබේ SOS ලැබී ඇත. වැඩිදුර යාවත්කාලීන සඳහා රැඳී සිටින්න.',
      );

  String sosCoordinatorsNotifiedBody(String areaOrDistrict) => _pick(
        'Coordinators in $areaOrDistrict have been notified and can see your location.',
        '$areaOrDistrict பகுதி ஒருங்கிணைப்பாளர்களுக்கு அறிவிக்கப்பட்டது; உங்கள் இடத்தைப் பார்க்க முடியும்.',
        '$areaOrDistrict හි සම්බන්ධීකාරකයින්ට දැනුම් දී ඇති අතර ඔබේ ස්ථානය දැකිය හැක.',
      );

  String sosRefPillText(String referenceNumber) => _pick(
        'Ref · $referenceNumber',
        'குறிப்பு · $referenceNumber',
        'යොමුව · $referenceNumber',
      );

  String get sosReceivedStageLabel => _pick(
        'SOS received',
        'SOS பெறப்பட்டது',
        'SOS ලැබුණි',
      );

  String get sosMatchingActiveLabel => _pick(
        'Finding the nearest volunteer',
        'அருகிலுள்ள தன்னார்வலரைத் தேடுகிறது',
        'ආසන්නතම ස්වේච්ඡා සේවකයා සොයමින්',
      );

  String get sosAwaitingCoordinatorLabel => _pick(
        'Awaiting coordinator review',
        'ஒருங்கிணைப்பாளர் மதிப்பாய்விற்காக காத்திருக்கிறது',
        'සම්බන්ධීකාරක සමාලෝචනය සඳහා රැඳී සිටී',
      );

  String get emergencyFieldLabel => _pick(
        'Emergency',
        'அவசரம்',
        'හදිසි තත්ත්වය',
      );

  String callHotlineLabel(String number) => _pick(
        'Call hotline · $number',
        'அவசர எண்ணை அழைக்கவும் · $number',
        'හදිසි අංකය අමතන්න · $number',
      );

  String get falseAlarmCancelSosButton => _pick(
        'False alarm? Cancel SOS',
        'தவறான எச்சரிக்கையா? SOS ஐ ரத்து செய்',
        'වැරදි සංඥාවක්ද? SOS අවලංගු කරන්න',
      );

  String get cancelSosDialogTitle => _pick(
        'Cancel SOS request?',
        'SOS கோரிக்கையை ரத்து செய்யவா?',
        'SOS ඉල්ලීම අවලංගු කරන්නද?',
      );

  String get cancelSosDialogBody => _pick(
        'Only cancel if you are safe or sent this by mistake. The original record remains logged.',
        'நீங்கள் பாதுகாப்பாக இருந்தால் மட்டும் ரத்து செய்யவும். அசல் பதிவு பாதுகாக்கப்படும்.',
        'ඔබ ආරක්ෂිත නම් පමණක් අවලංගු කරන්න. මුල් වාර්තාව සුරැකී පවතී.',
      );

  String get confirmCancelSosAction => _pick(
        'Confirm cancel',
        'ரத்தை உறுதிப்படுத்து',
        'අවලංගු කිරීම තහවුරු කරන්න',
      );

  String get keepSosAction => _pick(
        'Keep SOS',
        'SOS ஐ வைத்திரு',
        'SOS තබාගන්න',
      );

  String get sosCancelledSuccessMessage => _pick(
        'SOS request cancelled by coordinator service.',
        'SOS கோரிக்கை ரத்து செய்யப்பட்டது.',
        'SOS ඉල්ලීම අවලංගු කරන ලදී.',
      );

  String get sosCancelFailedError => _pick(
        'Could not cancel SOS right now. Please call the hotline if urgent.',
        'இப்போது SOS ஐ ரத்து செய்ய முடியவில்லை.',
        'දැන් SOS අවලංගු කළ නොහැක.',
      );

  String get sosCancelledStageBadge => _pick(
        'Cancelled',
        'ரத்து செய்யப்பட்டது',
        'අවලංගු කරන ලදී',
      );

  // --- VOL-16 Offline SOS ---

  String get offlineSosSubtitle => _pick(
        'You can still reach help without internet.',
        'இணையம் இல்லாமலும் உதவி பெறலாம்.',
        'අන්තර්ජාලය නොමැතිවත් උපකාර ලබා ගත හැක.',
      );

  String get notSentYetHeading => _pick(
        'Not sent yet',
        'இன்னும் அனுப்பப்படவில்லை',
        'තවම යවා නැත',
      );

  String get offlineSosSavedBody => _pick(
        "No internet. Your SOS is saved on this phone and will retry when you're back online.",
        'இணையம் இல்லை. உங்கள் SOS இந்தத் தொலைபேசியில் சேமிக்கப்பட்டது; இணையம் வந்ததும் மீண்டும் முயற்சிக்கப்படும்.',
        'අන්තර්ජාලය නොමැත. ඔබේ SOS මෙම දුරකථනයේ සුරකින ලද අතර සබැඳි වූ විට නැවත උත්සාහ කරනු ඇත.',
      );

  String get offlineSosSaveFailedBody => _pick(
        'Could not save SOS locally on this device. Please call hotline 117 or try SMS.',
        'இந்தச் சாதனத்தில் SOS ஐச் சேமிக்க முடியவில்லை. 117 ஐ அழைக்கவும்.',
        'මෙම උපාංගයේ SOS සුරැකීමට නොහැකි විය. 117 අමතන්න.',
      );

  String waitingSosCountPill(int count) => _pick(
        '$count SOS waiting',
        '$count SOS காத்திருக்கிறது',
        'SOS $count ක් රැඳී ඇත',
      );

  String get locationFieldLabel => _pick(
        'Location',
        'இடம்',
        'ස්ථානය',
      );

  String lastGpsFixTimeText(String formattedTime) => _pick(
        'Last GPS fix · $formattedTime',
        'கடைசி GPS பதிவு · $formattedTime',
        'අවසන් GPS වාර්තාව · $formattedTime',
      );

  String lastManualLocationTimeText(String formattedTime) => _pick(
        'Last known manual location · $formattedTime',
        'கடைசி கையால் இட்ட இடம் · $formattedTime',
        'අවසන් අතින් දැක්වූ ස්ථානය · $formattedTime',
      );

  String get noGpsFixAvailableText => _pick(
        'No current GPS fix available',
        'தற்போதைய GPS நிலை இல்லை',
        'වත්මන් GPS ස්ථානයක් නොමැත',
      );

  String get smsDisclaimerText => _pick(
        'SMS works without internet when mobile network is available. Standard carrier SMS rates may apply; RescueLink never charges for SOS.',
        'மொபைல் நெட்வொர்க் இருந்தால் இணையம் இன்றி SMS அனுப்பலாம். வழக்கமான SMS கட்டணம் பொருந்தலாம்; RescueLink கட்டணம் வசூலிக்காது.',
        'ජංගම ජාලය තිබේ නම් අන්තර්ජාලය නොමැතිව SMS යැවිය හැක. සාමාන්‍ය ගාස්තු අදාළ විය හැක; RescueLink ගාස්තු අය නොකරයි.',
      );

  String get sendBySmsInsteadButton => _pick(
        'Send by SMS instead',
        'SMS மூலம் அனுப்பு',
        'SMS මගින් යවන්න',
      );

  String get retryNowButton => _pick(
        'Retry now',
        'இப்போது முயற்சி செய்',
        'දැන් නැවත උත්සාහ කරන්න',
      );

  String callShortButtonLabel(String number) => _pick(
        'Call · $number',
        'அழை · $number',
        'අමතන්න · $number',
      );

  String get smsUnavailableNotice => _pick(
        'Verified SMS gateway unavailable on this device/channel. Use Call 117 or Retry now.',
        'சரிபார்க்கப்பட்ட SMS எண் இல்லை. 117 ஐ அழைக்கவும்.',
        'සත්‍යාපිත SMS අංකයක් නොමැත. 117 අමතන්න.',
      );

  String dialerUnsupportedNotice(String number) => _pick(
        'Phone dialer unavailable here. Dial $number directly.',
        'தொலைபேசி டயலர் கிடைக்கவில்லை. $number ஐ நேரடியாக டயல் செய்யவும்.',
        'දුරකථන ඇමතුම් පහසුකම නොමැත. $number අමතන්න.',
      );

  String get retryStillOfflineError => _pick(
        'Not sent · Still offline or waiting for server acknowledgement.',
        'அனுப்பப்படவில்லை · இன்னும் இணைப்பு இல்லை.',
        'නොයවන ලදී · තවම සම්බන්ධතාව නොමැත.',
      );

  // --- VOL-17 Task Details ---

  String get taskDetailsTitle => _pick(
        'Task details',
        'பணி விவரங்கள்',
        'කාර්ය විස්තර',
      );

  String taskStatusLabel(VolunteerTaskStatus status) {
    switch (status) {
      case VolunteerTaskStatus.open:
        return _pick('Open', 'திறந்த', 'විවෘතයි');
      case VolunteerTaskStatus.assigned:
        return _pick('Assigned', 'ஒதுக்கப்பட்டது', 'පවරා ඇත');
      case VolunteerTaskStatus.cancelled:
        return _pick('Cancelled', 'ரத்து செய்யப்பட்டது', 'අවලංගුයි');
      case VolunteerTaskStatus.completed:
        return _pick('Completed', 'முடிந்தது', 'සම්පූර්ණයි');
    }
  }

  String get urgentPriorityLabel => _pick(
        'Urgent',
        'அவசரம்',
        'හදිසි',
      );

  String deliveryMethodLabel(VolunteerDeliveryMethod method) {
    switch (method) {
      case VolunteerDeliveryMethod.localDelivery:
        return _pick(
          'Local delivery',
          'உள்ளூர் விநியோகம்',
          'දේශීය බෙදාහැරීම',
        );
      case VolunteerDeliveryMethod.hubTransfer:
        return _pick(
          'Hub transfer',
          'மையப் பரிமாற்றம்',
          'මධ්‍යස්ථාන හුවමාරුව',
        );
    }
  }

  String deliveryMethodDescription(VolunteerDeliveryMethod method) {
    switch (method) {
      case VolunteerDeliveryMethod.localDelivery:
        return _pick(
          'Local delivery means you collect it from pickup and take it straight to drop-off, with no hub stop.',
          'உள்ளூர் விநியோகம் என்றால் மைய நிறுத்தம் இன்றி நேரடியாக எடுத்துச் சென்று வழங்குவதாகும்.',
          'දේශීය බෙදාහැරීම යනු මධ්‍යස්ථාන නැවතුමකින් තොරව කෙලින්ම ගෙන ගොස් භාර දීමයි.',
        );
      case VolunteerDeliveryMethod.hubTransfer:
        return _pick(
          'Hub transfer means you transport donated supplies through the assigned relief collection or distribution hub route.',
          'மையப் பரிமாற்றம் என்றால் ஒதுக்கப்பட்ட நிவாரண சேகரிப்பு அல்லது விநியோக மைய வழியாக கொண்டு செல்வதாகும்.',
          'මධ්‍යස්ථාන හුවමාරුව යනු පැවරුණු සහන එකතු කිරීමේ හෝ බෙදාහැරීමේ මධ්‍යස්ථානය හරහා ප්‍රවාහනය කිරීමයි.',
        );
    }
  }

  String postedTimeLabel(String relativeTime) => _pick(
        'Posted $relativeTime',
        '$relativeTime முன் பதிவிடப்பட்டது',
        '$relativeTime පළ කළේය',
      );

  String matchesYourSkillsText(String skills) => _pick(
        'Matches your skills: $skills',
        'உங்கள் திறன்களுடன் பொருந்துகிறது: $skills',
        'ඔබේ කුසලතා සමඟ ගැලපේ: $skills',
      );

  String missingRequiredSkillsText(String skills) => _pick(
        'Requires skills not in your profile: $skills',
        'உங்கள் சுயவிவரத்தில் இல்லாத திறன் தேவை: $skills',
        'ඔබේ පැතිකඩේ නොමැති කුසලතා අවශ්‍යයි: $skills',
      );

  String vehicleNeededText(String vehicle) => _pick(
        'Vehicle needed: $vehicle',
        'தேவைப்படும் வாகனம்: $vehicle',
        'අවශ්‍ය වාහනය: $vehicle',
      );

  String get exactAddressLockedMessage => _pick(
        'Exact address and contact number unlock after you accept.',
        'நீங்கள் ஏற்றுக்கொண்ட பிறகு சரியான முகவரி மற்றும் தொடர்பு எண் திறக்கப்படும்.',
        'ඔබ පිළිගත් පසු නිවැරදි ලිපිනය සහ දුරකථන අංකය විවෘත වේ.',
      );

  String get reportProblemWithTaskLink => _pick(
        'Report a problem with this task',
        'இந்தப் பணியில் சிக்கலைப் புகாரளி',
        'මෙම කාර්යයේ ගැටලුවක් වාර්තා කරන්න',
      );

  String get reportProblemDialogTitle => _pick(
        'Report a task problem',
        'பணி சிக்கலைப் புகாரளி',
        'කාර්ය ගැටලුවක් වාර්තා කරන්න',
      );

  String get reportProblemHint => _pick(
        'Describe what needs coordinator attention...',
        'ஒருங்கிணைப்பாளரின் கவனத்திற்குத் தேவையானதை விவரிக்கவும்...',
        'සම්බන්ධීකාරකගේ අවධානයට අවශ්‍ය දේ විස්තර කරන්න...',
      );

  String get submitReportButton => _pick(
        'Submit report',
        'புகாரைச் சமர்ப்பி',
        'වාර්තාව යොමු කරන්න',
      );

  String get reportProblemUnavailableError => _pick(
        'Task problem reporting requires server connection.',
        'சிக்கலைப் புகாரளிக்க சர்வர் இணைப்பு தேவை.',
        'වාර්තා කිරීමට සේවාදායක සම්බන්ධතාව අවශ්‍යයි.',
      );

  String get reportProblemSuccessMessage => _pick(
        'Problem report received by coordinators.',
        'புகார் பெறப்பட்டது.',
        'වාර්තාව සම්බන්ධීකාරකයින්ට ලැබුණි.',
      );

  String completeWithinDurationText(Duration window) {
    final hours = window.inHours;
    final mins = window.inMinutes.remainder(60);
    if (hours > 0 && mins == 0) {
      return _pick(
        'Complete within $hours ${hours == 1 ? 'hour' : 'hours'} of accepting.',
        'ஏற்றுக்கொண்ட $hours மணி நேரத்திற்குள் முடிக்கவும்.',
        'පිළිගැනීමෙන් පසු පැය $hours ක් ඇතුළත සම්පූර්ණ කරන්න.',
      );
    }
    final totalMins = window.inMinutes.clamp(1, 10000);
    return _pick(
      'Complete within $totalMins minutes of accepting.',
      'ஏற்றுக்கொண்ட $totalMins நிமிடத்திற்குள் முடிக்கவும்.',
      'පිළිගැනීමෙන් පසු මිනිත්තු $totalMins ක් ඇතුළත සම්පූර්ණ කරන්න.',
    );
  }

  String get acceptTaskFullButton => _pick(
        'Accept task',
        'பணியை ஏற்றுக்கொள்',
        'කාර්යය පිළිගන්න',
      );

  String get notNowButton => _pick(
        'Not now',
        'இப்போது வேண்டாம்',
        'දැන් නොවේ',
      );

  String get taskAlreadyTakenError => _pick(
        'Task could not be assigned — it may have already been accepted by another volunteer.',
        'பணியை ஒதுக்க முடியவில்லை — வேறொருவர் ஏற்கனவே ஏற்றுக்கொண்டிருக்கலாம்.',
        'කාර්යය පැවරීමට නොහැක — වෙනත් ස්වේච්ඡා සේවකයෙකු එය පිළිගෙන ඇති බව පෙනේ.',
      );

  String get taskOnlineRequiredToAcceptError => _pick(
        'Go online from Dashboard before accepting this task.',
        'பணியை ஏற்கும் முன் ஆன்லைன் செல்லவும்.',
        'පිළිගැනීමට පෙර සබැඳි වන්න.',
      );

  // --- VOL-18, VOL-19 & VOL-20 Donor Pickup & Volunteer ID ---

  String get donorPickupTitle => _pick(
        'Donor pickup',
        'நன்கொடையாளர் சேகரிப்பு',
        'දායක භාරගැනීම',
      );

  String pickupStageLabel(VolunteerPickupStage stage) {
    switch (stage) {
      case VolunteerPickupStage.accepted:
        return _pick('Accepted', 'ஏற்றுக்கொண்டது', 'පිළිගත්තා');
      case VolunteerPickupStage.arrived:
        return _pick('Arrived', 'வந்தடைந்தார்', 'පැමිණියා');
      case VolunteerPickupStage.verified:
        return _pick('Verified', 'சரிபார்க்கப்பட்டது', 'තහවුරු කළා');
      case VolunteerPickupStage.collected:
        return _pick('Collected', 'சேகரிக்கப்பட்டது', 'එකතු කළා');
    }
  }

  String get donorSectionEyebrow => _pick(
        'DONOR',
        'நன்கொடையாளர்',
        'දායකයා',
      );

  String get callButtonLabel => _pick(
        'Call',
        'அழை',
        'අමතන්න',
      );

  String get collectFieldLabel => _pick(
        'Collect',
        'சேகரிக்கவும்',
        'එකතු කිරීම',
      );

  String get pickupWindowFieldLabel => _pick(
        'Pickup window',
        'சேகரிப்பு நேரம்',
        'ලබාගන්නා වේලාව',
      );

  String get thenDeliverToFieldLabel => _pick(
        'Then deliver to',
        'பின்னர் வழங்கும் இடம்',
        'පසුව භාරදෙන ස්ථානය',
      );

  String get havingTroubleReportProblemLink => _pick(
        'Having trouble? Report a problem',
        'சிக்கல் உள்ளதா? புகாரளி',
        'ගැටලුවක්ද? ගැටලුවක් වාර්තා කරන්න',
      );

  String get navigateToPickupButton => _pick(
        'Navigate to pickup',
        'சேகரிப்பு இடத்திற்குச் செல்',
        'ලබාගන්නා ස්ථානයට මඟපෙන්වන්න',
      );

  String get navigateAgainButton => _pick(
        'Navigate again',
        'மீண்டும் வழிசெலுத்து',
        'නැවත මඟපෙන්වන්න',
      );

  String get iveArrivedButton => _pick(
        "I've arrived",
        'நான் வந்துவிட்டேன்',
        'මම පැමිණියා',
      );

  String get unlocksWithin100mHelper => _pick(
        "Unlocks when you're within 100 m of the pickup point.",
        'சேகரிப்பு இடத்திலிருந்து 100 மீட்டருக்குள் வந்ததும் திறக்கும்.',
        'ලබාගන්නා ස්ථානයට මීටර් 100 ක් ඇතුළත විවෘත වේ.',
      );

  String withinPickupDistanceBadge(int meters) => _pick(
        'Within pickup range · $meters m away',
        'சேகரிப்பு வரம்பிற்குள் · $meters மீ தொலைவில்',
        'ලබාගැනීමේ සීමාව තුළ · මීටර් $meters ක් දුරින්',
      );

  String get within100mPickupBadge => _pick(
        'Within 100 m of pickup point',
        'சேகரிப்பு இடத்திற்கு 100 மீட்டருக்குள்',
        'ලබාගන්නා ස්ථානයට මීටර් 100 ක් ඇතුළත',
      );

  String get arrivalPermissionDeniedHelper => _pick(
        'Location permission denied. Enable location access to verify pickup range.',
        'இட அனுமதி மறுக்கப்பட்டது. வரம்பை உறுதிப்படுத்த இட அணுகலை இயக்கவும்.',
        'ස්ථාන අවසරය ප්‍රතික්ෂේප විය. දුර තහවුරු කිරීමට ස්ථාන ප්‍රවේශය සබල කරන්න.',
      );

  String get arrivalLocationUnavailableHelper => _pick(
        'GPS signal or pickup coordinates unavailable. Arrival cannot be verified.',
        'GPS அல்லது சேகரிப்பு ஆயத்தொலைவுகள் இல்லை. வருகையை உறுதிப்படுத்த முடியவில்லை.',
        'GPS හෝ ස්ථාන දත්ත නොමැත. පැමිණීම තහවුරු කළ නොහැක.',
      );

  String get arrivalLocationStaleHelper => _pick(
        'GPS reading is outdated. Retry to verify your current location.',
        'GPS தகவல் பழையதாக உள்ளது. தற்போதைய இடத்தை சரிபார்க்க மீண்டும் முயற்சிக்கவும்.',
        'GPS දත්ත පැරණි වී ඇත. වත්මන් ස්ථානය තහවුරු කිරීමට නැවත උත්සාහ කරන්න.',
      );

  String get mapNavigationUnavailableError => _pick(
        'Pickup map coordinates unavailable for external navigation.',
        'வழிசெலுத்தலுக்கு சேகரிப்பு ஆயத்தொலைவுகள் இல்லை.',
        'මඟපෙන්වීම සඳහා ස්ථාන දත්ත නොමැත.',
      );

  String get arrivalUpdateFailedError => _pick(
        'Could not confirm arrival right now. Please try again.',
        'வருகையை இப்போது உறுதிப்படுத்த முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
        'දැන් පැමිණීම තහවුරු කළ නොහැක. නැවත උත්සාහ කරන්න.',
      );

  String get simulatedMapPreviewBadge => _pick(
        'DEV PREVIEW · Simulated map',
        'முன்னோட்டம் · மாதிரி வரைபடம்',
        'පෙරදසුන · ආදර්ශ සිතියම',
      );

  String get simulatedArrivalNotice => _pick(
        'DEV PREVIEW · Simulated within-100m arrival location',
        'முன்னோட்டம் · 100மீ வருகை உருவகப்படுத்துதல்',
        'පෙරදසුන · මීටර් 100 ඇතුළත ආදර්ශ ස්ථානය',
      );

  String get donorPickupUnauthorizedTitle => _pick(
        'Task details unavailable',
        'பணி விவரங்கள் கிடைக்கவில்லை',
        'කාර්ය විස්තර ලබාගත නොහැක',
      );

  String get donorPickupUnauthorizedBody => _pick(
        'Donor contact and pickup details are only visible for your authorized assigned task.',
        'அங்கீகரிக்கப்பட்ட ஒதுக்கப்பட்ட பணிக்கு மட்டுமே நன்கொடையாளர் விவரங்கள் காட்டப்படும்.',
        'දායක විස්තර පෙන්වනුයේ ඔබට පැවරුණු වලංගු කාර්යය සඳහා පමණි.',
      );

  String get yourVolunteerIdTitle => _pick(
        'Your volunteer ID',
        'உங்கள் தன்னார்வலர் அடையாளம்',
        'ඔබේ ස්වේච්ඡා හැඳුනුම්පත',
      );

  String get verifiedVolunteerBadge => _pick(
        'Verified volunteer',
        'சரிபார்க்கப்பட்ட தன்னார்வலர்',
        'තහවුරු කළ ස්වේච්ඡා සේවක',
      );

  String volunteerIdLine(String volunteerId) => _pick(
        'Volunteer ID · $volunteerId',
        'தன்னார்வலர் ஐடி · $volunteerId',
        'ස්වේච්ඡා අංකය · $volunteerId',
      );

  String get assignedTaskEyebrow => _pick(
        'ASSIGNED TASK',
        'ஒதுக்கப்பட்ட பணி',
        'පැවරුණු කාර්යය',
      );

  String get volunteerQrCodeTitle => _pick(
        'Volunteer QR Code',
        'தன்னார்வலர் QR குறியீடு',
        'ස්වේච්ඡා QR කේතය',
      );

  String get qrValidForThisTaskOnly => _pick(
        'Valid for this task only',
        'இந்தப் பணிக்கு மட்டுமே செல்லுபடியாகும்',
        'මෙම කාර්යය සඳහා පමණක් වලංගු වේ',
      );

  String codeRefreshesInText(String countdownMmSs) => _pick(
        'Code refreshes in $countdownMmSs.',
        '$countdownMmSs இல் குறியீடு புதுப்பிக்கப்படும்.',
        'කේතය $countdownMmSs කින් අලුත් වේ.',
      );

  String get expiredOrUsedCodesNote => _pick(
        'Expired or already-used codes will not work.',
        'காலாவதியான அல்லது பயன்படுத்திய குறியீடுகள் வேலை செய்யாது.',
        'කල් ඉකුත් වූ හෝ භාවිත කළ කේත ක්‍රියා නොකරයි.',
      );

  String get simulatedQrPreviewBadge => _pick(
        'DEV PREVIEW · Simulated QR',
        'முன்னோட்டம் · மாதிரி QR',
        'පෙරදසුන · ආදර්ශ QR',
      );

  String get qrUnavailableError => _pick(
        'Verification QR unavailable without server token service.',
        'சர்வர் டோக்கன் சேவை இன்றி QR கிடைக்காது.',
        'සේවාදායක ටෝකන් සේවාව නොමැතිව QR ලබාගත නොහැක.',
      );

  String get qrExpiredLabel => _pick(
        'Code expired · Refreshing...',
        'குறியீடு காலாவதியானது · புதுப்பிக்கிறது...',
        'කේතය කල් ඉකුත් විය · අලුත් වෙමින්...',
      );

  String get refreshQrButton => _pick(
        'Refresh code',
        'குறியீட்டைப் புதுப்பி',
        'කේතය අලුත් කරන්න',
      );

  String get showVolunteerIdToDonorInfo => _pick(
        'Show this to the donor. They check your name and photo or scan the QR, then give you a 6-digit code.',
        'இதை நன்கொடையாளரிடம் காட்டுங்கள். அவர்கள் உங்கள் பெயர் மற்றும் புகைப்படத்தைச் சரிபார்த்து அல்லது QR ஐ ஸ்கேன் செய்து 6 இலக்க குறியீட்டைத் தருவார்கள்.',
        'මෙය දායකයාට පෙන්වන්න. ඔවුන් ඔබේ නම සහ ඡායාරූපය පරීක්ෂා කර හෝ QR කේතය ස්කෑන් කර අංක 6ක කේතයක් ලබා දෙනු ඇත.',
      );

  String get nextEnterDonorCodeButton => _pick(
        'Next: Enter donor code',
        'அடுத்து: நன்கொடையாளர் குறியீட்டை உள்ளிடுக',
        'ඊළඟට: දායක කේතය ඇතුළත් කරන්න',
      );

  String get enterDonorCodeButton => _pick(
        'Enter donor code',
        'நன்கொடையாளர் குறியீட்டை உள்ளிடுக',
        'දායක කේතය ඇතුළත් කරන්න',
      );

  String get orDividerLabel => _pick(
        'OR',
        'அல்லது',
        'හෝ',
      );

  String get scanQrCodeButton => _pick(
        'Scan QR code',
        'QR குறியீட்டை ஸ்கேன் செய்',
        'QR කේතය ස්කෑන් කරන්න',
      );

  String get scanDonorQrTitle => _pick(
        'Scan donor QR code',
        'நன்கொடையாளர் QR குறியீட்டை ஸ்கேன் செய்',
        'දායක QR කේතය ස්කෑන් කරන්න',
      );

  String get scanDonorQrInstruction => _pick(
        "Align the donor's QR code within the frame",
        'சட்டகத்திற்குள் நன்கொடையாளரின் QR குறியீட்டை சீரமைக்கவும்',
        'රාමුව තුළ දායකයාගේ QR කේතය පෙළගස්වන්න',
      );

  String get enterDonorCodeManuallyButton => _pick(
        'Enter donor code manually',
        'நன்கொடையாளர் குறியீட்டை கைமுறையாக உள்ளிடுக',
        'දායක කේතය අතින් ඇතුළත් කරන්න',
      );

  String get qrScannerPermissionDeniedError => _pick(
        'Camera permission denied. Allow camera access or enter the 6-digit donor code instead.',
        'கேமரா அனுமதி மறுக்கப்பட்டது. கேமரா அணுகலை அனுமதிக்கவும் அல்லது 6 இலக்க குறியீட்டை உள்ளிடவும்.',
        'කැමරා අවසරය ප්‍රතික්ෂේප විය. කැමරා ප්‍රවේශය ලබා දෙන්න හෝ අංක 6ක කේතය ඇතුළත් කරන්න.',
      );

  String get qrScannerUnavailableError => _pick(
        'QR scanner is unavailable on this device. Please enter the 6-digit donor code instead.',
        'இந்த சாதனத்தில் QR ஸ்கேனர் கிடைக்கவில்லை. 6 இலக்க குறியீட்டை உள்ளிடவும்.',
        'මෙම උපාංගයේ QR ස්කෑනරය ලබාගත නොහැක. අංක 6ක කේතය ඇතුළත් කරන්න.',
      );

  String get qrVerificationServiceUnavailableError => _pick(
        'Donor QR verification service is currently unavailable. Please enter the 6-digit donor code instead.',
        'நன்கொடையாளர் QR சரிபார்ப்பு சேவை இப்போது கிடைக்கவில்லை. 6 இலக்க குறியீட்டை உள்ளிடவும்.',
        'දායක QR තහවුරු කිරීමේ සේවාව දැනට ලබාගත නොහැක. අංක 6ක කේතය ඇතුළත් කරන්න.',
      );

  String get donorQrInvalidError => _pick(
        'Invalid donor QR code. Please scan again or enter the 6-digit code.',
        'தவறான நன்கொடையாளர் QR குறியீடு. மீண்டும் ஸ்கேன் செய்யவும் அல்லது 6 இலக்க குறியீட்டை உள்ளிடவும்.',
        'වලංගු නොවන දායක QR කේතයකි. නැවත ස්කෑන් කරන්න හෝ අංක 6ක කේතය ඇතුළත් කරන්න.',
      );

  String get donorQrExpiredError => _pick(
        'This donor QR code has expired. Ask the donor to refresh it or use the 6-digit code.',
        'இந்த நன்கொடையாளர் QR குறியீடு காலாவதியாகிவிட்டது. புதுப்பிக்கச் சொல்லவும் அல்லது 6 இலக்க குறியீட்டைப் பயன்படுத்தவும்.',
        'මෙම දායක QR කේතය කල් ඉකුත් වී ඇත. අලුත් කරන ලෙස ඉල්ලන්න හෝ අංක 6ක කේතය භාවිතා කරන්න.',
      );

  String get donorQrUnrelatedTaskError => _pick(
        'This QR code belongs to a different pickup task.',
        'இந்த QR குறியீடு வேறொரு சேகரிப்புப் பணிக்கு உரியது.',
        'මෙම QR කේතය වෙනත් ලබාගැනීමේ කාර්යයකට අයත් වේ.',
      );

  String get donorQrAlreadyUsedError => _pick(
        'This donor QR code has already been used.',
        'இந்த நன்கொடையாளர் QR குறியீடு ஏற்கனவே பயன்படுத்தப்பட்டது.',
        'මෙම දායක QR කේතය දැනටමත් භාවිතා කර ඇත.',
      );

  String get donorQrVerifiedBannerTitle => _pick(
        'Donor QR verified',
        'நன்கொடையாளர் QR சரிபார்க்கப்பட்டது',
        'දායක QR තහවුරු විය',
      );

  String get donorQrVerifiedBannerSubtitle => _pick(
        'Confirm collected item quantities below before completing pickup.',
        'சேகரிப்பை முடிப்பதற்கு முன் கீழே உள்ள பொருட்களின் அளவுகளை உறுதிப்படுத்தவும்.',
        'ලබාගැනීම සම්පූර්ණ කිරීමට පෙර පහත අයිතම ප්‍රමාණ තහවුරු කරන්න.',
      );

  String get donorNotHereLink => _pick(
        'Donor not here?',
        'நன்கொடையாளர் இங்கே இல்லையா?',
        'දායකයා මෙහි නැද්ද?',
      );

  String get donorCodeScreenMissingNotice => _pick(
        'Donor code entry screen (Screen 21) is not connected yet.',
        'நன்கொடையாளர் குறியீடு உள்ளீட்டுத் திரை இன்னும் இணைக்கப்படவில்லை.',
        'දායක කේත ඇතුළත් කිරීමේ තිරය තවම සම්බන්ධ කර නැත.',
      );

  // --- VOL-21, VOL-22 & VOL-23 Verify Pickup & Collection Confirmation ---

  String get verifyPickupTitle => _pick(
        'Verify pickup',
        'சேகரிப்பைச் சரிபார்',
        'ලබාගැනීම තහවුරු කරන්න',
      );

  String get enterDonorCodeHeading => _pick(
        "Enter the donor's 6-digit code",
        'நன்கொடையாளரின் 6 இலக்கக் குறியீட்டை உள்ளிடவும்',
        'දායකයාගේ අංක 6 කේතය ඇතුළත් කරන්න',
      );

  String get enterDonorCodeSubtitle => _pick(
        'The donor gives you this code after checking your ID.',
        'உங்கள் அடையாளத்தைச் சரிபார்த்த பிறகு நன்கொடையாளர் இந்தக் குறியீட்டைத் தருவார்.',
        'ඔබේ හැඳුනුම්පත පරීක්ෂා කිරීමෙන් පසු දායකයා මෙම කේතය ලබා දෙනු ඇත.',
      );

  String get donorCantFindCodeLink => _pick(
        "Donor can't find the code?",
        'நன்கொடையாளரால் குறியீட்டைக் கண்டுபிடிக்க முடியவில்லையா?',
        'දායකයාට කේතය සොයාගත නොහැකිද?',
      );

  String incorrectCodeTriesLeft(int remainingTries) {
    final unit = remainingTries == 1 ? 'try' : 'tries';
    return _pick(
      'Incorrect code · $remainingTries $unit left',
      'தவறான குறியீடு · $remainingTries முயற்சி மீதம்',
      'වැරදි කේතයකි · වාර $remainingTries ක් ඉතිරිය',
    );
  }

  String get incorrectCodeGeneric => _pick(
        'Incorrect code. Please check with the donor and try again.',
        'தவறான குறியீடு. நன்கொடையாளரிடம் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.',
        'වැරදි කේතයකි. දායකයා සමඟ පරීක්ෂා කර නැවත උත්සාහ කරන්න.',
      );

  String get verificationAttemptsExhaustedError => _pick(
        'Too many incorrect attempts. Verification is locked until recovery is completed.',
        'அதிக தவறான முயற்சிகள். மீட்பு முடியும் வரை சரிபார்ப்பு பூட்டப்பட்டுள்ளது.',
        'වැරදි උත්සාහයන් වැඩිය. ප්‍රතිසාධනය සම්පූර්ණ වන තෙක් තහවුරු කිරීම අවහිර කර ඇත.',
      );

  String get enterFull6DigitCodeError => _pick(
        'Enter the complete 6-digit numeric code.',
        'முழுமையான 6 இலக்க எண் குறியீட்டை உள்ளிடவும்.',
        'සම්පූර්ණ අංක 6 කේතය ඇතුළත් කරන්න.',
      );

  String get verificationServiceUnavailableError => _pick(
        'Donor verification service unavailable right now. Pending verification (Not synced).',
        'நன்கொடையாளர் சரிபார்ப்புச் சேவை இப்போது இல்லை. சரிபார்ப்பு நிலுவையில் (ஒத்திசைக்கப்படவில்லை).',
        'දායක තහවුරු කිරීමේ සේවාව දැන් ලබාගත නොහැක. තහවුරු කිරීම පොරොත්තුවෙන් (සමමුහුර්ත නොවීය).',
      );

  String get verificationNetworkError => _pick(
        'Network error during verification. Pending verification (Not synced). Attempts were not used.',
        'சரிபார்ப்பின் போது இணையப் பிழை. நிலுவையில் உள்ளது (ஒத்திசைக்கப்படவில்லை). முயற்சிகள் குறையவில்லை.',
        'තහවුරු කිරීමේදී ජාල දෝෂයක්. පොරොත්තුවෙන් පවතී (සමමුහුර්ත නොවීය). උත්සාහ වාර අඩු නොවීය.',
      );

  String get verificationOfflineBlockedNotice => _pick(
        'No internet · Pending verification (Not synced). Connect online to verify donor code.',
        'இணையம் இல்லை · சரிபார்ப்பு நிலுவையில் (ஒத்திசைக்கப்படவில்லை). சரிபார்க்க இணையத்தில் இணையவும்.',
        'අන්තර්ජාලය නැත · තහවුරු කිරීම පොරොත්තුවෙන් (සමමුහුර්ත නොවීය). තහවුරු කිරීමට සබැඳි වන්න.',
      );

  String get verificationOnlinePendingNote => _pick(
        'Pending verification · Online validation required before collection is synced.',
        'சரிபார்ப்பு நிலுவையில் · சேகரிப்பு ஒத்திசைக்கப்படுவதற்கு முன்பு ஆன்லைன் சரிபார்ப்பு தேவை.',
        'තහවුරු කිරීම පොරොත්තුවෙන් · සමමුහුර්ත කිරීමට පෙර මාර්ගගත තහවුරු කිරීම අවශ්‍ය වේ.',
      );

  String get verificationDurableOfflineSyncNote => _pick(
        'Pending verification · Saved locally (Not synced). Will retry verification when online.',
        'சரிபார்ப்பு நிலுவையில் · உள்ளூரில் சேமிக்கப்பட்டது (ஒத்திசைக்கப்படவில்லை).',
        'තහවුරු කිරීම පොරොත්තුවෙන් · ප්‍රාදේශීයව සුරැකිණි (සමමුහුර්ත නොවීය).',
      );

  String collectedQuantityStatement(String formattedSummary) => _pick(
        'I collected $formattedSummary',
        'நான் $formattedSummary சேகரித்தேன்',
        'මම $formattedSummary එකතු කළෙමි',
      );

  String get differentAmountPrompt => _pick(
        'Different amount?',
        'வேறு அளவா?',
        'වෙනස් ප්‍රමාණයක්ද?',
      );

  String get editQuantityLink => _pick(
        'Edit quantity',
        'அளவைத் திருத்து',
        'ප්‍රමාණය සංස්කරණය',
      );

  String get editQuantityDialogTitle => _pick(
        'Edit collected quantity',
        'சேகரித்த அளவைத் திருத்து',
        'එකතු කළ ප්‍රමාණය සංස්කරණය කරන්න',
      );

  String originalExpectedQuantityLabel(String formattedExpected) => _pick(
        'Original expected: $formattedExpected',
        'அசல் எதிர்பார்க்கப்பட்டது: $formattedExpected',
        'මුල් අපේක්ෂිත ප්‍රමාණය: $formattedExpected',
      );

  String get actualCollectedQuantityLabel => _pick(
        'Actual collected quantity',
        'உண்மையில் சேகரிக்கப்பட்ட அளவு',
        'සැබවින්ම එකතු කළ ප්‍රමාණය',
      );

  String get invalidQuantityError => _pick(
        'Enter a valid quantity greater than zero.',
        'பூஜ்ஜியத்திற்கு மேற்பட்ட சரியான அளவை உள்ளிடவும்.',
        'බිංදුවට වඩා වැඩි වලංගු ප්‍රමාණයක් ඇතුළත් කරන්න.',
      );

  String quantityExceedsLimitError(int maxAllowed) => _pick(
        'Collected quantity cannot exceed $maxAllowed.',
        'சேகரிக்கப்பட்ட அளவு $maxAllowed ஐ தாண்ட முடியாது.',
        'එකතු කළ ප්‍රමාණය $maxAllowed ඉක්මවිය නොහැක.',
      );

  String discrepancyRecordedNote(String formattedExpected) => _pick(
        'Quantity differs from original expected ($formattedExpected). Discrepancy will be recorded.',
        'அசல் எதிர்பார்த்த அளவிலிருந்து ($formattedExpected) வேறுபடுகிறது. வேறுபாடு பதிவு செய்யப்படும்.',
        'මුල් අපේක්ෂිත ප්‍රමාණයට ($formattedExpected) වඩා වෙනස්ය. වෙනස සටහන් කරනු ලැබේ.',
      );

  String get saveQuantityButton => _pick(
        'Save quantity',
        'அளவைச் சேமி',
        'ප්‍රමාණය සුරකින්න',
      );

  String get confirmCollectionButton => _pick(
        'Confirm collection',
        'சேகரிப்பை உறுதிப்படுத்து',
        'එකතු කිරීම තහවුරු කරන්න',
      );

  String get reportProblemSimpleLink => _pick(
        'Report a problem',
        'சிக்கலைப் புகாரளி',
        'ගැටලුවක් වාර්තා කරන්න',
      );

  String get cantReachReportProblemLink => _pick(
        "Can't reach them? Report a problem",
        'தொடர்பு கொள்ள முடியவில்லையா? சிக்கலைப் புகாரளி',
        'සම්බන්ධ වීමට නොහැකිද? ගැටලුවක් වාර්තා කරන්න',
      );

  String get recipientSectionEyebrow => _pick(
        'RECIPIENT',
        'பெறுநர்',
        'ලබන්නා',
      );

  String get hubCoordinatorSectionEyebrow => _pick(
        'HUB COORDINATOR',
        'மைய ஒருங்கிணைப்பாளர்',
        'මධ්‍යස්ථාන සම්බන්ධීකාරක',
      );

  String get contactUnavailableLabel => _pick(
        'Contact details unavailable',
        'தொடர்பு விவரங்கள் கிடைக்கவில்லை',
        'සම්බන්ධතා විස්තර ලබාගත නොහැක',
      );

  String get contactPhoneUnavailableLabel => _pick(
        'Phone number unavailable',
        'தொலைபேசி எண் கிடைக்கவில்லை',
        'දුරකථන අංකය ලබාගත නොහැක',
      );

  String get donorRecoveryDialogTitle => _pick(
        'Donor code assistance',
        'நன்கொடையாளர் குறியீட்டு உதவி',
        'දායක කේත සහාය',
      );

  String get donorRecoveryDialogDefaultBody => _pick(
        'Ask the donor to open their RescueLink Pickup Verification screen to view or refresh their 6-digit handover code. Direct verification cannot be bypassed here. If the donor still cannot find it, use Report a problem.',
        'நன்கொடையாளரின் RescueLink திரையில் 6 இலக்க குறியீட்டைப் பார்க்கச் சொல்லவும். நேரடி சரிபார்ப்பைத் தவிர்க்க முடியாது. குறியீடு கிடைக்காவிட்டால் சிக்கலைப் புகாரளிக்கவும்.',
        'දායකයාගේ RescueLink තිරයෙන් අංක 6 කේතය පරීක්ෂා කරන ලෙස ඉල්ලන්න. මෙහිදී තහවුරු කිරීම මඟහැරිය නොහැක. කේතය නොමැති නම් ගැටලුවක් වාර්තා කරන්න.',
      );

  String get requestRecoveryAssistanceButton => _pick(
        'Request code recovery',
        'குறியீடு மீட்பைக் கோரு',
        'කේත ප්‍රතිසාධනය ඉල්ලන්න',
      );

  String get simulatedVerificationBadge => _pick(
        'DEV PREVIEW · Simulated verification',
        'முன்னோட்டம் · மாதிரி சரிபார்ப்பு',
        'පෙරදසුන · ආදර්ශ තහවුරු කිරීම',
      );

  String get collectedTitle => _pick(
        'Collected',
        'சேகரிக்கப்பட்டது',
        'එකතු කළා',
      );

  String get pickupConfirmedHeading => _pick(
        'Pickup confirmed',
        'சேகரிப்பு உறுதிப்படுத்தப்பட்டது',
        'ලබාගැනීම තහවුරු විය',
      );

  String pickupConfirmedSummary({
    required String quantitySummary,
    required String donorName,
    required String formattedTime,
  }) =>
      _pick(
        '$quantitySummary collected from $donorName at $formattedTime.',
        '$formattedTime மணிக்கு $donorName இடமிருந்து $quantitySummary சேகரிக்கப்பட்டது.',
        '$formattedTime ට $donorName වෙතින් $quantitySummary එකතු කරන ලදී.',
      );

  String get nextDeliverEyebrow => _pick(
        'NEXT: DELIVER',
        'அடுத்து: வழங்கல்',
        'ඊළඟට: භාරදීම',
      );

  String get distanceFieldLabel => _pick(
        'Distance',
        'தூரம்',
        'දුර',
      );

  String get deliveryDestinationUnavailableLabel => _pick(
        'Assigned delivery destination unavailable',
        'வழங்கும் இடம் விவரம் இல்லை',
        'භාරදෙන ස්ථානය ලබාගත නොහැක',
      );

  String get routingDistanceUnavailableLabel => _pick(
        'Route distance & ETA unavailable',
        'வழி தூரம் மற்றும் நேரம் கிடைக்கவில்லை',
        'මාර්ග දුර සහ කාලය ලබාගත නොහැක',
      );

  String get simulatedRoutingBadge => _pick(
        'DEV PREVIEW · Simulated route',
        'முன்னோட்டம் · மாதிரி வழி',
        'පෙරදසුන · ආදර්ශ මාර්ගය',
      );

  String get simulatedCollectionConfirmedBadge => _pick(
        'DEV PREVIEW · Simulated collection confirmation',
        'முன்னோட்டம் · மாதிரி சேகரிப்பு உறுதிப்படுத்தல்',
        'පෙරදසුන · ආදර්ශ එකතු තහවුරු කිරීම',
      );

  String get startDeliveryButton => _pick(
        'Start delivery',
        'வழங்கலைத் தொடங்கு',
        'භාරදීම ආරම්භ කරන්න',
      );

  String get deliveryWorkflowMissingNotice => _pick(
        'Delivery workflow screen (Screen 24) is pending implementation. Collection state has been saved.',
        'வழங்கல் திரை இன்னும் செயல்படுத்தப்படவில்லை. சேகரிப்பு நிலை சேமிக்கப்பட்டது.',
        'භාරදීමේ තිරය තවම ක්‍රියාත්මක කර නැත. එකතු කළ තත්ත්වය සුරැකිණි.',
      );

  String get alreadyCollectedNotice => _pick(
        'Collection has already been verified and confirmed for this task.',
        'இந்தப் பணிக்கான சேகரிப்பு ஏற்கனவே சரிபார்க்கப்பட்டு உறுதிப்படுத்தப்பட்டது.',
        'මෙම කාර්යය සඳහා එකතු කිරීම දැනටමත් තහවුරු කර ඇත.',
      );

  // --- VOL-24A..D Local Delivery Workflow ---

  String get activeDeliveryTitle => _pick(
        'Active delivery',
        'செயலில் உள்ள வழங்கல்',
        'ක්‍රියාත්මක භාරදීම',
      );

  String deliveryStageLabel(VolunteerDeliveryStage stage) {
    switch (stage) {
      case VolunteerDeliveryStage.collected:
        return _pick('Collected', 'சேகரிக்கப்பட்டது', 'එකතු කළා');
      case VolunteerDeliveryStage.onTheWay:
        return _pick('On the way', 'வழியில்', 'යමින් සිටී');
      case VolunteerDeliveryStage.arrived:
        return _pick('Arrived', 'வந்தடைந்தார்', 'පැමිණියා');
      case VolunteerDeliveryStage.delivered:
        return _pick('Delivered', 'வழங்கப்பட்டது', 'භාර දුන්නා');
    }
  }

  String get onlinePillLabel => _pick('Online', 'ஆன்லைன்', 'සබැඳි');

  String get offlinePillLabel => _pick('Offline', 'ஆஃப்லைன்', 'නොබැඳි');

  String get deliverToEyebrow => _pick(
        'DELIVER TO',
        'வழங்கும் இடம்',
        'භාරදෙන ස්ථානය',
      );

  String get itemsFieldLabel => _pick(
        'Items',
        'பொருட்கள்',
        'අයිතම',
      );

  String get statusFieldLabel => _pick(
        'Status',
        'நிலை',
        'තත්ත්වය',
      );

  String collectedAtTimeStatus(String formattedTime) => _pick(
        'Collected $formattedTime',
        '$formattedTime மணிக்கு சேகரிக்கப்பட்டது',
        '$formattedTime ට එකතු කළා',
      );

  String get startNavigationButton => _pick(
        'Start navigation',
        'வழிசெலுத்தலைத் தொடங்கு',
        'මඟපෙන්වීම අරඹන්න',
      );

  String get arrivedAtDestinationButton => _pick(
        'Arrived at destination',
        'இலக்கை அடைந்தேன்',
        'ගමනාන්තයට පැමිණියා',
      );

  String get unlocksWithin100mDestinationHelper => _pick(
        "Unlocks when you're within 100 m of the destination.",
        'இலக்கிலிருந்து 100 மீட்டருக்குள் வந்ததும் திறக்கும்.',
        'ගමනාන්තයට මීටර් 100 ක් ඇතුළත විවෘත වේ.',
      );

  String get destinationPermissionDeniedHelper => _pick(
        'Location permission denied. Enable location access to verify destination range.',
        'இட அனுமதி மறுக்கப்பட்டது. இலக்கு வரம்பை உறுதிப்படுத்த இட அணுகலை இயக்கவும்.',
        'ස්ථාන අවසරය ප්‍රතික්ෂේප විය. දුර තහවුරු කිරීමට ස්ථාන ප්‍රවේශය සබල කරන්න.',
      );

  String get destinationLocationUnavailableHelper => _pick(
        'GPS signal or destination coordinates unavailable. Arrival cannot be verified.',
        'GPS அல்லது இலக்கு ஆயத்தொலைவுகள் இல்லை. வருகையை உறுதிப்படுத்த முடியவில்லை.',
        'GPS හෝ ගමනාන්ත දත්ත නොමැත. පැමිණීම තහවුරු කළ නොහැක.',
      );

  String get destinationNavigationUnavailableError => _pick(
        'Destination coordinates unavailable for external navigation.',
        'வழிசெலுத்தலுக்கு இலக்கு ஆயத்தொலைவுகள் இல்லை.',
        'මඟපෙන්වීම සඳහා ගමනාන්ත දත්ත නොමැත.',
      );

  String get deliveryArrivalUpdateFailedError => _pick(
        'Could not record destination arrival right now. Please try again.',
        'இலக்கு வருகையை இப்போது பதிவு செய்ய முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
        'ගමනාන්ත පැමිණීම දැන් සටහන් කළ නොහැක. නැවත උත්සාහ කරන්න.',
      );

  String get simulatedDeliveryArrivalNotice => _pick(
        'DEV PREVIEW · Simulated within-100m destination arrival',
        'முன்னோட்டம் · 100மீ இலக்கு வருகை உருவகப்படுத்துதல்',
        'පෙරදසුන · මීටර් 100 ගමනාන්ත ආදර්ශ ස්ථානය',
      );

  String get deliveryUnauthorizedTitle => _pick(
        'Delivery details unavailable',
        'வழங்கல் விவரங்கள் கிடைக்கவில்லை',
        'භාරදීමේ විස්තර ලබාගත නොහැක',
      );

  String get deliveryUnauthorizedBody => _pick(
        'Delivery details are only visible for your authorized collected task.',
        'அங்கீகரிக்கப்பட்ட சேகரிக்கப்பட்ட பணிக்கு மட்டுமே வழங்கல் விவரங்கள் காட்டப்படும்.',
        'භාරදීමේ විස්තර පෙන්වනුයේ ඔබේ වලංගු එකතු කළ කාර්යය සඳහා පමණි.',
      );

  String get deliveryRequiresCollectedError => _pick(
        'Complete pickup verification and collection confirmation before starting delivery.',
        'வழங்கலைத் தொடங்கும் முன்பு சேகரிப்பு சரிபார்ப்பை முடிக்கவும்.',
        'භාරදීම ආරම්භ කිරීමට පෙර ලබාගැනීම තහවුරු කරන්න.',
      );

  String get confirmDeliveryTitle => _pick(
        'Confirm delivery',
        'வழங்கலை உறுதிப்படுத்து',
        'භාරදීම තහවුරු කරන්න',
      );

  String get enterRecipient6DigitCodeHeading => _pick(
        "Enter the recipient's 6-digit code",
        'பெறுநரின் 6 இலக்கக் குறியீட்டை உள்ளிடவும்',
        'ලබන්නාගේ අංක 6 කේතය ඇතුළත් කරන්න',
      );

  String enterRecipientCodeSubtitleWithName(String recipientName) => _pick(
        '$recipientName gets this code in the app when you arrive.',
        'நீங்கள் வந்ததும் $recipientName இந்தக் குறியீட்டை செயலியில் பெறுவார்.',
        'ඔබ පැමිණි පසු $recipientName හට මෙම කේතය යෙදුමෙන් ලැබේ.',
      );

  String get enterRecipientCodeSubtitleGeneric => _pick(
        'The recipient gives you this code after checking the delivered items.',
        'வழங்கப்பட்ட பொருட்களைச் சரிபார்த்த பிறகு பெறுநர் இந்தக் குறியீட்டைத் தருவார்.',
        'භාරදුන් අයිතම පරීක්ෂා කිරීමෙන් පසු ලබන්නා මෙම කේතය ලබා දෙනු ඇත.',
      );

  String get recipientNotAvailableLink => _pick(
        'Recipient not available?',
        'பெறுநர் இங்கே இல்லையா?',
        'ලබන්නා මෙහි නැද්ද?',
      );

  String get recipientRecoveryDialogTitle => _pick(
        'Recipient assistance',
        'பெறுநர் உதவி',
        'ලබන්නාගේ සහාය',
      );

  String get recipientRecoveryDefaultBody => _pick(
        'Recipient code recovery service is not connected yet. Direct delivery verification cannot be bypassed. Use Report a problem to notify coordinators.',
        'பெறுநர் குறியீட்டு மீட்புச் சேவை இன்னும் இணைக்கப்படவில்லை. நேரடி சரிபார்ப்பைத் தவிர்க்க முடியாது. ஒருங்கிணைப்பாளர்களுக்கு புகாரளிக்கவும்.',
        'ලබන්නාගේ කේත ප්‍රතිසාධන සේවාව තවම සම්බන්ධ කර නැත. තහවුරු කිරීම මඟහැරිය නොහැක. ගැටලුවක් වාර්තා කරන්න.',
      );

  String get requestRecipientRecoveryButton => _pick(
        'Request recipient recovery',
        'மீட்பு உதவியைக் கோரு',
        'ප්‍රතිසාධනය ඉල්ලන්න',
      );

  String get deliveryAttemptsExhaustedError => _pick(
        'Too many incorrect recipient codes. Delivery verification is locked until assistance is completed.',
        'அதிக தவறான பெறுநர் குறியீடுகள். உதவி முடியும் வரை வழங்கல் சரிபார்ப்பு பூட்டப்பட்டுள்ளது.',
        'වැරදි ලබන්නාගේ කේත වැඩිය. සහාය සම්පූර්ණ වන තෙක් තහවුරු කිරීම අවහිර කර ඇත.',
      );

  String iDeliveredQuantityStatement(String formattedSummary) => _pick(
        'I delivered $formattedSummary',
        'நான் $formattedSummary வழங்கினேன்',
        'මම $formattedSummary භාර දුන්නෙමි',
      );

  String originalCollectedQuantityLabel(String formattedCollected) => _pick(
        'Confirmed collected: $formattedCollected',
        'சேகரிக்கப்பட்டது: $formattedCollected',
        'තහවුරු කළ එකතු කිරීම: $formattedCollected',
      );

  String deliveryDiscrepancyRecordedNote(String formattedCollected) => _pick(
        'Quantity differs from collected ($formattedCollected). Discrepancy will be recorded.',
        'சேகரிக்கப்பட்ட அளவிலிருந்து ($formattedCollected) வேறுபடுகிறது. வேறுபாடு பதிவு செய்யப்படும்.',
        'එකතු කළ ප්‍රමාණයට ($formattedCollected) වඩා වෙනස්ය. වෙනස සටහන් කරනු ලැබේ.',
      );

  String get addPhotoOfItemsTitle => _pick(
        'Add a photo of the items',
        'பொருட்களின் புகைப்படத்தைச் சேர்',
        'අයිතමවල ඡායාරූපයක් එක් කරන්න',
      );

  String get photoAttachedTitle => _pick(
        'Photo attached',
        'புகைப்படம் இணைக்கப்பட்டது',
        'ඡායාරූපය අමුණා ඇත',
      );

  String get deliveryPhotoAddedStatus => _pick(
        'Delivery photo added',
        'வழங்கல் புகைப்படம் சேர்க்கப்பட்டது',
        'භාරදීමේ ඡායාරූපය එක් කරන ලදී',
      );

  String get photoOfDeliveredItemsSubtitle => _pick(
        'Photo of the delivered items',
        'வழங்கப்பட்ட பொருட்களின் புகைப்படம்',
        'භාරදුන් අයිතමවල ඡායාරූපය',
      );

  String get optionalPhotoSubtitle => _pick(
        'Optional',
        'விருப்பத்தேர்வு',
        'විකල්පයි',
      );

  String get photoAttachedSubtitle => _pick(
        'Optional · Photo attached (items only)',
        'விருப்பத்தேர்வு · புகைப்படம் இணைக்கப்பட்டது',
        'විකල්පයි · ඡායාරූපය අමුණා ඇත',
      );

  String get replacePhotoButton => _pick(
        'Replace',
        'மாற்று',
        'මාරු කරන්න',
      );

  String get removePhotoButton => _pick(
        'Remove',
        'நீக்கு',
        'ඉවත් කරන්න',
      );

  String get deliveryPhotoCameraTitle => _pick(
        'Delivered items photo',
        'வழங்கப்பட்ட பொருட்களின் புகைப்படம்',
        'භාරදුන් අයිතම ඡායාරූපය',
      );

  String get confirmDeliveryButton => _pick(
        'Confirm delivery',
        'வழங்கலை உறுதிப்படுத்து',
        'භාරදීම තහවුරු කරන්න',
      );

  String get deliveryOfflineBlockedNotice => _pick(
        'No internet · Pending delivery verification (Not synced). Connect online to verify recipient code.',
        'இணையம் இல்லை · வழங்கல் சரிபார்ப்பு நிலுவையில் (ஒத்திசைக்கப்படவில்லை). சரிபார்க்க இணையத்தில் இணையவும்.',
        'අන්තර්ජාලය නැත · භාරදීම තහවුරු කිරීම පොරොත්තුවෙන් (සමමුහුර්ත නොවීය).',
      );

  String get deliveryServiceUnavailableError => _pick(
        'Recipient verification service unavailable right now. Pending verification (Not synced).',
        'பெறுநர் சரிபார்ப்புச் சேவை இப்போது இல்லை. சரிபார்ப்பு நிலுவையில் (ஒத்திசைக்கப்படவில்லை).',
        'ලබන්නා තහවුරු කිරීමේ සේවාව දැන් ලබාගත නොහැක. සමමුහුර්ත නොවීය.',
      );

  String get deliveryNetworkError => _pick(
        'Network error during delivery verification. Pending verification (Not synced). Attempts were not used.',
        'வழங்கல் சரிபார்ப்பின் போது இணையப் பிழை. நிலுவையில் உள்ளது. முயற்சிகள் குறையவில்லை.',
        'භාරදීම තහවුරු කිරීමේදී ජාල දෝෂයක්. උත්සාහ වාර අඩු නොවීය.',
      );

  String get alreadyDeliveredNotice => _pick(
        'This delivery has already been verified and completed.',
        'இந்த வழங்கல் ஏற்கனவே சரிபார்க்கப்பட்டு முடிந்துவிட்டது.',
        'මෙම භාරදීම දැනටමත් තහවුරු කර සම්පූර්ණ කර ඇත.',
      );

  String get deliveredTitle => _pick(
        'Delivered',
        'வழங்கப்பட்டது',
        'භාර දුන්නා',
      );

  String get deliveryCompleteHeading => _pick(
        'Delivery complete',
        'வழங்கல் முடிந்தது',
        'භාරදීම සම්පූර්ණයි',
      );

  String deliveryCompleteSummary({
    required String quantitySummary,
    required String destinationName,
    required String formattedTime,
  }) =>
      _pick(
        '$quantitySummary delivered to $destinationName at $formattedTime.',
        '$formattedTime மணிக்கு $destinationName இல் $quantitySummary வழங்கப்பட்டது.',
        '$formattedTime ට $destinationName වෙත $quantitySummary භාර දෙන ලදී.',
      );

  String get taskFieldLabel => _pick('Task', 'பணி', 'කාර්යය');

  String get receivedByFieldLabel => _pick(
        'Received by',
        'பெற்றவர்',
        'ලැබූ අය',
      );

  String get syncFieldLabel => _pick('Sync', 'ஒத்திசைவு', 'සමමුහුර්තය');

  String get syncedStatusLabel => _pick(
        'Synced',
        'ஒத்திசைக்கப்பட்டது',
        'සමමුහුර්ත විය',
      );

  String get notSyncedStatusLabel => _pick(
        'Not synced',
        'ஒத்திசைக்கப்படவில்லை',
        'සමමුහුර්ත නොවීය',
      );

  String thankYouVolunteerSynced(String volunteerName) => _pick(
        'Thank you, $volunteerName. Delivery completion is synced with your task record.',
        'நன்றி, $volunteerName. வழங்கல் முடிவு உங்கள் பணிப் பதிவில் ஒத்திசைக்கப்பட்டது.',
        'ස්තුතියි, $volunteerName. භාරදීම ඔබේ කාර්ය වාර්තාවට සමමුහුර්ත කර ඇත.',
      );

  String thankYouVolunteerNotSynced(String volunteerName) => _pick(
        'Thank you, $volunteerName. Synchronization is pending before task stats update.',
        'நன்றி, $volunteerName. பணிப் புள்ளிவிவரங்கள் புதுப்பிக்கப்படும் முன் ஒத்திசைவு நிலுவையில் உள்ளது.',
        'ස්තුතියි, $volunteerName. කාර්ය දත්ත යාවත්කාලීන වීමට පෙර සමමුහුර්ත කිරීම පොරොත්තුවෙන් ඇත.',
      );

  String get simulatedDeliveryCompleteBadge => _pick(
        'DEV PREVIEW · Simulated delivery confirmation',
        'முன்னோட்டம் · மாதிரி வழங்கல் உறுதிப்படுத்தல்',
        'පෙරදසුන · ආදර්ශ භාරදීම් තහවුරු කිරීම',
      );

  String get backToHomeButton => _pick(
        'Back to home',
        'முகப்புக்குத் திரும்பு',
        'මුල් පිටුවට යන්න',
      );

  // --- VOL-30..VOL-35 Hub Handover ---

  String get hubHandoverTitle => _pick(
        'Hub handover',
        'மைய ஒப்படைப்பு',
        'මධ්‍යස්ථාන භාරදීම',
      );

  String get handoverCompletedTitle => _pick(
        'Handover',
        'ஒப்படைப்பு',
        'භාරදීම',
      );

  String get hubTransferTaskLabel => _pick(
        'Hub transfer',
        'மைய மாற்றம்',
        'මධ්‍යස්ථාන මාරුව',
      );

  String get handoverToEyebrow => _pick(
        'HANDOVER TO',
        'ஒப்படைக்க வேண்டிய இடம்',
        'භාරදෙන ස්ථානය',
      );

  String get coordinatorFieldLabel => _pick(
        'Coordinator',
        'ஒருங்கிணைப்பாளர்',
        'සම්බන්ධීකාරක',
      );

  String get arrivedAtHubStatus => _pick(
        'Arrived at hub',
        'மையத்திற்கு வந்தடைந்தது',
        'මධ්‍යස්ථානයට පැමිණියා',
      );

  String get enterCoordinatorCodeHeading => _pick(
        "Enter the hub coordinator's 6-digit code",
        'மைய ஒருங்கிணைப்பாளரின் 6 இலக்க குறியீட்டை உள்ளிடவும்',
        'මධ්‍යස්ථාන සම්බන්ධීකාරකගේ අංක 6ක කේතය ඇතුළත් කරන්න',
      );

  String coordinatorCodeInstruction(String coordinatorName) => _pick(
        '$coordinatorName confirms the handover and gives you this code.',
        '$coordinatorName ஒப்படைப்பை உறுதிப்படுத்தி இந்தக் குறியீட்டைத் தருவார்.',
        '$coordinatorName භාරදීම තහවුරු කර මෙම කේතය ඔබට ලබා දෙනු ඇත.',
      );

  String get coordinatorCodeInstructionGeneric => _pick(
        'The hub coordinator confirms the handover and gives you this code.',
        'மைய ஒருங்கிணைப்பாளர் ஒப்படைப்பை உறுதிப்படுத்தி இந்தக் குறியீட்டைத் தருவார்.',
        'මධ්‍යස්ථාන සම්බන්ධීකාරක භාරදීම තහවුරු කර මෙම කේතය ඔබට ලබා දෙනු ඇත.',
      );

  String get takeHandoverPhotoLabel => _pick(
        'Take handover photo',
        'ஒப்படைப்புப் புகைப்படம் எடுக்கவும்',
        'භාරදීමේ ඡායාරූපයක් ගන්න',
      );

  String get requiredLabel => _pick(
        'Required',
        'தேவை',
        'අවශ්‍යයි',
      );

  String get handoverPhotoRequiredHelper => _pick(
        'Take a photo of the handed-over items at the hub.',
        'மையத்தில் ஒப்படைக்கப்பட்ட பொருட்களின் புகைப்படத்தை எடுக்கவும்.',
        'මධ්‍යස්ථානයේ භාරදුන් අයිතමවල ඡායාරූපයක් ගන්න.',
      );

  String get handoverPhotoAddedTitle => _pick(
        'Handover photo added',
        'ஒப்படைப்புப் புகைப்படம் சேர்க்கப்பட்டது',
        'භාරදීමේ ඡායාරූපය එක් කරන ලදී',
      );

  String get handoverPhotoAddedSubtitle => _pick(
        'Photo of the items at the hub',
        'மையத்தில் உள்ள பொருட்களின் புகைப்படம்',
        'මධ්‍යස්ථානයේ ඇති අයිතමවල ඡායාරූපය',
      );

  String get confirmHandoverButton => _pick(
        'Confirm handover',
        'ஒப்படைப்பை உறுதிப்படுத்து',
        'භාරදීම තහවුරු කරන්න',
      );

  String get stillNeededCodeAndPhoto => _pick(
        'Still needed: code and photo',
        'இன்னும் தேவை: குறியீடு மற்றும் புகைப்படம்',
        'තවමත් අවශ්‍යයි: කේතය සහ ඡායාරූපය',
      );

  String get stillNeededCode => _pick(
        'Still needed: 6-digit code',
        'இன்னும் தேவை: 6 இலக்க குறியீடு',
        'තවමත් අවශ්‍යයි: අංක 6ක කේතය',
      );

  String get stillNeededPhoto => _pick(
        'Still needed: handover photo',
        'இன்னும் தேவை: ஒப்படைப்புப் புகைப்படம்',
        'තවමත් අවශ්‍යයි: භාරදීමේ ඡායාරූපය',
      );

  String get coordinatorNotAtHubLink => _pick(
        'Coordinator not at the hub?',
        'ஒருங்கிணைப்பாளர் மையத்தில் இல்லையா?',
        'සම්බන්ධීකාරක මධ්‍යස්ථානයේ නැද්ද?',
      );

  String get coordinatorRecoveryDialogTitle => _pick(
        'Coordinator not at the hub?',
        'ஒருங்கிணைப்பாளர் மையத்தில் இல்லையா?',
        'සම්බන්ධීකාරක මධ්‍යස්ථානයේ නැද්ද?',
      );

  String get coordinatorRecoveryDialogBody => _pick(
        'Request coordinator assistance or report a problem if the hub coordinator is unavailable.',
        'மைய ஒருங்கிணைப்பாளர் இல்லை என்றால் உதவி கோரவும் அல்லது சிக்கலைப் புகாரளிக்கவும்.',
        'මධ්‍යස්ථාන සම්බන්ධීකාරක නොමැති නම් සහාය ඉල්ලන්න හෝ ගැටලුවක් වාර්තා කරන්න.',
      );

  String get requestCoordinatorRecoveryButton => _pick(
        'Request coordinator code',
        'ஒருங்கிணைப்பாளர் குறியீட்டைக் கோரு',
        'සම්බන්ධීකාරක කේතය ඉල්ලන්න',
      );

  String get handoverCompletedHeading => _pick(
        'Handover completed',
        'ஒப்படைப்பு முடிந்தது',
        'භාරදීම සම්පූර්ණයි',
      );

  String get handoverServerVerifiedBody => _pick(
        'The server verified the handover. This task is now complete.',
        'சேவையகம் ஒப்படைப்பை உறுதிப்படுத்தியது. இந்தப் பணி இப்போது முடிந்தது.',
        'සේවාදායකය භාරදීම තහවුරු කළේය. මෙම කාර්යය දැන් සම්පූර්ණයි.',
      );

  String get handoverSimulatedVerifiedBody => _pick(
        'DEV PREVIEW · Simulated handover verified. This preview task is complete.',
        'முன்னோட்டம் · மாதிரி ஒப்படைப்பு உறுதிப்படுத்தப்பட்டது. இந்தப் பணி முடிந்தது.',
        'පෙරදසුන · ආදර්ශ භාරදීම තහවුරු විය. මෙම පෙරදසුන් කාර්යය සම්පූර්ණයි.',
      );

  String get hubFieldLabel => _pick('Hub', 'மையம்', 'මධ්‍යස්ථානය');

  String get completedFieldLabel => _pick(
        'Completed',
        'முடிந்தது',
        'සම්පූර්ණ කළේ',
      );

  String get backToMyTasksButton => _pick(
        'Back to My Tasks',
        'எனது பணிகளுக்குத் திரும்பு',
        'මගේ කාර්යයන් වෙත යන්න',
      );

  String get handoverExpiredCodeError => _pick(
        'This coordinator code has expired. Please request a new code.',
        'இந்த ஒருங்கிணைப்பாளர் குறியீடு காலாவதியாகிவிட்டது. புதிய குறியீட்டைக் கோரவும்.',
        'මෙම සම්බන්ධීකාරක කේතය කල් ඉකුත් වී ඇත. කරුණාකර නව කේතයක් ඉල්ලන්න.',
      );

  String get handoverServiceUnavailableError => _pick(
        'Hub handover verification service is currently unavailable.',
        'மைய ஒப்படைப்பு சரிபார்ப்பு சேவை இப்போது கிடைக்கவில்லை.',
        'මධ්‍යස්ථාන භාරදීම තහවුරු කිරීමේ සේවාව දැනට ලබාගත නොහැක.',
      );

  String get handoverCameraPermissionDeniedError => _pick(
        'Camera permission denied. Allow camera access to take the handover photo.',
        'கேமரா அனுமதி மறுக்கப்பட்டது. ஒப்படைப்புப் புகைப்படம் எடுக்க கேமரா அணுகலை அனுமதிக்கவும்.',
        'කැමරා අවසරය ප්‍රතික්ෂේප විය. භාරදීමේ ඡායාරූපය ගැනීමට කැමරා ප්‍රවේශය ලබා දෙන්න.',
      );

  String get handoverPhotoRequiredError => _pick(
        'Please take a handover photo before confirming.',
        'உறுதிப்படுத்துவதற்கு முன் ஒப்படைப்புப் புகைப்படம் எடுக்கவும்.',
        'තහවුරු කිරීමට පෙර භාරදීමේ ඡායාරූපයක් ගන්න.',
      );

  String get alreadyHandedOverNotice => _pick(
        'This hub handover has already been completed.',
        'இந்த மைய ஒப்படைப்பு ஏற்கனவே முடிக்கப்பட்டுவிட்டது.',
        'මෙම මධ්‍යස්ථාන භාරදීම දැනටමත් සම්පූර්ණ කර ඇත.',
      );

  // Screens 35–39: Incident Reporting & Live Map
  String get reportIncidentTitle => _pick(
        'Report an incident',
        'சம்பவத்தைப் புகாரளி',
        'සිදුවීමක් වාර්තා කරන්න',
      );

  String get reportIncidentSubtitle => _pick(
        'Ground report · not for emergencies',
        'கள அறிக்கை · அவசரநிலைகளுக்கு அல்ல',
        'බිම් වාර්තාව · හදිසි අවස්ථා සඳහා නොවේ',
      );

  String get incidentEmergencyBannerPrefix => _pick(
        'Someone in danger? Don\'t fill this form.',
        'யாரேனும் ஆபத்தில் உள்ளார்களா? இந்தப் படிவத்தை நிரப்ப வேண்டாம்.',
        'කවුරුන් හෝ අනතුරේද? මෙම පෝරමය පුරවන්න එපා.',
      );

  String get incidentUseSosLink => _pick(
        'Use SOS',
        'SOS ஐப் பயன்படுத்து',
        'SOS භාවිතා කරන්න',
      );

  String get incidentTypeEyebrow => _pick(
        'INCIDENT TYPE',
        'சம்பவ வகை',
        'සිදුවීම් වර්ගය',
      );

  String get incidentTypeFlood => _pick(
        'Flood',
        'வெள்ளம்',
        'ගංවතුර',
      );

  String get incidentTypeLandslide => _pick(
        'Landslide',
        'மண்சரிவு',
        'නායයෑම',
      );

  String get incidentTypeFire => _pick(
        'Fire',
        'தீ',
        'ගින්න',
      );

  String get incidentTypeRoadBlocked => _pick(
        'Road blocked',
        'சாலை அடைப்பு',
        'මාර්ගය අවහිරයි',
      );

  String get incidentTypeOther => _pick(
        'Other',
        'மற்றவை',
        'වෙනත්',
      );

  String get incidentLocationEyebrow => _pick(
        'LOCATION',
        'இடம்',
        'ස්ථානය',
      );

  String get adjustPinAction => _pick(
        'Adjust pin',
        'பின் சரிசெய்',
        'පින් සකසන්න',
      );

  String get adjustPinDialogTitle => _pick(
        'Adjust incident pin',
        'சம்பவ இடத்தைச் சரிசெய்',
        'සිදුවීම් ස්ථානය සකසන්න',
      );

  String get adjustPinInstruction => _pick(
        'Tap on the map to move the incident pin.',
        'சம்பவ பின்னை நகர்த்த வரைபடத்தில் தட்டவும்.',
        'සිදුවීම් පින් එක ගෙනයාමට සිතියම මත තට්ටු කරන්න.',
      );

  String get confirmPinButton => _pick(
        'Use this location',
        'இந்த இடத்தைப் பயன்படுத்து',
        'මෙම ස්ථානය භාවිතා කරන්න',
      );

  String get locatingGpsLabel => _pick(
        'Detecting GPS location…',
        'GPS இடம் கண்டறியப்படுகிறது…',
        'GPS ස්ථානය හඳුනාගනිමින්…',
      );

  String get incidentLocationUnavailable => _pick(
        'Location unavailable',
        'இடம் கிடைக்கவில்லை',
        'ස්ථානය ලබාගත නොහැක',
      );

  String get incidentLocationPermissionDenied => _pick(
        'Location permission denied. Allow GPS or adjust pin.',
        'இருப்பிட அனுமதி மறுக்கப்பட்டது. GPS அனுமதி அளிக்கவும் அல்லது பின்னை சரிசெய்யவும்.',
        'ස්ථාන අවසරය ප්‍රතික්ෂේප විය. GPS අවසර දෙන්න හෝ පින් සකසන්න.',
      );

  String get incidentManualPinLabel => _pick(
        'Adjusted pin (manual)',
        'சரிசெய்யப்பட்ட பின் (கைமுறை)',
        'සකස් කළ පින් (අතින්)',
      );

  String incidentGpsAccuracyLabel(int meters) => _pick(
        'GPS accuracy ± $meters m',
        'GPS துல்லியம் ± $meters மீ',
        'GPS නිරවද්‍යතාව ± $meters m',
      );

  String get retryLocationButton => _pick(
        'Retry GPS',
        'GPS மீண்டும் முயற்சி',
        'GPS නැවත උත්සාහ කරන්න',
      );

  String get severityEyebrow => _pick(
        'SEVERITY',
        'தீவிரம்',
        'බරපතලකම',
      );

  String get severityLowTitle => _pick(
        'Low',
        'குறைவு',
        'අඩු',
      );

  String get severityLowSubtitle => _pick(
        'Just watching',
        'கண்காணிப்பு மட்டும்',
        'නිරීක්ෂණය පමණි',
      );

  String get severityMediumTitle => _pick(
        'Medium',
        'நடுத்தரம்',
        'මධ්‍යම',
      );

  String get severityMediumSubtitle => _pick(
        'Help needed soon',
        'விரைவில் உதவி தேவை',
        'ඉක්මනින් උදව් අවශ්‍යයි',
      );

  String get severityHighTitle => _pick(
        'High',
        'அதிகம்',
        'ඉහළ',
      );

  String get severityHighSubtitle => _pick(
        'People at risk',
        'மக்கள் ஆபத்தில்',
        'මිනිසුන් අවදානමේ',
      );

  String get severityHighSosReminder => _pick(
        'If people are in immediate danger, use SOS instead of this form.',
        'மக்கள் உடனடி ஆபத்தில் இருந்தால், இந்தப் படிவத்திற்குப் பதிலாக SOS ஐப் பயன்படுத்தவும்.',
        'මිනිසුන් ක්ෂණික අනතුරේ සිටී නම්, මෙම පෝරමය වෙනුවට SOS භාවිතා කරන්න.',
      );

  String get descriptionEyebrow => _pick(
        'DESCRIPTION',
        'விளக்கம்',
        'විස්තරය',
      );

  String get descriptionPlaceholder => _pick(
        'Tell us what you see...',
        'நீங்கள் பார்ப்பதை விவரிக்கவும்...',
        'ඔබ දකින දේ අපට කියන්න...',
      );

  String get addPhotosOptionalTitle => _pick(
        'Add photos (optional)',
        'புகைப்படங்களைச் சேர்க்கவும் (விருப்பம்)',
        'ඡායාරූප එක් කරන්න (විකල්පයි)',
      );

  String get cantTakeOneSkipSubtitle => _pick(
        'Can\'t take one? You can skip.',
        'எடுக்க முடியவில்லையா? தவிர்க்கலாம்.',
        'ගැනීමට නොහැකිද? ඔබට මඟ හැරිය හැක.',
      );

  String get incidentPhotoCameraTitle => _pick(
        'Incident photo',
        'சம்பவப் புகைப்படம்',
        'සිදුවීම් ඡායාරූපය',
      );

  String get incidentPhotoAttachedTitle => _pick(
        'Photo attached',
        'புகைப்படம் இணைக்கப்பட்டது',
        'ඡායාරූපය අමුණා ඇත',
      );

  String get incidentOfflineDurableNote => _pick(
        'No internet? We save it on your phone as Pending sync.',
        'இணையம் இல்லையா? உங்கள் தொலைபேசியில் ஒத்திசைவு நிலுவையில் என சேமிக்கிறோம்.',
        'අන්තර්ජාලය නැද්ද? ඔබේ දුරකථනයේ පොරොත්තු සමමුහුර්ත කිරීම ලෙස සුරකිමු.',
      );

  String get incidentOfflineMemoryOnlyNote => _pick(
        'Offline: reports cannot be sent without internet and are not saved permanently on this device.',
        'ஆஃப்லைன்: இணையம் இல்லாமல் புகாரை அனுப்ப முடியாது; இந்தச் சாதனத்தில் நிரந்தரமாகச் சேமிக்கப்படாது.',
        'නොබැඳි: අන්තර්ජාලය නොමැතිව වාර්තා යැවිය නොහැකි අතර මෙම උපාංගයේ ස්ථිරව සුරැකෙන්නේ නැත.',
      );

  String get incidentSubmitReportButton => _pick(
        'Submit report',
        'புகாரைச் சமர்ப்பி',
        'වාර්තාව ඉදිරිපත් කරන්න',
      );

  String incidentStillNeededPrefix(String missingList) => _pick(
        'Still needed: $missingList',
        'இன்னும் தேவை: $missingList',
        'තවමත් අවශ්‍යයි: $missingList',
      );

  String get missingFieldType => _pick('type', 'வகை', 'වර්ගය');
  String get missingFieldLocation => _pick('location', 'இடம்', 'ස්ථානය');
  String get missingFieldSeverity => _pick('severity', 'தீவிரம்', 'බරපතලකම');
  String get missingFieldDescription => _pick('description', 'விளக்கம்', 'විස්තරය');

  String get incidentServiceUnavailableError => _pick(
        'Incident reporting service is currently unavailable.',
        'சம்பவ அறிக்கை சேவை இப்போது கிடைக்கவில்லை.',
        'සිදුවීම් වාර්තා කිරීමේ සේවාව දැනට ලබාගත නොහැක.',
      );

  String get incidentCameraPermissionDeniedError => _pick(
        'Camera permission denied. Allow camera access or skip the photo.',
        'கேமரா அனுமதி மறுக்கப்பட்டது. கேமராவை அனுமதிக்கவும் அல்லது புகைப்படத்தைத் தவிர்க்கவும்.',
        'කැමරා අවසරය ප්‍රතික්ෂේප විය. කැමරා ප්‍රවේශය ලබා දෙන්න හෝ ඡායාරූපය මඟ හරින්න.',
      );

  String get incidentPendingSyncTitle => _pick(
        'Saved locally · Pending sync',
        'உள்ளூரில் சேமிக்கப்பட்டது · ஒத்திசைவு நிலுவையில்',
        'දේශීයව සුරැකුණි · සමමුහුර්ත කිරීම පොරොත්තුයි',
      );

  String incidentPendingSyncBody(String localId) => _pick(
        'Report $localId is queued on this phone and has not been acknowledged by the server yet. Retry when online.',
        'புகார் $localId இந்தத் தொலைபேசியில் வரிசையில் உள்ளது; சேவையகம் இன்னும் உறுதிப்படுத்தவில்லை. இணையம் வந்ததும் மீண்டும் முயற்சிக்கவும்.',
        'වාර්තාව $localId මෙම දුරකථනයේ පෝලිම්ගත කර ඇති අතර සේවාදායකයෙන් තවමත් තහවුරු කර නොමැත. අන්තර්ජාලය ඇති විට නැවත උත්සාහ කරන්න.',
      );

  String get retrySyncButton => _pick(
        'Retry sync',
        'மீண்டும் ஒத்திசை',
        'නැවත සමමුහුර්ත කරන්න',
      );

  String get reportSentTitle => _pick(
        'Report sent',
        'புகார் அனுப்பப்பட்டது',
        'වාර්තාව යවන ලදී',
      );

  String reportReferenceSubtitle(String ref) => _pick(
        'Reference $ref',
        'குறிப்பு $ref',
        'යොමුව $ref',
      );

  String get reportSentAdminReviewBody => _pick(
        'An admin will review it. You will get a notification.',
        'நிர்வாகி இதை மதிப்பாய்வு செய்வார். உங்களுக்கு அறிவிப்பு வரும்.',
        'පරිපාලකයෙකු එය සමාලෝචනය කරනු ඇත. ඔබට දැනුම්දීමක් ලැබෙනු ඇත.',
      );

  String get reportSentAcknowledgedBody => _pick(
        'The server received your ground report.',
        'சேவையகம் உங்கள் கள அறிக்கையைப் பெற்றுக்கொண்டது.',
        'සේවාදායකය ඔබගේ බිම් වාර්තාව ලබා ගත්තේය.',
      );

  String get referenceFieldLabel => _pick('Reference', 'குறிப்பு', 'යොමුව');
  String get typeFieldLabel => _pick('Type', 'வகை', 'වර්ගය');
  String get severityFieldLabel => _pick('Severity', 'தீவிரம்', 'බරපතලකම');

  String get statusSentUnderReview => _pick(
        'Sent · under review',
        'அனுப்பப்பட்டது · மதிப்பாய்வில்',
        'යවන ලදී · සමාලෝචනය යටතේ',
      );

  String get statusAcknowledged => _pick(
        'Sent · received',
        'அனுப்பப்பட்டது · பெறப்பட்டது',
        'යවන ලදී · ලැබුණි',
      );

  String get reportAnotherLink => _pick(
        'Report another',
        'மற்றொன்றைப் புகாரளி',
        'තවත් එකක් වාර්තා කරන්න',
      );

  String get mapUrgentBadge => _pick('Urgent', 'அவசரம்', 'හදිසි');

  // Screens 38–39: Live Map
  String get liveMapTitle => _pick(
        'Live map',
        'நேரலை வரைபடம்',
        'සජීවී සිතියම',
      );

  String mapUpdatedAtLabel(String timeText) => _pick(
        'Updated $timeText',
        'புதுப்பிப்பு $timeText',
        'යාවත්කාලීන කළේ $timeText',
      );

  String get mapCachedWarningLabel => _pick(
        'Offline · showing cached map data (may be outdated)',
        'ஆஃப்லைன் · சேமித்த வரைபடத் தரவு (பழையதாக இருக்கலாம்)',
        'නොබැඳි · හැඹිලිගත සිතියම් දත්ත (යල්පැන තිබිය හැක)',
      );

  String get mapOfflineUnavailableLabel => _pick(
        'Offline · live map data unavailable',
        'ஆஃப்லைன் · நேரலை வரைபடத் தரவு கிடைக்கவில்லை',
        'නොබැඳි · සජීවී සිතියම් දත්ත නොමැත',
      );

  String mapFilterAll(int count) => _pick('All $count', 'அனைத்தும் $count', 'සියල්ල $count');
  String mapFilterDonations(int count) =>
      _pick('Donations $count', 'நன்கொடைகள் $count', 'පරිත්‍යාග $count');
  String mapFilterHubs(int count) =>
      _pick('Hubs $count', 'மையங்கள் $count', 'මධ්‍යස්ථාන $count');
  String mapFilterIncidents(int count) =>
      _pick('Incidents $count', 'சம்பவங்கள் $count', 'සිදුවීම් $count');

  String get legendYou => _pick('You', 'நீங்கள்', 'ඔබ');
  String get legendDonationApprox =>
      _pick('Donation (approx. area)', 'நன்கொடை (தோராய இடம்)', 'පරිත්‍යාගය (ආසන්න ප්‍රදේශය)');
  String get legendHub => _pick('Hub', 'மையம்', 'මධ්‍යස්ථානය');
  String get legendIncident => _pick('Incident', 'சம்பவம்', 'සිදුවීම');

  String mapNearbyHeading(int count) => _pick(
        'NEARBY · $count',
        'அருகில் · $count',
        'ආසන්නයේ · $count',
      );

  String get mapViewDetailsButton => _pick(
        'View details',
        'விவரங்களைப் பார்',
        'විස්තර බලන්න',
      );

  String get mapNoNearbyItems => _pick(
        'No nearby items match this filter.',
        'இந்த வடிகட்டிக்கு அருகிலுள்ள உருப்படிகள் இல்லை.',
        'මෙම පෙරහනට ගැලපෙන ආසන්න අයිතම නොමැත.',
      );

  String get mapVerifiedIncidentBadge => _pick(
        'Verified incident',
        'உறுதிப்படுத்தப்பட்ட சம்பவம்',
        'තහවුරු කළ සිදුවීම',
      );

  String get mapUnverifiedIncidentBadge => _pick(
        'Unverified report',
        'உறுதிப்படுத்தப்படாத புகார்',
        'තහවුරු නොකළ වාර්තාව',
      );

  String get mapSimulatedBanner => _pick(
        'DEV PREVIEW · Simulated map fixtures (not live disaster conditions)',
        'DEV PREVIEW · மாதிரி வரைபடத் தரவு',
        'DEV PREVIEW · අනුකරණය කළ සිතියම් දත්ත',
      );

  String get mapHubDetailsUnavailable => _pick(
        'Hub details service is not connected yet.',
        'மைய விவர சேவை இன்னும் இணைக்கப்படவில்லை.',
        'මධ්‍යස්ථාන විස්තර සේවාව තවම සම්බන්ධ කර නොමැත.',
      );

  String get mapIncidentDetailsUnavailable => _pick(
        'Incident details service is not connected yet.',
        'சம்பவ விவர சேவை இன்னும் இணைக்கப்படவில்லை.',
        'සිදුවීම් විස්තර සේවාව තවම සම්බන්ධ කර නොමැත.',
      );

  // Screens 40–49: Offline Map, My Tasks, Profile, Switch Mode, Notifications
  String get mapNotDownloadedHeading => _pick(
        'MAP NOT DOWNLOADED',
        'வரைபடம் பதிவிறக்கப்படவில்லை',
        'සිතියම බාගත කර නොමැත',
      );

  String get mapNotDownloadedBody => _pick(
        'You are offline. Nearby items are listed below. Your GPS may still work when location services are available.',
        'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். அருகிலுள்ள உருப்படிகள் கீழே உள்ளன. இருப்பிடச் சேவை இருந்தால் GPS இயங்கலாம்.',
        'ඔබ නොබැඳිය. ආසන්න අයිතම පහත දක්වා ඇත. ස්ථාන සේවා තිබේ නම් GPS තවමත් ක්‍රියා කළ හැක.',
      );

  String mapDownloadRegionAction(String region, String? sizeLabel) =>
      sizeLabel != null && sizeLabel.isNotEmpty
          ? _pick(
              'Download $region map · $sizeLabel',
              '$region வரைபடத்தைப் பதிவிறக்கு · $sizeLabel',
              '$region සිතියම බාගන්න · $sizeLabel',
            )
          : _pick(
              'Download $region map',
              '$region வரைபடத்தைப் பதிவிறக்கு',
              '$region සිතියම බාගන්න',
            );

  String get mapDownloadRequiresInternet => _pick(
        'Internet connection is required to download offline maps.',
        'ஆஃப்லைன் வரைபடங்களைப் பதிவிறக்க இணைய இணைப்பு தேவை.',
        'නොබැඳි සිතියම් බාගත කිරීමට අන්තර්ජාල සම්බන්ධතාව අවශ්‍ය වේ.',
      );

  String get mapOfflineNearbySavedHeading => _pick(
        'NEARBY · SAVED LIST',
        'அருகில் · சேமித்த பட்டியல்',
        'ආසන්නයේ · සුරැකි ලැයිස්තුව',
      );

  String get mapOfflineNoSavedItems => _pick(
        'No saved locations available offline.',
        'ஆஃப்லைனில் சேமித்த இடங்கள் இல்லை.',
        'නොබැඳිව සුරැකි ස්ථාන නොමැත.',
      );

  String get myTasksTitle => _pick(
        'My Tasks',
        'எனது பணிகள்',
        'මගේ කාර්යයන්',
      );

  String myTasksSummary(int inProgress, int syncing) => syncing > 0
      ? _pick(
          '$inProgress in progress · $syncing syncing',
          '$inProgress செயலில் · $syncing ஒத்திசைவு',
          '$inProgress ක්‍රියාත්මකයි · $syncing සමමුහුර්ත වෙමින්',
        )
      : _pick(
          '$inProgress in progress',
          '$inProgress செயலில்',
          '$inProgress ක්‍රියාත්මකයි',
        );

  String get myTasksNothingCancelled => _pick(
        'Nothing cancelled',
        'ரத்து செய்யப்பட்டவை இல்லை',
        'අවලංගු කළ කිසිවක් නැත',
      );

  String myTasksTabActive(int count) =>
      _pick('Active ($count)', 'செயலில் ($count)', 'සක්‍රීය ($count)');
  String myTasksTabCompleted(int count) =>
      _pick('Completed ($count)', 'முடிந்தது ($count)', 'සම්පූර්ණ ($count)');
  String myTasksTabCancelled(int count) =>
      _pick('Cancelled ($count)', 'ரத்து ($count)', 'අවලංගු ($count)');

  String get taskStatusAccepted => _pick('Accepted', 'ஏற்கப்பட்டது', 'පිළිගත්තා');
  String get taskStatusArrivedPickup =>
      _pick('Arrived at pickup', 'எடுக்கும் இடத்தில்', 'ලබාගැනීමේ ස්ථානයට පැමිණියා');
  String get taskStatusCollected => _pick('Collected', 'சேகரிக்கப்பட்டது', 'එකතු කළා');
  String get taskStatusOnTheWay => _pick('On the way', 'வழியில்', 'මගෙහි');
  String get taskStatusArrived => _pick('Arrived', 'வந்துவிட்டது', 'පැමිණියා');
  String get taskStatusSavedSyncing =>
      _pick('Saved · syncing', 'சேமிக்கப்பட்டது · ஒத்திசைவு', 'සුරැකුණි · සමමුහුර්ත වෙමින්');
  String get taskStatusPendingSync =>
      _pick('Pending sync', 'ஒத்திசைவு நிலுவை', 'සමමුහුර්ත කිරීම පොරොත්තුයි');

  String get continuePickupButton =>
      _pick('Continue pickup', 'எடுத்தலைத் தொடர்', 'ලබාගැනීම දිගටම කරන්න');
  String get continueVerificationButton =>
      _pick('Continue verification', 'சரிபார்ப்பைத் தொடர்', 'තහවුරු කිරීම දිගටම කරන්න');
  String get continueDeliveryButton =>
      _pick('Continue delivery', 'வழங்கலைத் தொடர்', 'භාරදීම දිගටම කරන්න');
  String get continueHandoverButton =>
      _pick('Continue handover', 'ஒப்படைப்பைத் தொடர்', 'භාරදීම දිගටම කරන්න');

  String get savedOnPhoneSyncBody => _pick(
        'Handover saved on your phone. It stays here until the server confirms it.',
        'ஒப்படைப்பு உங்கள் தொலைபேசியில் சேமிக்கப்பட்டது. சேவையகம் உறுதிப்படுத்தும் வரை இங்கே இருக்கும்.',
        'භාරදීම ඔබේ දුරකථනයේ සුරැකුණි. සේවාදායකය තහවුරු කරන තෙක් මෙහි පවතී.',
      );

  String get myIncidentReportsTitle => _pick(
        'My incident reports',
        'எனது சம்பவ அறிக்கைகள்',
        'මගේ සිදුවීම් වාර්තා',
      );

  String myIncidentReportsCounts(int sentCount, int pendingCount) => _pick(
        '$sentCount sent · $pendingCount pending sync',
        '$sentCount அனுப்பப்பட்டது · $pendingCount நிலுவையில்',
        '$sentCount යවන ලදී · $pendingCount පොරොත්තුයි',
      );

  String get incidentHistoryUnavailableNotice => _pick(
        'Incident report history service is not connected yet.',
        'சம்பவ அறிக்கை வரலாறு சேவை இன்னும் இணைக்கப்படவில்லை.',
        'සිදුවීම් වාර්තා ඉතිහාස සේවාව තවම සම්බන්ධ කර නොමැත.',
      );

  String get noActiveTasksTitle => _pick(
        'No active tasks',
        'செயலில் பணிகள் இல்லை',
        'සක්‍රීය කාර්යයන් නොමැත',
      );

  String get noCompletedTasksTitle => _pick(
        'No completed tasks yet',
        'முடிந்த பணிகள் இன்னும் இல்லை',
        'තවමත් සම්පූර්ණ කළ කාර්යයන් නොමැත',
      );

  String get noCancelledTasksTitle => _pick(
        'No cancelled tasks',
        'ரத்து செய்யப்பட்ட பணிகள் இல்லை',
        'අවලංගු කළ කාර්යයන් නොමැත',
      );

  String get noCancelledTasksBody => _pick(
        'Tasks cancelled by an admin will show here with the reason.',
        'நிர்வாகியால் ரத்து செய்யப்பட்ட பணிகள் காரணத்துடன் இங்கே தோன்றும்.',
        'පරිපාලකයෙකු විසින් අවලංගු කළ කාර්යයන් හේතුව සමඟ මෙහි දිස්වනු ඇත.',
      );

  String get findNewTasksButton => _pick(
        'Find new tasks',
        'புதிய பணிகளைக் கண்டறி',
        'නව කාර්යයන් සොයන්න',
      );

  // Screens 43–45: Profile & Mode Switching
  String get profileTitle => _pick('Profile', 'சுயவிவரம்', 'පැතිකඩ');
  String volunteerSinceLabel(String dateText) => _pick(
        'Volunteer since $dateText',
        'தன்னார்வலர் முதல் $dateText',
        'ස්වේච්ඡා සේවකයෙකි $dateText සිට',
      );
  String get statsCompletedLabel =>
      _pick('Completed', 'முடிந்தது', 'සම්පූර්ණ');
  String get statsActiveLabel => _pick('Active', 'செயலில்', 'සක්‍රීය');
  String get statsVolunteeredLabel =>
      _pick('Volunteered', 'சேவை நேரம்', 'සේවා කාලය');
  String get statsUnavailableLabel => _pick('N/A', 'இல்லை', 'නොමැත');

  String get profilePersonalInfoTitle =>
      _pick('Personal information', 'தனிப்பட்ட தகவல்', 'පුද්ගලික තොරතුරු');
  String get profilePersonalInfoSubtitle => _pick(
        'Name and NIC locked after verification',
        'சரிபார்ப்பிற்குப் பின் பெயர் & NIC பூட்டப்பட்டது',
        'තහවුරු කිරීමෙන් පසු නම සහ NIC අගුළු දමා ඇත',
      );
  String get profileEmergencyContactsTitle =>
      _pick('Emergency contacts', 'அவசர தொடர்புகள்', 'හදිසි සම්බන්ධතා');
  String profileContactsCount(int count) => _pick(
        '$count added',
        '$count சேர்க்கப்பட்டது',
        '$count ක් එක් කළා',
      );
  String get profileSkillsTitle => _pick(
        'Skills & availability',
        'திறன்கள் & கிடைக்கும் நேரம்',
        'කුසලතා සහ ලබා ගත හැකි බව',
      );
  String get profileDigitalIdTitle => _pick(
        'Digital volunteer ID',
        'டிஜிட்டல் தன்னார்வலர் அடையாளம்',
        'ඩිජිටල් ස්වේච්ඡා හැඳුනුම්පත',
      );
  String profileDigitalIdActive(String volunteerId) => _pick(
        'Active · $volunteerId',
        'செயலில் · $volunteerId',
        'සක්‍රීය · $volunteerId',
      );
  String get profileLanguageTitle =>
      _pick('Language', 'மொழி', 'භාෂාව');
  String get switchToUserModeTitle => _pick(
        'Switch to User mode',
        'பயனர் பயன்முறைக்கு மாறு',
        'පරිශීලක ප්‍රකාරයට මාරු වන්න',
      );

  String get switchModeConfirmTitle => _pick(
        'Switch to User mode?',
        'பயனர் பயன்முறைக்கு மாறவா?',
        'පරිශීලක ප්‍රකාරයට මාරු වන්නද?',
      );
  String get switchModeConfirmBody => _pick(
        'You will go offline as a volunteer and stop getting task alerts. You can switch back anytime.',
        'நீங்கள் தன்னார்வலராக ஆஃப்லைனுக்குச் செல்வீர்கள்; பணி அறிவிப்புகள் வராது. எப்போது வேண்டுமானாலும் திரும்பலாம்.',
        'ඔබ ස්වේච්ඡා සේවකයෙකු ලෙස නොබැඳි වී කාර්ය ඇඟවීම් නවතනු ඇත. ඕනෑම වේලාවක ආපසු මාරු විය හැක.',
      );
  String get switchToUserButton => _pick(
        'Switch to User',
        'பயனருக்கு மாறு',
        'පරිශීලක වෙත මාරු වන්න',
      );
  String get stayAsVolunteerButton => _pick(
        'Stay as volunteer',
        'தன்னார்வலராகத் தொடர்',
        'ස්වේච්ඡා සේවකයෙකු ලෙස රැඳෙන්න',
      );
  String get cantSwitchRightNowTitle => _pick(
        'Can\'t switch right now',
        'இப்போது மாற முடியாது',
        'දැන් මාරු විය නොහැක',
      );
  String cantSwitchActiveTasksBody(int count, String taskRefs) => _pick(
        'You have $count active tasks ($taskRefs). Finish or hand them over first.',
        'உங்களிடம் $count செயலில் பணிகள் உள்ளன ($taskRefs). முதலில் அவற்றை முடிக்கவும் அல்லது ஒப்படைக்கவும்.',
        'ඔබට සක්‍රීය කාර්යයන් $count ක් ඇත ($taskRefs). පළමුව ඒවා අවසන් කරන්න හෝ භාර දෙන්න.',
      );
  String get goToMyTasksButton => _pick(
        'Go to My Tasks',
        'எனது பணிகளுக்குச் செல்',
        'මගේ කාර්යයන් වෙත යන්න',
      );
  String get modeSwitchServiceUnavailableError => _pick(
        'Cannot verify active tasks right now. Try again when connected.',
        'செயலில் உள்ள பணிகளை இப்போது சரிபார்க்க முடியவில்லை. இணைப்பில் இருக்கும்போது மீண்டும் முயற்சிக்கவும்.',
        'දැනට සක්‍රීය කාර්යයන් තහවුරු කළ නොහැක. සම්බන්ධ වූ විට නැවත උත්සාහ කරන්න.',
      );

  // Screens 46–49: Notifications
  String get notificationsTitle =>
      _pick('Notifications', 'அறிவிப்புகள்', 'දැනුම්දීම්');
  String get notificationsAllTab => _pick('All', 'அனைத்தும்', 'සියල්ල');
  String notificationsUnreadTab(int count) =>
      _pick('Unread ($count)', 'படிக்காதவை ($count)', 'නොකියවූ ($count)');
  String get notificationsCatAll => _pick('All', 'அனைத்தும்', 'සියල්ල');
  String get notificationsCatTasks => _pick('Tasks', 'பணிகள்', 'කාර්යයන්');
  String get notificationsCatAlerts => _pick('Alerts', 'எச்சரிக்கைகள்', 'ඇඟවීම්');
  String get notificationsCatSystem => _pick('System', 'அமைப்பு', 'පද්ධතිය');
  String notificationsUnreadCount(int count) => _pick(
        '$count unread',
        '$count படிக்காதவை',
        '$count නොකියවූ',
      );
  String get markAllAsReadAction => _pick(
        'Mark all as read',
        'அனைத்தையும் படித்ததாகக் குறி',
        'සියල්ල කියවූ ලෙස සලකුණු කරන්න',
      );
  String get disasterAlertEyebrow => _pick(
        'DISASTER ALERT',
        'பேரிடர் எச்சரிக்கை',
        'ආපදා ඇඟවීම',
      );
  String get viewAffectedAreaAction => _pick(
        'View affected area',
        'பாதிக்கப்பட்ட பகுதியைப் பார்',
        'බලපෑමට ලක්වූ ප්‍රදේශය බලන්න',
      );
  String get itsNotMeAction => _pick(
        'It\'s not me',
        'இது நான் அல்ல',
        'ඒ මම නොවේ',
      );
  String get profileNameField => _pick('Name', 'பெயர்', 'නම');
  String get profilePhoneField => _pick('Phone', 'தொலைபேசி', 'දුරකථනය');
  String get profileIdField => _pick('ID number', 'அடையாள எண்', 'හැඳුනුම්පත් අංකය');
  String get taskUnavailableNotice => _pick(
        'This task is no longer available.',
        'இந்தப் பணி இனி கிடைக்காது.',
        'මෙම කාර්යය තවදුරටත් නොමැත.',
      );
  String get notificationsSavedOnPhone => _pick(
        'Saved on this phone',
        'இந்தத் தொலைபேசியில் சேமிக்கப்பட்டது',
        'මෙම දුරකථනයේ සුරැකුණි',
      );
  String get notificationsInMemoryOffline => _pick(
        'Offline · showing cached notifications in memory',
        'ஆஃப்லைன் · நினைவகத்தில் உள்ள அறிவிப்புகள்',
        'නොබැඳි · මතකයේ ඇති දැනුම්දීම්',
      );
  String notificationsOfflineBanner(String? timeText) => timeText != null
      ? _pick(
          'You are offline. Showing saved notifications. Last updated $timeText.',
          'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். சேமித்த அறிவிப்புகள் காட்டப்படுகின்றன. கடைசி புதுப்பிப்பு $timeText.',
          'ඔබ නොබැඳිය. සුරැකි දැනුම්දීම් පෙන්වයි. අවසන් යාවත්කාලීනය $timeText.',
        )
      : _pick(
          'You are offline. New updates may not be available.',
          'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். புதிய புதுப்பிப்புகள் கிடைக்காமல் போகலாம்.',
          'ඔබ නොබැඳිය. නව යාවත්කාලීන ලබා ගත නොහැකි විය හැක.',
        );
  String get allCaughtUpTitle => _pick(
        'You\'re all caught up',
        'அனைத்தும் பார்த்துவிட்டீர்கள்',
        'ඔබ සියල්ල කියවා ඇත',
      );
  String get allCaughtUpSubtitle => _pick(
        'New tasks and alerts will show here.',
        'புதிய பணிகள் மற்றும் எச்சரிக்கைகள் இங்கே தோன்றும்.',
        'නව කාර්යයන් සහ ඇඟවීම් මෙහි දිස්වනු ඇත.',
      );
}
