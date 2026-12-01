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

  // ==========================================================================
  // COMMON STRINGS
  // ==========================================================================

  String get brandTitle => 'RescueLink';
  String get brandSuffix => 'LK';

  String get notProvided =>
      isTamil ? 'வழங்கப்படவில்லை' : (isSinhala ? 'ලබා දී නැත' : 'Not provided');

  String get notAdded =>
      isTamil ? 'சேர்க்கப்படவில்லை' : (isSinhala ? 'ඇතුළත් කර නැත' : 'Not added');

  String get notIssued =>
      isTamil ? 'வழங்கப்படவில்லை' : (isSinhala ? 'නිකුත් කර නැත' : 'Not issued');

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

  String get navHome => isTamil ? 'முகப்பு' : (isSinhala ? 'මුල් පිටුව' : 'Home');

  String get navMyRequests => isTamil
      ? 'எனது கோரிக்கைகள்'
      : (isSinhala ? 'මගේ ඉල්ලීම්' : 'My Requests');

  String get navProfile =>
      isTamil ? 'சுயவிவரம்' : (isSinhala ? 'පැතිකඩ' : 'Profile');

  // ==========================================================================
  // HOME SCREEN
  // ==========================================================================

  String get emergencyAssistance =>
      isTamil ? 'அவசர உதவி' : (isSinhala ? 'හදිසි ආධාර' : 'Emergency Assistance');

  String get atYourFingertips => isTamil
      ? 'உங்கள் விரல் நுனியில்'
      : (isSinhala ? 'ඔබගේ ඇඟිලි තුඩුවලට' : 'At Your Fingertips');

  String get homeSubtitle => isTamil
      ? 'இலங்கை முழுவதிலும் அவசர காலங்களில் சமூகங்களை இணைக்கிறது.'
      : (isSinhala
          ? 'ශ්‍රී ලංකාව පුරා හදිසි අවස්ථාවලදී ප්‍රජාවන් සම්බන්ධ කිරීම.'
          : 'Connecting communities during emergencies across Sri Lanka.');

  String get stayInformedStaySafe => isTamil
      ? 'விழிப்புடன் இருங்கள்,\nபாதுகாப்பாக இருங்கள்'
      : (isSinhala
          ? 'දැනුවත්ව සිටින්න,\nආරක්ෂිතව සිටින්න'
          : 'Stay Informed,\nStay Safe');

  String get severeFloodWarning => isTamil
      ? 'கடுமையான வெள்ள அபாய எச்சரிக்கை'
      : (isSinhala
          ? 'දැඩි ගංවතුර අනතුරු ඇඟවීම'
          : 'Severe Flood Warning');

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
      ? 'அருகிலுள்ள மீட்புக் குழுவிற்கு GPS இடத்துடன் உடனடி SOS அனுப்பவும்.'
      : (isSinhala
          ? 'ළඟම ඇති මුදාගැනීමේ කණ්ඩායමට GPS ස්ථානය සහිත ක්ෂණික SOS යවන්න.'
          : 'Report your need and get support.');

  String get disasterUpdatesCardTitle => isTamil
      ? 'பேரிடர் தகவல்கள்'
      : (isSinhala ? 'ආපදා යාවත්කාලීන' : 'Disaster\nUpdates');

  String get disasterUpdatesCardDesc => isTamil
      ? 'இலங்கை முழுவதிலும் நேரலை வெள்ளம், மண்சரிவு மற்றும் வானிலை எச்சரிக்கைகள்.'
      : (isSinhala
          ? 'ශ්‍රී ලංකාව පුරා සජීවී ගංවතුර, නායයෑම් සහ කාලගුණ අනතුරු ඇඟවීම්.'
          : 'Latest alerts and official information.');

  String get findSheltersCardTitle => isTamil
      ? 'தங்குமிடங்களைக் கண்டறிக'
      : (isSinhala ? 'ආරක්ෂිත ස්ථාන සොයන්න' : 'Find\nShelters');

  String get findSheltersCardDesc => isTamil
      ? 'பாதுகாப்பான வெளியேற்ற மையங்கள், மருத்துவ முகாம்கள் மற்றும் நிவாரண நிலையங்களைக் கண்டறியவும்.'
      : (isSinhala
          ? 'ආරක්ෂිත ඉවත් කිරීමේ මධ්‍යස්ථාන, වෛද්‍ය කඳවුරු සහ සහන ස්ථාන සොයන්න.'
          : 'Locate shelter details near you.');

  String get safetyGuideCardTitle => isTamil
      ? 'பாதுகாப்பு வழிகாட்டி'
      : (isSinhala ? 'ආරක්ෂිත මාර්ගෝපදේශය' : 'Safety\nGuide');

  String get safetyGuideCardDesc => isTamil
      ? 'வெள்ளம், மண்சரிவு, சூறாவளி மற்றும் தீ விபத்துகளுக்கான அவசர பாதுகாப்பு வழிகாட்டிகள்.'
      : (isSinhala
          ? 'ගංවතුර, නායයෑම්, සුළි සුළං සහ ගිනි සඳහා හදිසි පැවැත්මේ මාර්ගෝපදේශ.'
          : 'Learn what to do before, during and after disasters.');

  // ==========================================================================
  // MY REQUESTS SCREEN
  // ==========================================================================

  String get myRequestsTitle =>
      isTamil ? 'எனது கோரிக்கைகள்' : (isSinhala ? 'මගේ ඉල්ලීම්' : 'My Requests');

  String get myRequestsSubtitle => isTamil
      ? 'நீங்கள் சமர்ப்பித்த உதவி கோரிக்கையைக் கண்காணிக்கவும்.'
      : (isSinhala
          ? 'ඔබ ඉදිරිපත් කළ උපකාර ඉල්ලීම නිරීක්ෂණය කරන්න.'
          : 'Track your submitted help request.');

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
      ? 'செயலில் உள்ள SOS கோரிக்கைகள் இல்லை'
      : (isSinhala
          ? 'ක්‍රියාකාරී SOS ඉල්ලීම් නොමැත'
          : 'No Active SOS Requests');

  String get noActiveRequestsDesc => isTamil
      ? 'நீங்கள் அவசர உதவி கோரிக்கையை தயார் செய்யும்போதோ சமர்ப்பிக்கும்போதோ அதன் நேரலை நிலையை இங்கே கண்காணிக்கலாம்.'
      : (isSinhala
          ? 'ඔබ හදිසි උපකාර ඉල්ලීමක් සූදානම් කළ විට හෝ ඉදිරිපත් කළ විට, එහි සජීවී තත්ත්වය මෙහිදී නිරීක්ෂණය කරන්න.'
          : 'When you prepare or submit an emergency help request, track its live status and responder progress here.');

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

  String get yourProfile =>
      isTamil ? 'உங்கள் சுயவிவரம்' : (isSinhala ? 'ඔබගේ පැතිකඩ' : 'Your Profile');

  String get personalDetails => isTamil
      ? 'தனிப்பட்ட விவரங்கள்'
      : (isSinhala ? 'පුද්ගලික විස්තර' : 'Personal Details');

  String get nameLabel => isTamil ? 'பெயர்' : (isSinhala ? 'නම' : 'Name');

  String get contactNumberLabel => isTamil
      ? 'தொடர்பு எண்'
      : (isSinhala ? 'දුරකථන අංකය' : 'Contact Number');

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
      : (isSinhala
          ? 'කැමති භාෂාව තෝරන්න'
          : 'Select Preferred Language');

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
      ? 'உடனடி உதவிக்கு அவசர SOS கோரிக்கையை சமர்ப்பிக்கவும்.'
      : (isSinhala
          ? 'ක්ෂණික ආධාර සඳහා හදිසි SOS ඉල්ලීමක් ඉදිරිපත් කරන්න.'
          : 'Submit an emergency SOS request for immediate assistance.');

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

  String get retakePhoto => isTamil
      ? 'மீண்டும் எடுக்கவும்'
      : (isSinhala ? 'නැවත ගන්න' : 'Retake');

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
      ? 'உங்கள் கோரிக்கையைச் சரிபார்க்க அவசர மீட்புக் குழுவினருக்கு இந்த QR குறியீட்டைக் காட்டவும்.'
      : (isSinhala
          ? 'ඔබගේ ඉල්ලීම තහවුරු කිරීමට මෙම QR කේතය මුදාගැනීමේ කණ්ඩායම් වෙත පෙන්වන්න.'
          : 'Show this QR code to emergency responders to verify your request.');

  String get qrCodeButtonLabel =>
      isTamil ? 'QR குறியீடு' : (isSinhala ? 'QR කේතය' : 'QR Code');

  String get yourQrCodeHeading => isTamil
      ? 'உங்கள் QR குறியீடு'
      : (isSinhala ? 'ඔබගේ QR කේතය' : 'Your QR Code');

  String get yourQrCodeDescription => isTamil
      ? 'உங்கள் கோரிக்கையைச் சரிபார்க்க அவசர மீட்புக் குழுவினருக்கு இந்த QR குறியீட்டைக் காட்டவும்.'
      : (isSinhala
          ? 'ඔබගේ ඉල්ලීම තහවුරු කිරීමට මෙම QR කේතය හදිසි ප්‍රතිචාර දක්වන්නන්ට පෙන්වන්න.'
          : 'Show this QR code to emergency responders for verification.');

  String get qrCodeReadyMessage => isTamil
      ? 'QR குறியீடு தயாராக உள்ளது!'
      : (isSinhala ? 'QR කේතය සූදානම්!' : 'QR Code is ready!');

  String get downloadButtonLabel =>
      isTamil ? 'பதிவிறக்கு' : (isSinhala ? 'බාගන්න' : 'Download');

  String get closeButtonLabel =>
      isTamil ? 'மூடு' : (isSinhala ? 'වසන්න' : 'Close');

  String get backupVerificationCodeHeading => isTamil
      ? 'காப்பு சரிபார்ப்புக் குறியீடு'
      : (isSinhala
          ? 'අතිරේක තහවුරු කිරීමේ කේතය'
          : 'Backup Verification Code');

  String get backupCodeSubtitle => isTamil
      ? 'மீட்புக் குழுவினர் இந்த 4 இலக்க குறியீட்டை நேரடியாகச் சரிபார்க்கலாம்.'
      : (isSinhala
          ? 'මුදාගැනීමේ කණ්ඩායමට මෙම ඉලක්කම් 4 කේතය අතින් තහවුරු කළ හැක.'
          : 'Responder can verify this 4-digit code manually.');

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
      ? 'உங்கள் அவசர கோரிக்கை ஒருங்கிணைப்பு அமைப்பால் பெறப்பட்டுள்ளது.'
      : (isSinhala
          ? 'ඔබගේ හදිසි ඉල්ලීම ප්‍රතිචාර සම්බන්ධීකරණ පද්ධතිය වෙත ලැබී ඇත.'
          : 'Your emergency request has been received by the response coordination system.');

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
    if (cat.contains('food & water') || (cat.contains('food') && cat.contains('water')) || cat == 'food' || cat == 'water') {
      return isTamil
          ? 'உணவு மற்றும் நீர்'
          : (isSinhala ? 'ආහාර සහ ජලය' : 'Food & Water');
    }
    if (cat == 'rescue / evacuation' || cat == 'evacuation' || cat == 'rescue') {
      return isTamil
          ? 'மீட்பு / வெளியேற்றம்'
          : (isSinhala ? 'මුදාගැනීම / ඉවත් කිරීම' : 'Rescue / Evacuation');
    }
    if (cat == 'other') return emergencyTypeOther;
    return isEnglish ? category : emergencyTypeOther;
  }

  // ==========================================================================
  // SAFETY GUIDE TTS
  // ==========================================================================

  String get voiceUnavailableMessage => isTamil
      ? 'தேர்ந்தெடுக்கப்பட்ட மொழிக்கான குரல் வாசிப்பு இந்த சாதனத்தில் கிடைக்கவில்லை.'
      : (isSinhala
          ? 'තෝරාගත් භාෂාව සඳහා හඬ පසුධාවනය මෙම උපාංගයේ නොමැත.'
          : 'Voice playback is unavailable on this device for the selected language.');

  String get gotItButton => isTamil
      ? 'புரிந்தது'
      : (isSinhala ? 'තේරුණා' : 'Got It');

  String get readAloudTooltip => isTamil
      ? 'குரல் மூலம் வாசிக்க'
      : (isSinhala ? 'හඬින් අසන්න' : 'Read aloud');

  String get stopReadingTooltip => isTamil
      ? 'வாசிப்பதை நிறுத்து'
      : (isSinhala ? 'නැවතීම' : 'Stop reading');
}
