import 'package:flutter/material.dart';

import '../modules/rescuelink/home/repositories/rescue_profile_repository.dart';

/// Full-page localization class for RescueLink LK supporting English, Tamil, and Sinhala.
class RescueLinkLocalizations {
  final String language;

  const RescueLinkLocalizations(this.language);

  static RescueLinkLocalizations current = RescueLinkLocalizations(
    RescueProfileRepository.instance.currentProfile.preferredLanguage,
  );

  static RescueLinkLocalizations of([BuildContext? context]) {
    final preferred =
        RescueProfileRepository.instance.currentProfile.preferredLanguage;
    return RescueLinkLocalizations.fromLanguage(preferred);
  }

  factory RescueLinkLocalizations.fromLanguage(String language) {
    final lang = language.trim().toLowerCase();
    if (lang.contains('tamil') || lang.contains('தமிழ்') || lang == 'ta') {
      return const RescueLinkLocalizations('Tamil');
    }
    if (lang.contains('sinhala') || lang.contains('සිංහල') || lang == 'si') {
      return const RescueLinkLocalizations('Sinhala');
    }
    return const RescueLinkLocalizations('English');
  }

  bool get isTamil => language == 'Tamil';
  bool get isSinhala => language == 'Sinhala';
  bool get isEnglish => !isTamil && !isSinhala;

  /// Locale-appropriate font fallbacks for crisp Tamil and Sinhala glyph rendering.
  List<String>? get fontFamilyFallback {
    if (isTamil) {
      return const [
        'NearFixNotoTamil',
        'Noto Sans Tamil',
        'Latha',
        'Nirmala UI',
      ];
    }
    if (isSinhala) {
      return const ['Noto Sans Sinhala', 'Iskoola Pota', 'Nirmala UI'];
    }
    return null;
  }

  /// Applies normal letter spacing and localized font fallbacks for Tamil/Sinhala
  /// while preserving exact English typography.
  TextStyle applyLocalizedStyle(
    TextStyle style, {
    double? englishLetterSpacing,
  }) {
    final fallback = fontFamilyFallback;
    return style.copyWith(
      letterSpacing: isEnglish
          ? (englishLetterSpacing ?? style.letterSpacing)
          : 0.0,
      fontFamilyFallback: fallback != null
          ? [...fallback, ...?style.fontFamilyFallback]
          : style.fontFamilyFallback,
    );
  }

  // ==========================================================================
  // COMMON STRINGS
  // ==========================================================================

  String get brandTitle => 'RescueLink';
  String get brandSuffix => 'LK';

  String get notProvided =>
      isTamil ? 'வழங்கப்படவில்லை' : (isSinhala ? 'ලබා දී නැත' : 'Not provided');

  String get notAdded => isTamil
      ? 'சேர்க்கப்படவில்லை'
      : (isSinhala ? 'ඇතුළත් කර නැත' : 'Not added');

  String get notIssued => isTamil
      ? 'வழங்கப்படவில்லை'
      : (isSinhala ? 'නිකුත් කර නැත' : 'Not issued');

  String get ok => isTamil ? 'சரி' : (isSinhala ? 'හරි' : 'OK');

  String get back => isTamil ? 'பின்செல்' : (isSinhala ? 'ආපසු' : 'Back');

  String get save => isTamil ? 'சேமி' : (isSinhala ? 'සුරකින්න' : 'Save');

  String get cancel =>
      isTamil ? 'ரத்துசெய்' : (isSinhala ? 'අවලංගු කරන්න' : 'Cancel');

  String get attached =>
      isTamil ? 'இணைக்கப்பட்டது' : (isSinhala ? 'අමුණා ඇත' : 'Attached');

  String get noPhotoAttached => isTamil
      ? 'புகைப்படம் இணைக்கப்படவில்லை'
      : (isSinhala ? 'ඡායාරූපයක් අමුණා නැත' : 'No photo attached');

  String get photo =>
      isTamil ? 'புகைப்படம்' : (isSinhala ? 'ඡායාරූපය' : 'Photo');

  // ==========================================================================
  // BOTTOM NAVIGATION
  // ==========================================================================

  String get navHome =>
      isTamil ? 'முகப்பு' : (isSinhala ? 'මුල් පිටුව' : 'Home');

  String get navMyRequests => isTamil
      ? 'எனது கோரிக்கைகள்'
      : (isSinhala ? 'මගේ ඉල්ලීම්' : 'My Requests');

  String get navProfile =>
      isTamil ? 'சுயவிவரம்' : (isSinhala ? 'පැතිකඩ' : 'Profile');

  // ==========================================================================
  // HOME SCREEN
  // ==========================================================================

  String get homeGreetingHeading => isTamil
      ? 'வணக்கம்! என்ன உதவி வேண்டும்?'
      : (isSinhala
            ? 'ආයුබෝවන්! අපි ඔබට කෙසේ උදව් කරමුද?'
            : 'Hello! How Can We Help?');

  String get emergencyAssistance => isTamil
      ? 'அவசர உதவி'
      : (isSinhala ? 'හදිසි ආධාර' : 'Emergency Assistance');

  String get atYourFingertips => isTamil
      ? 'உங்கள் விரல் நுனியில்'
      : (isSinhala ? 'ඔබගේ ඇඟිලි තුඩුවලට' : 'At Your Fingertips');

  String get homeSubtitle => isTamil
      ? 'இலங்கை முழுவதிலும் அவசர காலங்களில் சமூகங்களை இணைக்கிறது.'
      : (isSinhala
            ? 'ශ්‍රී ලංකාව පුරා හදිසි අවස්ථාවලදී ප්‍රජාවන් සම්බන්ධ කිරීම.'
            : 'Connecting communities during emergencies across Sri Lanka.');

  String get stayAlertStayPrepared => isTamil
      ? 'விழிப்புடன் இருங்கள்,\nதயாராக இருங்கள்'
      : (isSinhala
            ? 'අවධානයෙන් සිටින්න,\nසූදානම්ව සිටින්න'
            : 'Stay Alert,\nStay Prepared');

  String get stayInformedStaySafe => stayAlertStayPrepared;

  String get severeFloodWarning => isTamil
      ? 'கடுமையான வெள்ள அபாய எச்சரிக்கை'
      : (isSinhala ? 'දැඩි ගංවතුර අනතුරු ඇඟවීම' : 'Severe Flood Warning');

  String get floodWarningDesc => isTamil
      ? 'மேல் மற்றும் சப்ரகமுவ மாகாணங்கள் தீவிர எச்சரிக்கையில். உடனடியாக உயரமான இடங்களுக்குச் செல்லவும்.'
      : (isSinhala
            ? 'බස්නාහිර සහ සබරගමුව පළාත් දැඩි අවධානයෙන්. වහාම උස් ස්ථාන කරා යන්න.'
            : 'Western & Sabaragamuwa provinces on high alert. Seek higher ground immediately.');

  String get emergencyHotline => isTamil
      ? 'அவசர தொலைபேசி: 117'
      : (isSinhala ? 'හදිසි ඇමතුම් අංකය: 117' : 'Emergency Hotline: 117');

  String get requestHelpCardTitle =>
      isTamil ? 'உதவி கோருக' : (isSinhala ? 'උදව් ඉල්ලන්න' : 'Request\nHelp');

  String get requestHelpCardDesc => isTamil
      ? 'உங்கள் உதவித் தேவையைப் பதிவு செய்யுங்கள்.'
      : (isSinhala
            ? 'ඔබේ අවශ්‍යතාව දන්වා සහාය ලබාගන්න.'
            : 'Report your need and get support.');

  String get disasterUpdatesCardTitle => isTamil
      ? 'பேரிடர் தகவல்கள்'
      : (isSinhala ? 'ආපදා යාවත්කාලීන' : 'Disaster\nUpdates');

  String get disasterUpdatesCardDesc => isTamil
      ? 'சமீபத்திய பேரிடர் எச்சரிக்கைகள்.'
      : (isSinhala
            ? 'නවතම අනතුරු ඇඟවීම් සහ නිල තොරතුරු.'
            : 'Latest alerts and official information.');

  String get findSheltersCardTitle => isTamil
      ? 'தங்குமிடங்கள்'
      : (isSinhala ? 'ආරක්ෂිත ස්ථාන' : 'Find\nShelters');

  String get findSheltersCardDesc => isTamil
      ? 'அருகிலுள்ள தங்குமிடங்களைக் கண்டறியுங்கள்.'
      : (isSinhala
            ? 'ඔබ අසල ආරක්ෂිත ස්ථාන සොයන්න.'
            : 'Locate shelter details near you.');

  // ==========================================================================
  // FIND SHELTERS SCREEN
  // ==========================================================================

  String get findSheltersTitle => isTamil
      ? 'தங்குமிடங்களைக் கண்டறிக'
      : (isSinhala ? 'ආරක්ෂිත ස්ථාන සොයන්න' : 'Find Shelters');

  String get findSheltersSubtitle => isTamil
      ? 'உங்களுக்கு அருகிலுள்ள பாதுகாப்பான பகுதிகளைக் கண்டறியவும்.'
      : (isSinhala
            ? 'ඔබට ආසන්න ක්‍රියාකාරී ආරක්ෂිත ස්ථාන සොයන්න.'
            : 'Locate active safe zones near you.');

  String get shelterSearchPlaceholder => isTamil
      ? 'இடம் அல்லது தங்குமிடப் பெயரைத் தேடுக'
      : (isSinhala
            ? 'ස්ථානය හෝ ආරක්ෂිත ස්ථානයේ නම අනුව සොයන්න'
            : 'Search by location or shelter name');

  String shelterLocationsHeading(int count) => isTamil
      ? 'தங்குமிட இடங்கள் ($count)'
      : (isSinhala ? 'ආරක්ෂිත ස්ථාන ($count)' : 'Shelter Locations ($count)');

  String get shelterReferenceDistanceNotice => isTamil
      ? 'யாழ் நகரத்திலிருந்து குறிப்பு தூரங்கள். செயல்பாட்டு நிலை சரிபார்க்கப்படவில்லை.'
      : (isSinhala
            ? 'යාපනය නගරයේ සිට ආසන්න දුර. ක්‍රියාකාරී තත්ත්වය තහවුරු කර නොමැත.'
            : 'Reference distances from Jaffna Town. Operational status unverified.');

  String shelterCategory(String category) {
    final cat = category.trim().toLowerCase();
    if (cat.contains('temporary stay') || cat == 'temporary') {
      return isTamil
          ? 'தற்காலிக தங்குமிடம்'
          : (isSinhala ? 'තාවකාලික නවාතැන' : 'Temporary Stay');
    }
    if (cat.contains('relief center') || cat == 'relief') {
      return isTamil
          ? 'நிவாரண மையம்'
          : (isSinhala ? 'සහන මධ්‍යස්ථානය' : 'Relief Center');
    }
    if (cat.contains('evacuation center') || cat == 'evacuation') {
      return isTamil
          ? 'வெளியேற்ற மையம்'
          : (isSinhala ? 'ඉවත් කිරීමේ මධ්‍යස්ථානය' : 'Evacuation Center');
    }
    return category;
  }

  String shelterDistance(double distanceKm, [String fallback = '']) {
    final d = distanceKm % 1 == 0
        ? distanceKm.toInt().toString()
        : distanceKm.toStringAsFixed(1);
    if (isTamil) return '$d கி.மீ தொலைவில்';
    if (isSinhala) return '$d කි.මී. දුරින්';
    return fallback.isNotEmpty ? fallback : '$d km away';
  }

  String shelterPhotoDescription(String desc, bool isVerified) {
    final d = desc.trim().toLowerCase();
    if (isVerified || d.contains('verified')) {
      return isTamil
          ? 'சரிபார்க்கப்பட்ட இடப் புகைப்படம்'
          : (isSinhala
                ? 'තහවුරු කරන ලද ස්ථාන ඡායාරූපය'
                : 'Verified location photograph');
    }
    if (d.contains('church')) {
      return isTamil
          ? 'பிரதிநிதித்துவ தேவாலய கட்டடப் படம்'
          : (isSinhala
                ? 'නියෝජිත පල්ලි ගොඩනැගිලි ඡායාරූපය'
                : 'Representative church building imagery');
    }
    if (d.contains('college')) {
      return isTamil
          ? 'பிரதிநிதித்துவ கல்லூரி கட்டடப் படம்'
          : (isSinhala
                ? 'නියෝජිත විද්‍යාල ගොඩනැගිලි ඡායාරූපය'
                : 'Representative college building imagery');
    }
    return desc;
  }

  String get closeButton => isTamil ? 'மூடுக' : (isSinhala ? 'වසන්න' : 'Close');

  String get directionsButton =>
      isTamil ? 'வழிகாட்டல்' : (isSinhala ? 'දිශාවන්' : 'Directions');

  String openingDirections(String name) => isTamil
      ? '$name இற்கான வழிகாட்டலைத் திறக்கிறது...'
      : (isSinhala
            ? '$name වෙත දිශාවන් විවෘත වේ...'
            : 'Opening directions to $name...');

  String get shelterLocationsMapTitle => isTamil
      ? 'தங்குமிட வரைபடம்'
      : (isSinhala ? 'ආරක්ෂිත ස්ථාන සිතියම' : 'Shelter Locations Map');

  String get safeZoneMarkerLegend => isTamil
      ? 'பாதுகாப்பு மண்டல அடையாளம்'
      : (isSinhala ? 'ආරක්ෂිත කලාප සලකුණ' : 'Safe Zone Marker');

  String get yourLocationLegend =>
      isTamil ? 'உங்கள் இடம்' : (isSinhala ? 'ඔබගේ ස්ථානය' : 'Your Location');

  String noSheltersFound(String query) => isTamil
      ? '"$query" இற்கு தங்குமிடங்கள் எதுவும் கிடைக்கவில்லை'
      : (isSinhala
            ? '"$query" සඳහා ආරක්ෂිත ස්ථාන හමු නොවීය'
            : 'No shelter locations found for "$query"');

  String get shelterSearchHelpHint => isTamil
      ? '"St. Antony", "Vaddukoddai" அல்லது "Vadamarachchi" எனத் தேடிப் பார்க்கவும்.'
      : (isSinhala
            ? '"St. Antony", "Vaddukoddai", හෝ "Vadamarachchi" සොයා බලන්න.'
            : 'Try searching for "St. Antony", "Vaddukoddai", or "Vadamarachchi".');

  String get safetyGuideCardTitle => isTamil
      ? 'பாதுகாப்பு வழிகாட்டி'
      : (isSinhala ? 'ආරක්ෂිත මාර්ගෝපදේශය' : 'Safety\nGuide');

  String get safetyGuideCardDesc => isTamil
      ? 'பேரிடர் பாதுகாப்பு வழிமுறைகள்.'
      : (isSinhala
            ? 'ආපදා පෙර, අතරතුර සහ පසු උපදෙස්.'
            : 'Learn what to do before, during and after disasters.');

  // ==========================================================================
  // MY REQUESTS SCREEN
  // ==========================================================================

  String get myRequestsTitle => isTamil
      ? 'எனது கோரிக்கைகள்'
      : (isSinhala ? 'මගේ ඉල්ලීම්' : 'My Requests');

  String get myRequestsSubtitle => isTamil
      ? 'நீங்கள் சமர்ப்பித்த அவசர மற்றும் நிவாரண கோரிக்கைகளைக் கண்காணிக்கவும்.'
      : (isSinhala
            ? 'ඔබ ඉදිරිපත් කළ හදිසි සහ සහන ඉල්ලීම් නිරීක්ෂණය කරන්න.'
            : 'Track your submitted emergency and relief requests.');

  String get requestIdLabel =>
      isTamil ? 'கோரிக்கை எண்' : (isSinhala ? 'ඉල්ලීම් අංකය' : 'Request ID');

  String get helpTypeLabel =>
      isTamil ? 'உதவி வகை' : (isSinhala ? 'උපකාර වර්ගය' : 'Help Type');

  String get locationLabel =>
      isTamil ? 'இடம்' : (isSinhala ? 'ස්ථානය' : 'Location');

  String get submittedAtLabel => isTamil
      ? 'சமர்ப்பிக்கப்பட்ட நேரம்'
      : (isSinhala ? 'ඉදිරිපත් කළ වේලාව' : 'Submitted At');

  String get currentStatusLabel => isTamil
      ? 'தற்போதைய நிலை'
      : (isSinhala ? 'වත්මන් තත්ත්වය' : 'Current Status');

  String get requestTrackingTitle => isTamil
      ? 'கோரிக்கை கண்காணிப்பு'
      : (isSinhala ? 'ඉල්ලීම් ප්‍රගතිය' : 'Request Tracking');

  String get statusSubmitted => isTamil
      ? 'கோரிக்கை சமர்ப்பிக்கப்பட்டது'
      : (isSinhala ? 'ඉල්ලීම ඉදිරිපත් කරන ලදී' : 'Request Submitted');

  String get statusNotSent =>
      isTamil ? 'அனுப்பப்படவில்லை' : (isSinhala ? 'යවා නැත' : 'Not sent');

  String get statusSending =>
      isTamil ? 'அனுப்பப்படுகிறது' : (isSinhala ? 'යවමින් පවතී' : 'Sending');

  String get statusReceived =>
      isTamil ? 'பெறப்பட்டது' : (isSinhala ? 'ලැබී ඇත' : 'Received');

  String get statusFailed =>
      isTamil ? 'தோல்வியடைந்தது' : (isSinhala ? 'අසාර්ථක විය' : 'Failed');

  String get statusUnderReview => isTamil
      ? 'பரிசீலனையில் உள்ளது'
      : (isSinhala ? 'සමාලෝචනය වෙමින් පවතී' : 'Under Review');

  String get statusInProgress => isTamil
      ? 'செயல்பாட்டில் உள்ளது'
      : (isSinhala ? 'ක්‍රියාත්මක වෙමින් පවතී' : 'In Progress');

  String get statusCompleted =>
      isTamil ? 'நிறைவடைந்தது' : (isSinhala ? 'සම්පූර්ණයි' : 'Completed');

  String get timelineSubmittedDone => isTamil
      ? 'உங்கள் கோரிக்கை சேவையகத்திற்கு கிடைக்கப்பெற்றது.'
      : (isSinhala
            ? 'ඔබගේ ඉල්ලීම සේවාදායකය වෙත ලැබී ඇත.'
            : 'Your request was received by the server.');

  String get timelineSubmittedPending => isTamil
      ? 'உங்கள் கோரிக்கை விவரங்கள் தயார் — இன்னும் அனுப்பப்படவில்லை.'
      : (isSinhala
            ? 'ඔබගේ ඉල්ලීම් විස්තර සූදානම් — තවමත් යවා නැත.'
            : 'Your request details are ready — not sent yet.');

  String get timelineReviewDone => isTamil
      ? 'பரிசீலனை நிறைவடைந்தது.'
      : (isSinhala ? 'සමාලෝචනය සම්පූර්ණයි.' : 'Review completed.');

  String get timelineReviewPending => isTamil
      ? 'பரிசீலனைக்காக காத்திருக்கிறது.'
      : (isSinhala ? 'සමාලෝචනය බලාපොරොත්තුවෙන්.' : 'Awaiting review.');

  String get timelineProgressDone => isTamil
      ? 'மீட்பு நடவடிக்கைகள் நிறைவடைந்தன.'
      : (isSinhala
            ? 'මුදාගැනීමේ මෙහෙයුම් සම්පූර්ණයි.'
            : 'Rescue operations completed.');

  String get timelineProgressActive => isTamil
      ? 'மீட்புக் குழு அனுப்பி வைக்கப்பட்டுள்ளது.'
      : (isSinhala
            ? 'මුදාගැනීමේ කණ්ඩායම පිටත්ව ගොස් ඇත.'
            : 'Rescue team dispatched.');

  String get timelineProgressPending => isTamil
      ? 'குழு ஒதுக்கீட்டிற்காக காத்திருக்கிறது.'
      : (isSinhala
            ? 'කණ්ඩායමක් පත්කිරීම බලාපොරොත්තුවෙන්.'
            : 'Awaiting assignment.');

  String get timelineCompletedDone => isTamil
      ? 'மீட்பு பணி வெற்றிகரமாக நிறைவடைந்தது.'
      : (isSinhala
            ? 'මුදාගැනීමේ මෙහෙයුම සාර්ථකව අවසන් විය.'
            : 'Rescue mission successfully completed.');

  String get timelineCompletedPending => isTamil
      ? 'இன்னும் நிறைவடையவில்லை.'
      : (isSinhala ? 'නොනිමි.' : 'Not completed.');

  String get noActiveRequestsTitle => isTamil
      ? 'செயலில் உள்ள கோரிக்கைகள் இல்லை'
      : (isSinhala
            ? 'ක්‍රියාකාරී ඉල්ලීම් නොමැත'
            : 'No Active Requests');

  String get noActiveRequestsDesc => isTamil
      ? 'அவசர அல்லது நிவாரண உதவி கோரிக்கையை சமர்ப்பித்ததும் அதன் நிலையை இங்கே கண்காணிக்கலாம்.'
      : (isSinhala
            ? 'ඔබ හදිසි හෝ සහන ඉල්ලීමක් ඉදිරිපත් කළ විට එහි තත්ත්වය මෙහි නිරීක්ෂණය කරන්න.'
            : 'Track the status of submitted emergency and relief requests here.');

  // ==========================================================================
  // MY PROFILE SCREEN
  // ==========================================================================

  String get myProfileTitle =>
      isTamil ? 'எனது சுயவிவரம்' : (isSinhala ? 'මගේ පැතිකඩ' : 'My Profile');

  String get myProfileSubtitle => isTamil
      ? 'உங்கள் விவரங்களையும் விருப்பங்களையும் நிர்வகிக்கவும்.'
      : (isSinhala
            ? 'ඔබේ විස්තර සහ මනාප කළමනාකරණය කරන්න.'
            : 'Manage your details and preferences.');

  String get yourProfile => isTamil
      ? 'உங்கள் சுயவிவரம்'
      : (isSinhala ? 'ඔබගේ පැතිකඩ' : 'Your Profile');

  String get personalDetails => isTamil
      ? 'தனிப்பட்ட விவரங்கள்'
      : (isSinhala ? 'පුද්ගලික විස්තර' : 'Personal Details');

  String get nameLabel => isTamil ? 'பெயர்' : (isSinhala ? 'නම' : 'Name');

  String get contactNumberLabel =>
      isTamil ? 'தொடர்பு எண்' : (isSinhala ? 'දුරකථන අංකය' : 'Contact Number');

  String get preferredLanguageLabel => isTamil
      ? 'விருப்பமான மொழி'
      : (isSinhala ? 'කැමති භාෂාව' : 'Preferred Language');

  String get editProfileButton => isTamil
      ? 'சுயவிவரத்தைத் திருத்து'
      : (isSinhala ? 'පැතිකඩ සංස්කරණය' : 'Edit Profile');

  String get logOutButton =>
      isTamil ? 'வெளியேறு' : (isSinhala ? 'ඉවත් වන්න' : 'Log Out');

  String get selectPreferredLanguage => isTamil
      ? 'விருப்பமான மொழியைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala ? 'කැමති භාෂාව තෝරන්න' : 'Select Preferred Language');

  String get authNotConnected => isTamil
      ? 'அங்கீகார அமர்வு இன்னும் இணைக்கப்படவில்லை.'
      : (isSinhala
            ? 'සත්‍යාපන සැසිය තවමත් සම්බන්ධ වී නැත.'
            : 'Authentication session is not connected yet.');

  // ==========================================================================
  // REQUEST HELP SCREEN
  // ==========================================================================

  String get requestHelpHeading =>
      isTamil ? 'உதவி கோருக' : (isSinhala ? 'උදව් ඉල්ලන්න' : 'Request Help');

  String get requestHelpSubheading => isTamil
      ? 'அவசர உதவி அல்லது நிவாரண கோரிக்கையைத் தேர்ந்தெடுக்கவும்.'
      : (isSinhala
            ? 'හදිසි ආධාර හෝ සහන ඉල්ලීමක් තෝරන්න.'
            : 'Choose an emergency or relief request.');

  String get requestClassificationLabel => isTamil
      ? 'கோரிக்கை வகை'
      : (isSinhala ? 'ඉල්ලීමේ වර්ගය' : 'Request Type');

  String get emergencyNowOption => isTamil
      ? 'உடனடி அவசர உதவி'
      : (isSinhala ? 'දැන් හදිසි ආධාර' : 'Emergency help now');

  String get reliefOption =>
      isTamil ? 'நிவாரண உதவி' : (isSinhala ? 'සහන ආධාර' : 'Relief support');

  String get chooseRequestTypeError => isTamil
      ? 'அவசர அல்லது நிவாரண கோரிக்கையைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala
            ? 'හදිසි හෝ සහන ඉල්ලීමක් තෝරන්න'
            : 'Choose emergency or relief request');

  String get emergencySubmissionDisclaimer => isTamil
      ? 'இந்த பயன்பாடு கோரிக்கையைப் பதிவு செய்கிறது; அவசர சேவைகளை அனுப்பாது.'
      : (isSinhala
            ? 'මෙම යෙදුම ඉල්ලීම සටහන් කරයි; හදිසි සේවා යෙදවීමක් සිදු නොකරයි.'
            : 'This records a request; it does not dispatch emergency services.');

  String get reliefCategoryLabel =>
      isTamil ? 'நிவாரணப் பொருள் வகை' : (isSinhala ? 'සහන භාණ්ඩ වර්ගය' : 'Relief item category');

  String reliefCategory(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return isTamil ? 'உணவு' : (isSinhala ? 'ආහාර' : 'Food');
      case 'water':
        return isTamil ? 'நீர்' : (isSinhala ? 'ජලය' : 'Water');
      case 'drinking water':
        return isTamil ? 'குடிநீர்' : (isSinhala ? 'පානීය ජලය' : 'Drinking water');
      case 'medical supplies':
        return isTamil ? 'மருத்துவப் பொருட்கள்' : (isSinhala ? 'වෛද්‍ය සැපයුම්' : 'Medical supplies');
      case 'temporary shelter supplies':
        return isTamil ? 'தற்காலிக தங்குமிடப் பொருட்கள்' : (isSinhala ? 'තාවකාලික නවාතැන් සැපයුම්' : 'Temporary shelter supplies');
      case 'clothing':
        return isTamil ? 'ஆடை' : (isSinhala ? 'ඇඳුම්' : 'Clothing');
      case 'baby supplies':
        return isTamil ? 'குழந்தைப் பொருட்கள்' : (isSinhala ? 'ළදරු සැපයුම්' : 'Baby supplies');
      case 'hygiene supplies':
        return isTamil ? 'சுகாதாரப் பொருட்கள்' : (isSinhala ? 'සනීපාරක්ෂක සැපයුම්' : 'Hygiene supplies');
      default:
        return isTamil ? 'மற்றவை' : (isSinhala ? 'වෙනත්' : 'Other');
    }
  }

  String get reliefItemNameLabel =>
      isTamil ? 'தேவையான பொருள்' : (isSinhala ? 'අවශ්‍ය භාණ්ඩය' : 'Item needed');

  String get reliefItemNameHint =>
      isTamil ? 'தேவையான பொருளைச் சுருக்கமாகக் குறிப்பிடவும்' : (isSinhala ? 'අවශ්‍ය භාණ්ඩය කෙටියෙන් සඳහන් කරන්න' : 'Name the item needed');

  String get affectedPeopleCountLabel => isTamil
      ? 'பாதிக்கப்பட்ட நபர்களின் எண்ணிக்கை'
      : (isSinhala ? 'බලපෑමට ලක්වූ පුද්ගලයින් ගණන' : 'People affected');

  String get reliefUrgencyLabel =>
      isTamil ? 'அவசரத் தன்மை' : (isSinhala ? 'හදිසිභාවය' : 'Urgency');

  String reliefUrgency(String urgency) {
    switch (urgency) {
      case 'Low':
        return isTamil ? 'குறைவு' : (isSinhala ? 'අඩු' : 'Low');
      case 'High':
        return isTamil ? 'அதிகம்' : (isSinhala ? 'ඉහළ' : 'High');
      case 'Critical':
        return isTamil ? 'மிக அவசரம்' : (isSinhala ? 'අතිශය හදිසි' : 'Critical');
      default:
        return isTamil ? 'சாதாரணம்' : (isSinhala ? 'සාමාන්‍ය' : 'Normal');
    }
  }

  String get reliefUnitLabel =>
      isTamil ? 'அலகு' : (isSinhala ? 'ඒකකය' : 'Unit');

  String get reliefQuantityLabel =>
      isTamil ? 'அளவு' : (isSinhala ? 'ප්‍රමාණය' : 'Quantity');

  String get reliefDetailsSubtitle => isTamil
      ? 'நிவாரணக் கோரிக்கையின் விவரங்களையும் தற்போதைய நிலையையும் காண்க.'
      : (isSinhala
            ? 'සහන ඉල්ලීමේ විස්තර සහ වත්මන් තත්ත්වය බලන්න.'
            : 'Review relief request details and its current status.');

  String get reliefWorkflowDisclaimer => isTamil
      ? 'நிர்வாக நிலை மாற்றம் பொருட்கள் வழங்கப்பட்டதற்கான உறுதி அல்ல.'
      : (isSinhala
            ? 'පරිපාලන තත්ත්වයක් වෙනස් වීම භාණ්ඩ බෙදාහැරීම තහවුරු නොකරයි.'
            : 'Administrative status changes do not verify that items were delivered.');

  String reliefStatus(String status) {
    switch (status.toLowerCase()) {
      case 'underreview':
        return statusUnderReview;
      case 'approved':
        return isTamil ? 'அங்கீகரிக்கப்பட்டது' : (isSinhala ? 'අනුමතයි' : 'Approved');
      case 'partiallyfulfilled':
        return isTamil ? 'பகுதியாக நிறைவேற்றப்பட்டது' : (isSinhala ? 'අර්ධ වශයෙන් සම්පූර්ණයි' : 'Partially fulfilled');
      case 'fulfilled':
        return isTamil ? 'நிறைவேற்றப்பட்டது' : (isSinhala ? 'සම්පූර්ණයි' : 'Fulfilled');
      case 'rejected':
        return isTamil ? 'நிராகரிக்கப்பட்டது' : (isSinhala ? 'ප්‍රතික්ෂேபයි' : 'Rejected');
      case 'cancelled':
        return isTamil ? 'ரத்து செய்யப்பட்டது' : (isSinhala ? 'අවලංගුයි' : 'Cancelled');
      default:
        return isTamil ? 'சமர்ப்பிக்கப்பட்டது' : (isSinhala ? 'ඉදිරිපත් කර ඇත' : 'Submitted');
    }
  }

  String get viewRequestDetails =>
      isTamil ? 'விவரங்களைக் காண்க' : (isSinhala ? 'විස්තර බලන්න' : 'View details');

  String get requestSubmissionFailed => isTamil
      ? 'கோரிக்கையைச் சமர்ப்பிக்க முடியவில்லை'
      : (isSinhala ? 'ඉල්ලීම ඉදිරිපත් කළ නොහැකි විය' : 'Request could not be submitted');

  String get reliefFieldRequired => isTamil
      ? 'இந்த விவரத்தை நிரப்பவும்'
      : (isSinhala ? 'මෙම විස්තරය පුරවන්න' : 'Enter this detail');

  String get emergencyTypeLabel => isTamil
      ? 'அவசர வகை'
      : (isSinhala ? 'හදිසි අවස්ථා වර්ගය' : 'Emergency Type');

  String get selectEmergencyTypeHelper => isTamil
      ? 'நீங்கள் எதிர்கொள்ளும் அவசர வகையைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala
            ? 'ඔබ මුහුණ දෙන හදිසි අවස්ථා වර්ගය තෝරන්න'
            : 'Select the type of emergency you are facing');

  String get specifyEmergencyTypeLabel => isTamil
      ? 'அவசர வகையைக் குறிப்பிடவும்'
      : (isSinhala
            ? 'හදිසි අවස්ථා වර්ගය සඳහන් කරන්න'
            : 'Specify Emergency Type');

  String get specifyEmergencyTypeHint => isTamil
      ? 'உங்கள் அவசர வகையை உள்ளிடவும்'
      : (isSinhala
            ? 'ඔබගේ හදිසි අවස්ථා වර්ගය ඇතුළත් කරන්න'
            : 'Enter your emergency type');

  String get pleaseSpecifyEmergencyType => isTamil
      ? 'தயவுசெய்து அவசர வகையைக் குறிப்பிடவும்'
      : (isSinhala
            ? 'කරුණාකර හදිසි අවස්ථා වර්ගය සඳහන් කරන්න'
            : 'Please specify the emergency type');

  String get yourLocationLabel =>
      isTamil ? 'உங்கள் இடம்' : (isSinhala ? 'ඔබගේ ස්ථානය' : 'Your Location');

  String get yourLocationHint => isTamil
      ? 'கிராமம், முக்கிய இடம் அல்லது முகவரியை உள்ளிடவும்'
      : (isSinhala
            ? 'ගම, සන්ධිස්ථානය හෝ ලිපිනය ඇතුළත් කරන්න'
            : 'Enter your village, landmark or address');

  String get useGpsLocation => isTamil
      ? 'GPS இருப்பிடத்தைப் பயன்படுத்தவும்'
      : (isSinhala ? 'GPS ස්ථානය භාවිතා කරන්න' : 'Use GPS Location');

  String get gpsAcquiring => isTamil
      ? 'GPS பெறப்படுகிறது...'
      : (isSinhala ? 'GPS ලබා ගනිමින්...' : 'Acquiring GPS...');

  String get gpsAcquired => isTamil
      ? 'GPS இருப்பிடம் கண்டறியப்பட்டது'
      : (isSinhala ? 'GPS ස්ථානය හඳුනා ගන්නා ලදී' : 'GPS Location detected');

  String get describeNeedLabel => isTamil
      ? 'உங்கள் தேவையை விவரிக்கவும்'
      : (isSinhala ? 'ඔබගේ අවශ්‍යතාවය විස්තර කරන්න' : 'Describe Your Need');

  String get describeNeedHint => isTamil
      ? 'உங்கள் சூழ்நிலையையும் தேவைப்படும் உதவியையும் விவரிக்கவும்...'
      : (isSinhala
            ? 'ඔබගේ තත්වය සහ අවශ්‍ය උපකාර විස්තර කරන්න...'
            : 'Describe your situation and what help is needed...');

  String get contactNumberHint => isTamil
      ? '7X XXX XXXX (0 இன்றி 9 இலக்கங்கள்)'
      : (isSinhala
            ? '7X XXX XXXX (0 රහිතව ඉලක්කම් 9ක්)'
            : '7X XXX XXXX (9 digits without 0)');

  String get addPhotoOptional => isTamil
      ? 'புகைப்படம் சேர்க்கவும் (விருப்பத்தேர்வு)'
      : (isSinhala ? 'ඡායාරූපයක් එක් කරන්න (විකල්ප)' : 'Add Photo (Optional)');

  String get takePhoto => isTamil
      ? 'புகைப்படம் எடுக்கவும்'
      : (isSinhala ? 'ඡායාරූපයක් ගන්න' : 'Take Photo');

  String get chooseFromGallery => isTamil
      ? 'கேலரியில் இருந்து தேர்வுசெய்க'
      : (isSinhala ? 'ගැලරියෙන් තෝරන්න' : 'Choose from Gallery');

  String get retakePhoto =>
      isTamil ? 'மீண்டும் எடுக்கவும்' : (isSinhala ? 'නැවත ගන්න' : 'Retake');

  String get removePhoto => isTamil
      ? 'புகைப்படத்தை நீக்கு'
      : (isSinhala ? 'ඡායාරූපය ඉවත් කරන්න' : 'Remove');

  String get submitRequestButton => isTamil
      ? 'கோரிக்கையைச் சமர்ப்பிக்கவும்'
      : (isSinhala ? 'ඉල්ලීම ඉදිරිපත් කරන්න' : 'Submit Request');

  String get submittingButton => isTamil
      ? 'சமர்ப்பிக்கப்படுகிறது...'
      : (isSinhala ? 'ඉදිරිපත් කරමින්...' : 'Submitting...');

  String get pleaseEnterLocation => isTamil
      ? 'தயவுசெய்து உங்கள் இருப்பிடத்தை உள்ளிடவும்'
      : (isSinhala
            ? 'කරුණාකර ඔබගේ ස්ථානය ඇතුළත් කරන්න'
            : 'Please enter your location');

  String get pleaseEnterValidPhone => isTamil
      ? 'சரியான 9 இலக்க தொடர்பு எண்ணை உள்ளிடவும்'
      : (isSinhala
            ? 'කරුණාකර වලංගු ඉලක්කම් 9ක දුරකථන අංකයක් ඇතුළත් කරන්න'
            : 'Please enter a valid 9-digit contact number');

  // ==========================================================================
  // REQUEST DETAILS SCREEN
  // ==========================================================================

  String get requestDetailsTitle => isTamil
      ? 'கோரிக்கை விவரங்கள்'
      : (isSinhala ? 'ඉල්ලීම් විස්තර' : 'Request Details');

  String get requestDetailsSubtitle => isTamil
      ? 'சமர்ப்பிக்கப்பட்ட அவசர உதவி கோரிக்கை விவரங்களை மதிப்பாய்வு செய்யவும்.'
      : (isSinhala
            ? 'ඉදිරිපත් කරන ලද හදිසි උපකාර ඉල්ලීමේ විස්තර සමාලෝචනය කරන්න.'
            : 'Review your submitted emergency help request details.');

  String get referenceIdLabel =>
      isTamil ? 'குறிப்பு எண்' : (isSinhala ? 'යොමු අංකය' : 'Reference ID');

  String get requestQrCodeHeading => isTamil
      ? 'கோரிக்கை QR குறியீடு'
      : (isSinhala ? 'ඉල්ලීම් QR කේතය' : 'Request QR Code');

  String get requestQrCodeInstruction => isTamil
      ? 'இந்த QR குறியீடு உள்ளூர் குறிப்பு மட்டுமே; சேவையகத்தால் சரிபார்க்கப்படாது.'
      : (isSinhala
            ? 'මෙම QR කේතය දේශීය යොමුවක් පමණි; සේවාදායකය මගින් තහවුරු නොකෙරේ.'
            : 'Reference only; this QR code is not verified by the server.');

  String get qrCodeButtonLabel =>
      isTamil ? 'QR குறியீடு' : (isSinhala ? 'QR කේතය' : 'QR Code');

  String get yourQrCodeHeading => isTamil
      ? 'உங்கள் QR குறியீடு'
      : (isSinhala ? 'ඔබගේ QR කේතය' : 'Your QR Code');

  String get yourQrCodeDescription => isTamil
      ? 'இந்த QR குறியீடு உள்ளூர் குறிப்பு மட்டுமே; சேவையகத்தால் சரிபார்க்கப்படாது.'
      : (isSinhala
            ? 'මෙම QR කේතය දේශීය යොමුවක් පමණි; සේවාදායකය මගින් තහවුරු නොකෙරේ.'
            : 'Reference only; this QR code is not verified by the server.');

  String get qrCodeReadyMessage => isTamil
      ? 'QR குறியீடு தயாராக உள்ளது!'
      : (isSinhala ? 'QR කේතය සූදානම්!' : 'QR Code is ready!');

  String get downloadButtonLabel =>
      isTamil ? 'பதிவிறக்கு' : (isSinhala ? 'බාගන්න' : 'Download');

  String get closeButtonLabel =>
      isTamil ? 'மூடு' : (isSinhala ? 'වසන්න' : 'Close');

  String get backupVerificationCodeHeading => isTamil
      ? 'காப்பு சரிபார்ப்புக் குறியீடு'
      : (isSinhala ? 'අතිරේක තහවුරු කිරීමේ කේතය' : 'Backup Verification Code');

  String get backupCodeSubtitle => isTamil
      ? 'இந்த உள்ளூர் குறியீடு சேவையகத்தால் சரிபார்க்கப்படாது.'
      : (isSinhala
            ? 'මෙම දේශීය කේතය සේවාදායකය මගින් තහවුරු නොකෙරේ.'
            : 'This locally stored code is not verified by the server.');

  String get noVerificationCodeProvided => isTamil
      ? 'சரிபார்ப்புக் குறியீடு எதுவும் வழங்கப்படவில்லை'
      : (isSinhala
            ? 'තහවුරු කිරීමේ කේතයක් ලබා දී නැත'
            : 'No verification code provided');

  String get descriptionLabel =>
      isTamil ? 'விவரம்' : (isSinhala ? 'විස්තරය' : 'Description');

  String get dateAndTimeLabel => isTamil
      ? 'திகதி மற்றும் நேரம்'
      : (isSinhala ? 'දිනය සහ වේලාව' : 'Date & Time');

  String get preparedLabel =>
      isTamil ? 'தயாரிக்கப்பட்டது' : (isSinhala ? 'සූදානම් කළ' : 'Prepared');

  String get continueButton =>
      isTamil ? 'தொடரவும்' : (isSinhala ? 'ඉදිරියට යන්න' : 'Continue');

  String get thankYou =>
      isTamil ? 'நன்றி' : (isSinhala ? 'ස්තූතියි' : 'Thank you');

  String get requestReceivedMessage => isTamil
      ? 'உங்கள் கோரிக்கை ARAN சேவையகத்தால் பெறப்பட்டது; அவசர சேவை அனுப்பப்பட்டது என்று இது உறுதிப்படுத்தாது.'
      : (isSinhala
            ? 'ඔබගේ ඉල්ලීම ARAN සේවාදායකයට ලැබී ඇත; හදිසි සේවාවක් යවා ඇති බව මෙය තහවුරු නොකරයි.'
            : 'ARAN received your request; this does not confirm emergency services were dispatched.');

  String get requestSavedLocallyMessage => isTamil
      ? 'உங்கள் கோரிக்கை விவரங்கள் தயார் — இன்னும் அனுப்பப்படவில்லை.'
      : (isSinhala
            ? 'ඔබගේ ඉල්ලීම් විස්තර සූදානම් — තවමත් යවා නැත.'
            : 'Your request details are ready — not sent yet.');

  // ==========================================================================
  // EDIT PROFILE SCREEN
  // ==========================================================================

  String get editProfileTitle => isTamil
      ? 'சுயவிவரத்தைத் திருத்து'
      : (isSinhala ? 'පැතිකඩ සංස්කරණය' : 'Edit Profile');

  String get editProfileSubtitle => isTamil
      ? 'உங்கள் தனிப்பட்ட தகவல் மற்றும் மொழி விருப்பத்தை புதுப்பிக்கவும்.'
      : (isSinhala
            ? 'ඔබගේ පුද්ගලික තොරතුරු සහ භාෂා මනාපය යාවත්කාලීන කරන්න.'
            : 'Update your personal information and language preference.');

  String get fullNameLabel =>
      isTamil ? 'முழுப் பெயர்' : (isSinhala ? 'සම්පූර්ණ නම' : 'Full Name');

  String get enterYourNameHint => isTamil
      ? 'உங்கள் பெயரை உள்ளிடவும்'
      : (isSinhala ? 'ඔබගේ නම ඇතුළත් කරන්න' : 'Enter your name');

  String get saveChangesButton => isTamil
      ? 'மாற்றங்களைச் சேமி'
      : (isSinhala ? 'වෙනස්කම් සුරකින්න' : 'Save Changes');

  String get profileUpdatedSuccess => isTamil
      ? 'சுயவிவரம் வெற்றிகரமாக புதுப்பிக்கப்பட்டது'
      : (isSinhala
            ? 'පැතිකඩ සාර්ථකව යාවත්කාලීන කරන ලදී'
            : 'Profile updated successfully');

  // ==========================================================================
  // EMERGENCY CATEGORIES TRANSLATIONS
  // ==========================================================================

  String get emergencyTypeOther =>
      isTamil ? 'மற்றவை' : (isSinhala ? 'වෙනත්' : 'Other');

  String emergencyCategory(String category) {
    final cat = category.trim().toLowerCase();
    if (cat == 'disaster') {
      return isTamil ? 'பேரிடர்' : (isSinhala ? 'ආපදා' : 'Disaster');
    }
    if (cat.contains('flood')) {
      return isTamil ? 'வெள்ளம்' : (isSinhala ? 'ගංවතුර' : 'Flood');
    }
    if (cat.contains('landslide')) {
      return isTamil ? 'மண்சரிவு' : (isSinhala ? 'නායයෑම' : 'Landslide');
    }
    if (cat.contains('fire')) {
      return isTamil ? 'தீ விபத்து' : (isSinhala ? 'ගිනි ගැනීම' : 'Fire');
    }
    if (cat.contains('medical')) {
      return isTamil
          ? 'மருத்துவ உதவி'
          : (isSinhala ? 'වෛද්‍ය හදිසි' : 'Medical');
    }
    if (cat.contains('trapped')) {
      return isTamil
          ? 'சிக்கியுள்ளார்'
          : (isSinhala ? 'සිරවී සිටීම' : 'Trapped');
    }
    if (cat.contains('food & water') ||
        (cat.contains('food') && cat.contains('water')) ||
        cat == 'food' ||
        cat == 'water') {
      return isTamil
          ? 'உணவு மற்றும் நீர்'
          : (isSinhala ? 'ආහාර සහ ජලය' : 'Food & Water');
    }
    if (cat == 'rescue / evacuation' ||
        cat == 'evacuation' ||
        cat == 'rescue') {
      return isTamil
          ? 'மீட்பு / வெளியேற்றம்'
          : (isSinhala ? 'මුදාගැනීම / ඉවත් කිරීම' : 'Rescue / Evacuation');
    }
    if (cat == 'other') return emergencyTypeOther;
    return category;
  }

  // ==========================================================================
  // SAFETY GUIDE TTS
  // ==========================================================================

  String get voiceUnavailableMessage => isTamil
      ? 'தேர்ந்தெடுக்கப்பட்ட மொழிக்கான குரல் வாசிப்பு இந்த சாதனத்தில் கிடைக்கவில்லை.'
      : (isSinhala
            ? 'තෝරාගත් භාෂාව සඳහා හඬ පසුධාවනය මෙම උපාංගයේ නොමැත.'
            : 'Voice playback is unavailable on this device for the selected language.');

  String get gotItButton =>
      isTamil ? 'புரிந்தது' : (isSinhala ? 'තේරුණා' : 'Got It');

  String get readAloudTooltip => isTamil
      ? 'குரல் மூலம் வாசிக்க'
      : (isSinhala ? 'හඬින් අසන්න' : 'Read aloud');

  String get stopReadingTooltip =>
      isTamil ? 'வாசிப்பதை நிறுத்து' : (isSinhala ? 'නැවතීම' : 'Stop reading');

  // ==========================================================================
  // SAFETY GUIDE SCREEN
  // ==========================================================================

  String get safetyGuideTitleFirst =>
      isTamil ? 'பாதுகாப்பு ' : (isSinhala ? 'ආරක්ෂිත ' : 'Safety ');

  String get safetyGuideTitleSecond =>
      isTamil ? 'வழிகாட்டி' : (isSinhala ? 'මාර්ගෝපදේශය' : 'Guide');

  String get safetyGuideSubtitle => isTamil
      ? 'பேரிடருக்கு முன்னும், போதும், பின்னும் செய்ய வேண்டியவற்றை அறிந்து கொள்ளுங்கள்.'
      : (isSinhala
            ? 'ආපදාවකට පෙර, අතරතුර සහ පසු කළ යුතු දේ ඉගෙන ගන්න.'
            : 'Learn what to do before, during and after a disaster.');

  String get chooseDisasterType => isTamil
      ? 'பேரிடர் வகையைத் தேர்ந்தெடுக்கவும்'
      : (isSinhala ? 'ආපදා වර්ගය තෝරන්න' : 'Choose a Disaster Type');

  String disasterTypeName(String key) {
    switch (key.trim().toLowerCase()) {
      case 'flood':
        return isTamil ? 'வெள்ளம்' : (isSinhala ? 'ගංවතුර' : 'Flood');
      case 'cyclone':
        return isTamil ? 'சூறாவளி' : (isSinhala ? 'සුළි කුණාටු' : 'Cyclone');
      case 'earthquake':
        return isTamil
            ? 'நிலநடுக்கம்'
            : (isSinhala ? 'භූමිකම්පා' : 'Earthquake');
      case 'fire':
        return isTamil ? 'தீ' : (isSinhala ? 'ගිනි' : 'Fire');
      case 'landslide':
        return isTamil ? 'மண்சரிவு' : (isSinhala ? 'නායයෑම්' : 'Landslide');
      default:
        return key;
    }
  }

  String disasterGuideTitle(String key) {
    switch (key.trim().toLowerCase()) {
      case 'flood':
        return isTamil
            ? 'வெள்ள பாதுகாப்பு வழிகாட்டி'
            : (isSinhala ? 'ගංවතුර ආරක්ෂිත මාර්ගෝපදේශය' : 'Flood Safety Guide');
      case 'cyclone':
        return isTamil
            ? 'சூறாவளி பாதுகாப்பு வழிகாட்டி'
            : (isSinhala
                  ? 'සුළි කුණාටු ආරක්ෂිත මාර්ගෝපදේශය'
                  : 'Cyclone Safety Guide');
      case 'earthquake':
        return isTamil
            ? 'நிலநடுக்க பாதுகாப்பு வழிகாட்டி'
            : (isSinhala
                  ? 'භූමිකම්පා ආරක්ෂිත මාර්ගෝපදේශය'
                  : 'Earthquake Safety Guide');
      case 'fire':
        return isTamil
            ? 'தீ பாதுகாப்பு வழிகாட்டி'
            : (isSinhala ? 'ගිනි ආරක්ෂිත මාර්ගෝපදේශය' : 'Fire Safety Guide');
      case 'landslide':
        return isTamil
            ? 'மண்சரிவு பாதுகாப்பு வழிகாட்டி'
            : (isSinhala
                  ? 'නායයෑම් ආරක්ෂිත මාර්ගෝපදේශය'
                  : 'Landslide Safety Guide');
      default:
        return '${disasterTypeName(key)} Safety Guide';
    }
  }

  String disasterGuideSubtitle(String key) {
    switch (key.trim().toLowerCase()) {
      case 'flood':
        return isTamil
            ? 'வெள்ளத்தின் போது பாதுகாப்பாக இருந்து ஆபத்துகளைக் குறைக்கவும்.'
            : (isSinhala
                  ? 'ගංවතුරකදී ආරක්ෂිතව සිට අවදානම් අවම කරගන්න.'
                  : 'Stay safe and reduce risks during a flood.');
      case 'cyclone':
        return isTamil
            ? 'சூறாவளிக்கு முன்னும், போதும், பின்னும் பாதுகாப்பாக இருங்கள்.'
            : (isSinhala
                  ? 'සුළි කුණාටුවකට පෙර, අතරතුර සහ පසු ආරක්ෂිතව සිටින්න.'
                  : 'Stay safe before, during and after a cyclone.');
      case 'earthquake':
        return isTamil
            ? 'நிலநடுக்கத்தின் போது தயாராக இருந்து உங்களைப் பாதுகாத்துக்கொள்ளுங்கள்.'
            : (isSinhala
                  ? 'භූමිකම්පාවකදී සූදානම්ව සිට ඔබව ආරක්ෂා කරගන්න.'
                  : 'Stay prepared and protect yourself during an earthquake.');
      case 'fire':
        return isTamil
            ? 'தீ விபத்துகளைத் தடுக்கும் மற்றும் பாதுகாப்பாகத் தப்பிக்கும் முறைகளை அறியவும்.'
            : (isSinhala
                  ? 'ගිනි ගැනීම් වළක්වා ගැනීමට සහ ආරක්ෂිතව පිටවීමට දැනගන්න.'
                  : 'Know how to prevent fires and escape safely.');
      case 'landslide':
        return isTamil
            ? 'எச்சரிக்கை அறிகுறிகளை அடையாளம் கண்டு பாதுகாப்பான இடத்திற்குச் செல்லுங்கள்.'
            : (isSinhala
                  ? 'අනතුරු ඇඟවීමේ සලකුණු හඳුනාගෙන ආරක්ෂිත ස්ථානයකට යන්න.'
                  : 'Recognize warning signs and move to safety.');
      default:
        return '';
    }
  }

  String stageLabel(String key) {
    switch (key.trim().toLowerCase()) {
      case 'before':
        return isTamil ? 'முன்னர்' : (isSinhala ? 'පෙර' : 'Before');
      case 'during':
        return isTamil ? 'போது' : (isSinhala ? 'අතරතුර' : 'During');
      case 'after':
        return isTamil ? 'பின்னர்' : (isSinhala ? 'පසු' : 'After');
      default:
        return key;
    }
  }

  String safetyPopupSubtitle(String disasterKey, String stageKey) {
    final d = disasterTypeName(disasterKey);
    final s = stageLabel(stageKey);
    if (isTamil) return '$d பாதுகாப்பு • $s';
    if (isSinhala) return '$d ආරක්ෂාව • $s';
    return '$d Safety • $s';
  }

  String get quickResources => isTamil
      ? 'விரைவு வளங்கள்'
      : (isSinhala ? 'ඉක්මන් සම්පත්' : 'Quick Resources');

  String get emergencyContacts => isTamil
      ? 'அவசர தொடர்புகள்'
      : (isSinhala ? 'හදිසි සම්බන්ධතා' : 'Emergency Contacts');

  String get guidanceComingSoon => isTamil
      ? 'வழிகாட்டல் விரைவில் வரும்'
      : (isSinhala ? 'මාර්ගෝපදේශ ළඟදීම' : 'Guidance coming soon');

  String disasterSafetyGuidanceTitle(String disasterKey) {
    final d = disasterTypeName(disasterKey);
    if (isTamil) return '$d பாதுகாப்பு வழிகாட்டல்';
    if (isSinhala) return '$d ආරක්ෂිත මාර්ගෝපදේශ';
    return '$d Safety Guidance';
  }

  String disasterComingSoonDesc(String disasterKey) {
    final d = disasterTypeName(disasterKey);
    if (isTamil) {
      return 'இந்த பயன்பாட்டில் $d பாதுகாப்பு வழிகாட்டல் தற்போது கிடைக்கவில்லை.';
    }
    if (isSinhala) {
      return 'මෙම යෙදුමේ $d සඳහා ආරක්ෂක මාර්ගෝපදේශ දැනට නොමැත.';
    }
    return 'Safety guidance for ${d.toLowerCase()} is not currently available in the app.';
  }

  // ==========================================================================
  // DISASTER UPDATES / EMERGENCY CONTACTS SCREEN
  // ==========================================================================

  String get disasterUpdatesBannerTitle => isTamil
      ? 'பேரிடர்\nதகவல்கள்'
      : (isSinhala ? 'ආපදා\nයාවත්කාලීන' : 'Disaster\nUpdates');

  String get officialDisasterContacts => isTamil
      ? 'அதிகாரப்பூர்வ பேரிடர் தொடர்புகள்'
      : (isSinhala ? 'නිල ආපදා සම්බන්ධතා' : 'Official Disaster Contacts');

  String get callButton => isTamil ? 'அழை' : (isSinhala ? 'අමතන්න' : 'Call');

  String get openOfficialWebsite => isTamil
      ? 'அதிகாரப்பூர்வ தளம்'
      : (isSinhala ? 'නිල වෙබ් අඩවිය' : 'Open Official Website');

  String disasterContactName(String index, String defaultName) {
    if (index == '1.') {
      return isTamil
          ? 'பேரிடர் முகாமைத்துவ நிலையம் (DMC)'
          : (isSinhala ? 'ආපදා කළමනාකරණ මධ්‍යස්ථානය (DMC)' : defaultName);
    }
    if (index == '2.') {
      return isTamil
          ? 'வளிமண்டலவியல் திணைக்களம்'
          : (isSinhala ? 'කාලගුණ විද්‍යා දෙපාර්තමේන්තුව' : defaultName);
    }
    if (index == '3.') {
      return isTamil
          ? 'நீர்ப்பாசனத் திணைக்களம்'
          : (isSinhala ? 'වාරිමාර්ග දෙපාර්තමේන්තුව' : defaultName);
    }
    return defaultName;
  }

  String disasterContactDesc(String index, String defaultDesc) {
    if (index == '1.') {
      return isTamil
          ? 'அவசர ஒருங்கிணைப்பு மற்றும் பேரிடர் மீட்பு.'
          : (isSinhala ? 'හදිසි සම්බන්ධීකරණය සහ ආපදා ප්‍රතිචාර.' : defaultDesc);
    }
    if (index == '2.') {
      return isTamil
          ? 'வானிலை முன்னறிவிப்புகள், எச்சரிக்கைகள் மற்றும் அறிவுறுத்தல்கள்.'
          : (isSinhala
                ? 'කාලගුණ අනාවැකි, අනතුරු ඇඟවීම් සහ උපදෙස්.'
                : defaultDesc);
    }
    if (index == '3.') {
      return isTamil
          ? 'வெள்ளத் தகவல்கள் மற்றும் நீர்த்தேக்க நீர்மட்டங்கள்.'
          : (isSinhala ? 'ගංවතුර යාවත්කාලීන සහ ජලාශ ජල මට්ටම්.' : defaultDesc);
    }
    return defaultDesc;
  }

  String couldNotLaunchDialer(String phoneNumber) => isTamil
      ? 'தொலைபேசி டயலரைத் திறக்க முடியவில்லை. தயவுசெய்து $phoneNumber ஐ நேரடியாக அழைக்கவும்.'
      : (isSinhala
            ? 'දුරකථන ඇමතුම් තිරය විවෘත කිරීමට නොහැකි විය. කරුණාකර $phoneNumber අතින් අමතන්න.'
            : 'Could not launch phone dialer. Please dial $phoneNumber manually.');

  String dialerUnavailable(String phoneNumber) => isTamil
      ? 'இந்த சாதனத்தில் தொலைபேசி டயலர் கிடைக்கவில்லை. தயவுசெய்து $phoneNumber ஐ நேரடியாக அழைக்கவும்.'
      : (isSinhala
            ? 'මෙම උපාංගයේ දුරකථන ඇමතුම් පහසුකම නොමැත. කරුණාකර $phoneNumber අතින් අමතන්න.'
            : 'Phone dialer unavailable on this platform. Please dial $phoneNumber manually.');

  String couldNotOpenWebsite(String url) => isTamil
      ? 'இணையதளத்தைத் திறக்க முடியவில்லை: $url'
      : (isSinhala
            ? 'වෙබ් අඩවිය විවෘත කිරීමට නොහැකි විය: $url'
            : 'Could not open website: $url');

  String unableToOpenLink(String url) => isTamil
      ? 'இணைப்பைத் திறக்க இயலவில்லை: $url'
      : (isSinhala
            ? 'සබැඳිය විවෘත කළ නොහැක: $url'
            : 'Unable to open link: $url');

  String get refreshUpdates => isTamil
      ? 'தகவல்களைப் புதுப்பி'
      : (isSinhala ? 'යාවත්කාලීන නැවුම් කරන්න' : 'Refresh updates');

  String get disasterInfoUnavailableTitle => isTamil
      ? 'தகவல் கிடைக்கவில்லை'
      : (isSinhala ? 'තොරතුරු නොමැත' : 'Information unavailable');

  String get disasterInfoLoadError => isTamil
      ? 'தற்போதைய பேரிடர் தகவல்களைப் பெற முடியவில்லை. முன்பு சேமித்த எச்சரிக்கைகள் கிடைக்கவில்லை.'
      : (isSinhala
            ? 'වත්මන් ආපදා තොරතුරු ලබා ගත නොහැකි විය. කලින් සුරකින ලද අනතුරු ඇඟවීම් නොමැත.'
            : 'Current disaster information could not be retrieved. Previously saved warnings are not available.');

  String get retryButton =>
      isTamil ? 'மீண்டும் முயல்க' : (isSinhala ? 'නැවත උත්සාහ කරන්න' : 'Retry');

  String get noDisasterInfo => isTamil
      ? 'தற்போது சரிபார்க்கப்பட்டு வெளியிடப்பட்ட பேரிடர் தகவல்கள் எதுவும் இல்லை.'
      : (isSinhala
            ? 'දැනට තහවුරු කළ, ප්‍රකාශිත ආපදා තොරතුරු නොමැත.'
            : 'No verified published disaster information is currently available.');

  String get disasterInfoFallbackTitle => isTamil
      ? 'பேரிடர் தகவல்'
      : (isSinhala ? 'ආපදා තොරතුරු' : 'Disaster information');

  String disasterSource(String? source) {
    final value = source == null || source.isEmpty
        ? (isTamil ? 'குறிப்பிடப்படவில்லை' : (isSinhala ? 'සඳහන් කර නැත' : 'Not provided'))
        : source;
    return isTamil
        ? 'மூலம்: $value'
        : (isSinhala ? 'මූලාශ්‍රය: $value' : 'Source: $value');
  }

  String disasterPublished(String? when) {
    final value = when ??
        (isTamil
            ? 'வெளியிட்ட நேரம் கிடைக்கவில்லை'
            : (isSinhala ? 'ප්‍රකාශිත වේලාව නොමැත' : 'Publication time unavailable'));
    return isTamil
        ? 'வெளியிடப்பட்டது: $value'
        : (isSinhala ? 'ප්‍රකාශිතයි: $value' : 'Published: $value');
  }

  String disasterValidUntil(String when) => isTamil
      ? '$when வரை செல்லுபடியாகும்'
      : (isSinhala ? '$when දක්වා වලංගුයි' : 'Valid until $when');

  String disasterContactNote(String index, String defaultNote) {
    if (index == '1.') {
      return isTamil
          ? '24/7 தேசிய பேரிடர் அவசர அழைப்பு எண்'
          : (isSinhala ? 'පැය 24 ජාතික ආපදා හදිසි ඇමතුම් අංකය' : defaultNote);
    }
    if (index == '2.') {
      return isTamil
          ? '24/7 தேசிய வானிலை முன்னறிவிப்பு மைய அழைப்பு எண்'
          : (isSinhala ? 'පැය 24 ජාතික කාලගුණ අනාවැකි මධ්‍යස්ථාන ඇමතුම් අංකය' : defaultNote);
    }
    if (index == '3.') {
      return isTamil
          ? 'நீர்ப்பாசனப் பணிப்பாளர் நாயகம் / வெள்ளக் கண்காணிப்புப் பிரிவு'
          : (isSinhala
                ? 'වාරිමාර්ග අධ්‍යක්ෂ ජනරාල් / ගංවතුර නිරීක්ෂණ අංශය'
                : defaultNote);
    }
    return defaultNote;
  }

  // ==========================================================================
  // NOTIFICATIONS SCREEN
  // ==========================================================================

  String get notificationsTitle =>
      isTamil ? 'அறிவிப்புகள்' : (isSinhala ? 'දැනුම්දීම්' : 'Notifications');

  String get notificationFilterAll =>
      isTamil ? 'அனைத்தும்' : (isSinhala ? 'සියල්ල' : 'All');

  String get notificationFilterAlerts =>
      isTamil ? 'எச்சரிக்கைகள்' : (isSinhala ? 'අනතුරු' : 'Alerts');

  String get notificationFilterUpdates =>
      isTamil ? 'தகவல்கள்' : (isSinhala ? 'යාවත්කාලීන' : 'Updates');

  String get notificationFilterRequests =>
      isTamil ? 'கோரிக்கைகள்' : (isSinhala ? 'ඉල්ලීම්' : 'Requests');

  String get noNotificationsYet => isTamil
      ? 'இதுவரை அறிவிப்புகள் இல்லை'
      : (isSinhala ? 'තවමත් දැනුම්දීම් නොමැත' : 'No Notifications Yet');

  String get noNotificationsSubtitle => isTamil
      ? 'புதிய எச்சரிக்கைகள் மற்றும் கோரிக்கை தகவல்கள் இங்கே தோன்றும்.'
      : (isSinhala
            ? 'නව අනතුරු ඇඟවීම් සහ ඉල්ලීම් යාවත්කාලීන මෙහි දිස්වනු ඇත.'
            : 'New alerts and request updates will appear here.');

  String noFilteredNotifications(String filterLabel) => isTamil
      ? '$filterLabel பிரிவில் அறிவிப்புகள் இல்லை'
      : (isSinhala
            ? '$filterLabel දැනුම්දීම් නොමැත'
            : 'No $filterLabel Notifications');

  String get markAllReadLabel => isTamil
      ? 'அனைத்தையும் படித்ததாகக் குறி'
      : (isSinhala ? 'සියල්ල කියවූ ලෙස' : 'Mark all read');

  String get markAsReadLabel => isTamil
      ? 'படித்ததாகக் குறி'
      : (isSinhala ? 'කියවූ ලෙස සලකුණු කරන්න' : 'Mark as read');

  String notificationCategoryLabel(String categoryName) {
    switch (categoryName) {
      case 'disasterWarning':
        return isTamil
            ? 'பேரிடர் எச்சரிக்கை'
            : (isSinhala ? 'ආපදා අනතුරු ඇඟවීම' : 'Disaster Warning');
      case 'reliefCentreUpdate':
        return isTamil
            ? 'நிவாரண மைய தகவல்'
            : (isSinhala ? 'සහන මධ්‍යස්ථාන තොරතුරු' : 'Relief Centre Update');
      case 'requestReceived':
        return isTamil
            ? 'கோரிக்கை பெறப்பட்டது'
            : (isSinhala ? 'ඉල්ලීම ලැබුණි' : 'Request Received');
      case 'safetyTip':
        return isTamil
            ? 'பாதுகாப்பு குறிப்பு'
            : (isSinhala ? 'ආරක්ෂිත උපදෙස්' : 'Safety Tip');
      case 'requestStatusUpdate':
        return isTamil
            ? 'கோரிக்கை நிலை தகவல்'
            : (isSinhala
                  ? 'ඉල්ලීම් තත්ත්ව යාවත්කාලීනය'
                  : 'Request Status Update');
      default:
        return categoryName;
    }
  }

  String formatNotificationRelativeTime(DateTime receivedAt, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(receivedAt);

    if (diff.inMinutes < 1) {
      return isTamil ? 'இப்போது' : (isSinhala ? 'දැන්' : 'Just now');
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return isTamil
          ? '$m நிமி. முன்'
          : (isSinhala ? 'මිනි. $mකට පෙර' : '${m}m ago');
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return isTamil
          ? '$h மணி முன்'
          : (isSinhala ? 'පැය $hකට පෙර' : '${h}h ago');
    }
    if (diff.inDays < 7) {
      final d = diff.inDays;
      return isTamil
          ? '$d நா. முன்'
          : (isSinhala ? 'දින $dකට පෙර' : '${d}d ago');
    }

    final dd = receivedAt.day.toString().padLeft(2, '0');
    final mm = receivedAt.month.toString().padLeft(2, '0');
    return '$dd/$mm/${receivedAt.year}';
  }
}
