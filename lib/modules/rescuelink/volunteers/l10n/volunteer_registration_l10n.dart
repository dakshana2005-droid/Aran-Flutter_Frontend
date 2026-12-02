import 'package:flutter/material.dart';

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
  String get contactNumberPlaceholder => '+94 7X XXX XXXX';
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
        return _pick('e.g. N1234567', 'எ.கா. N1234567', 'උදා. N1234567');
      case VolunteerIdType.drivingLicence:
        return _pick('e.g. B1234567', 'எ.கா. B1234567', 'උදා. B1234567');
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
          'Enter the passport number exactly as printed',
          'கடவுச்சீட்டில் உள்ளவாறு இலக்கத்தை உள்ளிடவும்',
          'ගමන් බලපත්‍රයේ මුද්‍රිත අංකය ඇතුළත් කරන්න',
        );
      case VolunteerIdType.drivingLicence:
        return _pick(
          'Enter your driving licence number',
          'உங்கள் சாரதி அனுமதிப்பத்திர இலக்கத்தை உள்ளிடவும்',
          'ඔබේ රියදුරු බලපත්‍ර අංකය ඇතුළත් කරන්න',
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
      case VolunteerIdType.drivingLicence:
        return _pick(
          'Please enter a valid document number',
          'தயவுசெய்து ஆவண இலக்கத்தை உள்ளிடவும்',
          'කරුණාකර වලංගු ලේඛන අංකයක් ඇතුළත් කරන්න',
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
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '${local.day} $monthName ${local.year} · $hour12:$minute $period';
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

  String get onlineAvailabilityBanner => _pick(
        "You're online",
        'நீங்கள் ஆன்லைனில் உள்ளீர்கள்',
        'ඔබ සබැඳිව ඇත',
      );

  String onlineForDurationText(Duration duration) {
    final totalMinutes = duration.inMinutes.clamp(0, 100000);
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    final formatted = hours > 0 ? '${hours}h ${mins}m' : '${mins}m';
    return _pick(
      'Online for $formatted',
      '$formatted நேரம் ஆன்லைனில்',
      '$formatted ක් සබැඳිව',
    );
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
}
