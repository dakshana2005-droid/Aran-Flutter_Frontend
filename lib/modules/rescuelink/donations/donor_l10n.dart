import 'package:flutter/material.dart';

import '../../../l10n/rescuelink_localizations.dart';
import '../home/repositories/rescue_profile_repository.dart';

/// Tamil / Sinhala text for the Donor screens.
///
/// The Donor screens are written in English; [donorTr] returns the
/// translation for the language chosen in the RescueLink profile (the same
/// setting the rest of RescueLink uses). Text without a translation (names,
/// numbers, references) is shown as it is.
String donorTr(String english) {
  final l10n = RescueLinkLocalizations.of();
  if (l10n.isEnglish || english.isEmpty) return english;
  final key = english.trim();
  final entry = _donorStrings[key];
  if (entry != null) {
    final translated = l10n.isTamil ? entry[0] : entry[1];
    return english.replaceFirst(key, translated);
  }
  return _translatePattern(key, l10n.isTamil) ?? english;
}

/// Maps a donor language option ("Tamil (தமிழ்)", "Tamil", …) to the
/// RescueLink profile language ("English", "Tamil", "Sinhala").
String donorProfileLanguage(String option) =>
    RescueLinkLocalizations.fromLanguage(option).language;

/// Drop-in replacement for [Text] on the Donor screens: shows [data] in the
/// RescueLink profile language. Keeps every [Text] option used there.
class DText extends StatelessWidget {
  const DText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.textScaler,
    this.semanticsLabel,
    this.strutStyle,
    this.textDirection,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final TextScaler? textScaler;
  final String? semanticsLabel;
  final StrutStyle? strutStyle;
  final TextDirection? textDirection;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the RescueLink profile language changes.
    return ValueListenableBuilder<Object?>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, value, child) => _buildText(),
    );
  }

  Widget _buildText() {
    final l10n = RescueLinkLocalizations.of();
    final fallback = l10n.fontFamilyFallback;
    return Text(
      donorTr(data),
      style: fallback == null
          ? style
          : (style ?? const TextStyle()).copyWith(fontFamilyFallback: fallback),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      textScaler: textScaler,
      semanticsLabel: semanticsLabel,
      strutStyle: strutStyle,
      textDirection: textDirection,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }
}

const Map<String, List<String>> _units = {
  'packs': ['பொதிகள்', 'පැකට්'],
  'kits': ['தொகுப்புகள்', 'කට්ටල'],
  'sets': ['தொகுதிகள்', 'කට්ටල'],
  'nets': ['வலைகள்', 'දැල්'],
  'items': ['பொருட்கள்', 'භාණ්ඩ'],
  'L': ['லீ', 'ලී'],
};

String? _translatePattern(String text, bool tamil) {
  // "250 packs needed"
  final needed = RegExp(r'^([\d,.]+) (\w+) needed$').firstMatch(text);
  if (needed != null) {
    final unit = _units[needed.group(2)];
    if (unit == null) return null;
    final n = needed.group(1);
    return tamil ? '$n ${unit[0]} தேவை' : '${unit[1]} $n ක් අවශ්‍යයි';
  }
  // "Needed: 250 packs"
  final neededColon = RegExp(r'^Needed: ([\d,.]+) (\w+)$').firstMatch(text);
  if (neededColon != null) {
    final unit = _units[neededColon.group(2)];
    if (unit == null) return null;
    final n = neededColon.group(1);
    return tamil ? 'தேவை: $n ${unit[0]}' : 'අවශ්‍යයි: ${unit[1]} $n';
  }
  String part(String english) {
    final entry = _donorStrings[english.trim()];
    if (entry == null) return english;
    return tamil ? entry[0] : entry[1];
  }

  // "3 Selected"
  final selected = RegExp(r'^(\d+) Selected$').firstMatch(text);
  if (selected != null) {
    final n = selected.group(1);
    return tamil ? '$n தேர்ந்தெடுக்கப்பட்டது' : '$n ක් තෝරා ඇත';
  }
  // "Donation Items (3)"
  final items = RegExp(r'^Donation Items \((\d+)\)$').firstMatch(text);
  if (items != null) {
    final n = items.group(1);
    return tamil ? 'நன்கொடைப் பொருட்கள் ($n)' : 'පරිත්‍යාග භාණ්ඩ ($n)';
  }
  // "Jaffna Relief Centre"
  final centre = RegExp(r'^(.+) Relief Centre$').firstMatch(text);
  if (centre != null) {
    final district = part(centre.group(1)!);
    return tamil ? '$district நிவாரண மையம்' : '$district සහන මධ්‍යස්ථානය';
  }
  // "Label: value" for a few labelled values.
  const labels = {
    'Condition': ['நிலை', 'තත්ත්වය'],
    'Supply Readiness': ['பொருட்களின் தயார்நிலை', 'සැපයුම් සූදානම'],
    'Address': ['முகவரி', 'ලිපිනය'],
  };
  final labelled = RegExp(r'^([A-Za-z ]+): (.+)$').firstMatch(text);
  if (labelled != null && labels.containsKey(labelled.group(1))) {
    final label = labels[labelled.group(1)]!;
    return '${tamil ? label[0] : label[1]}: ${part(labelled.group(2)!)}';
  }
  // "Pickup method:" style labels built from a variable.
  if (text.endsWith(':')) {
    final translated = part(text.substring(0, text.length - 1));
    if (translated != text.substring(0, text.length - 1)) return '$translated:';
  }
  return null;
}

/// English → [Tamil, Sinhala].
const Map<String, List<String>> _donorStrings = {
  // Navigation and headers
  'Home': ['முகப்பு', 'මුල් පිටුව'],
  'Donations': ['நன்கொடைகள்', 'පරිත්‍යාග'],
  'Profile': ['சுயவிவரம்', 'පැතිකඩ'],
  'My Donations': ['எனது நன்கொடைகள்', 'මගේ පරිත්‍යාග'],
  'My Profile': ['எனது சுயவிவரம்', 'මගේ පැතිකඩ'],
  'Notifications': ['அறிவிப்புகள்', 'දැනුම්දීම්'],
  'Relief • Donate • Support': [
    'நிவாரணம் • நன்கொடை • ஆதரவு',
    'සහන • පරිත්‍යාග • සහාය',
  ],
  'Active': ['செயலில்', 'සක්‍රිය'],
  'History': ['வரலாறு', 'ඉතිහාසය'],
  'Back': ['பின்செல்', 'ආපසු'],
  'Close': ['மூடு', 'වසන්න'],
  'Update': ['புதுப்பி', 'යාවත්කාලීන කරන්න'],
  'Remove': ['நீக்கு', 'ඉවත් කරන්න'],
  'Download': ['பதிவிறக்கு', 'බාගන්න'],
  'Downloading...': ['பதிவிறக்குகிறது...', 'බාගත වෙමින්...'],
  'Required': ['அவசியம்', 'අවශ්‍යයි'],
  'All': ['அனைத்தும்', 'සියල්ල'],
  'Unread': ['படிக்காதவை', 'නොකියවූ'],
  'Demo': ['டெமோ', 'ආදර්ශන'],
  'Support': ['ஆதரவு', 'සහාය'],
  'Donor': ['நன்கொடையாளர்', 'පරිත්‍යාගශීලියා'],
  'Sri Lanka': ['இலங்கை', 'ශ්‍රී ලංකාව'],
  'Switch to User': ['பயனர் நிலைக்கு மாறு', 'පරිශීලක ප්‍රකාරයට මාරු වන්න'],

  // Donor home
  'Give a little today, inspire hope for tomorrow.': [
    'இன்று சிறிது கொடுங்கள், நாளைக்கு நம்பிக்கை ஊட்டுங்கள்.',
    'අද ටිකක් දෙන්න, හෙට සඳහා බලාපොරොත්තුවක් දල්වන්න.',
  ],
  'Nearby Needs': ['அருகிலுள்ள தேவைகள்', 'ආසන්න අවශ්‍යතා'],
  'Browse Nearby Needs': ['அருகிலுள்ள தேவைகளைப் பார்க்க', 'ආසන්න අවශ්‍යතා බලන්න'],
  'Loading relief needs…': ['நிவாரணத் தேவைகள் ஏற்றப்படுகின்றன…', 'සහන අවශ්‍යතා පූරණය වෙමින්…'],
  'See more needs ': ['மேலும் தேவைகளைப் பார்க்க ', 'තවත් අවශ්‍යතා බලන්න '],
  'See less ': ['குறைவாகக் காட்டு ', 'අඩුවෙන් පෙන්වන්න '],
  'Assistance needed': ['உதவி தேவை', 'සහාය අවශ්‍යයි'],
  'I Have Supplies': ['என்னிடம் பொருட்கள் உள்ளன', 'මා සතුව සැපයුම් ඇත'],
  'Offer Supplies': ['பொருட்களை வழங்கு', 'සැපයුම් පිරිනමන්න'],
  'Offer Supplies →': ['பொருட்களை வழங்கு →', 'සැපයුම් පිරිනමන්න →'],
  'Offer supplies →': ['பொருட்களை வழங்கு →', 'සැපයුම් පිරිනමන්න →'],
  'Offer items for any nearby relief center to accept.': [
    'அருகிலுள்ள எந்த நிவாரண மையமும் ஏற்கும்படி பொருட்களை வழங்குங்கள்.',
    'ඕනෑම ආසන්න සහන මධ්‍යස්ථානයකට භාර ගැනීමට භාණ්ඩ පිරිනමන්න.',
  ],
  'There are no approved relief requests to deliver to right now.': [
    'தற்போது வழங்குவதற்கு அங்கீகரிக்கப்பட்ட நிவாரணக் கோரிக்கைகள் இல்லை.',
    'දැනට බෙදා හැරීමට අනුමත සහන ඉල්ලීම් නොමැත.',
  ],
  'Find relief centres and view their location on the map.': [
    'நிவாரண மையங்களைக் கண்டறிந்து வரைபடத்தில் அவற்றின் இடத்தைப் பாருங்கள்.',
    'සහන මධ්‍යස්ථාන සොයා සිතියමෙහි ඒවායේ ස්ථානය බලන්න.',
  ],
  'Relief Centres Map': ['நிவாரண மையங்கள் வரைபடம்', 'සහන මධ්‍යස්ථාන සිතියම'],
  'Relief Efforts': ['நிவாரணப் பணிகள்', 'සහන කටයුතු'],
  'Relief Alerts': ['நிவாரண எச்சரிக்கைகள்', 'සහන ඇඟවීම්'],
  'New Relief Needs': ['புதிய நிவாரணத் தேவைகள்', 'නව සහන අවශ්‍යතා'],
  'Essential Supplies': ['அத்தியாவசியப் பொருட்கள்', 'අත්‍යවශ්‍ය සැපයුම්'],
  'Get Started': ['தொடங்குங்கள்', 'ආරම්භ කරන්න'],
  'Select an item to donate.': [
    'நன்கொடை அளிக்க ஒரு பொருளைத் தேர்ந்தெடுக்கவும்.',
    'පරිත්‍යාග කිරීමට භාණ්ඩයක් තෝරන්න.',
  ],
  'Search 25 Sri Lankan districts...': [
    'இலங்கையின் 25 மாவட்டங்களைத் தேடுங்கள்...',
    'ශ්‍රී ලංකාවේ දිස්ත්‍රික්ක 25 සොයන්න...',
  ],
  'Try another district.': ['வேறு மாவட்டத்தை முயற்சிக்கவும்.', 'වෙනත් දිස්ත්‍රික්කයක් උත්සාහ කරන්න.'],
  'Select District': ['மாவட்டத்தைத் தேர்ந்தெடுக்கவும்', 'දිස්ත්‍රික්කය තෝරන්න'],
  'District': ['மாவட்டம்', 'දිස්ත්‍රික්කය'],
  'Relief District:': ['நிவாரண மாவட்டம்:', 'සහන දිස්ත්‍රික්කය:'],

  // Categories and items
  'Drinking Water': ['குடிநீர்', 'පානීය ජලය'],
  'Drinking water': ['குடிநீர்', 'පානීය ජලය'],
  'Medical Supplies': ['மருத்துவப் பொருட்கள்', 'වෛද්‍ය සැපයුම්'],
  'Baby Care': ['குழந்தைப் பராமரிப்பு', 'ළදරු රැකවරණය'],
  'Baby Care Supplies': ['குழந்தைப் பராமரிப்புப் பொருட்கள்', 'ළදරු රැකවරණ සැපයුම්'],
  'Food & Rations': ['உணவு & உலர் உணவுப் பொருட்கள்', 'ආහාර සහ සලාක'],
  'Food packs': ['உணவுப் பொதிகள்', 'ආහාර පැකට්'],
  'Clothing & Apparel': ['ஆடைகள்', 'ඇඳුම් පැළඳුම්'],
  'Clothing Supplies': ['ஆடைப் பொருட்கள்', 'ඇඳුම් සැපයුම්'],
  'Hygiene & Sanitation': ['சுகாதாரம் & துப்புரவு', 'සනීපාරක්ෂාව'],
  'Hygiene Equipment': ['சுகாதார உபகரணங்கள்', 'සනීපාරක්ෂක උපකරණ'],
  'Sanitary Care Packs': ['சுகாதாரப் பொதிகள்', 'සනීපාරක්ෂක පැකට්'],
  'Sleeping & Bedding': ['உறக்கம் & படுக்கை', 'නින්ද සහ ඇඳ ඇතිරිලි'],
  'Sleeping Supplies': ['படுக்கைப் பொருட்கள்', 'නින්දට අවශ්‍ය සැපයුම්'],
  'Mosquito Nets': ['நுளம்பு வலைகள்', 'මදුරු දැල්'],
  'Temporary Shelter Kits': ['தற்காலிகத் தங்குமிடத் தொகுப்புகள்', 'තාවකාලික නවාතැන් කට්ටල'],
  'First Aid Kits & Medical Supplies': [
    'முதலுதவிப் பெட்டிகள் & மருத்துவப் பொருட்கள்',
    'ප්‍රථමාධාර කට්ටල සහ වෛද්‍ය සැපයුම්',
  ],
  'Bottled water (1L, 5L), purification tablets': [
    'போத்தல் நீர் (1L, 5L), நீர் சுத்திகரிப்பு மாத்திரைகள்',
    'බෝතල් ජලය (1L, 5L), ජල පවිත්‍රකරණ පෙති',
  ],
  'Bandages, antiseptic, paracetamol, ORS packets': [
    'கட்டுகள், கிருமிநாசினி, பரசிட்டமோல், ORS பொதிகள்',
    'වෙළුම් පටි, විෂබීජනාශක, පැරසිටමෝල්, ORS පැකට්',
  ],
  'Infant milk formula, diapers, baby wipes, baby clothes': [
    'குழந்தைப் பால்மா, டயப்பர்கள், துடைப்பான்கள், குழந்தை ஆடைகள்',
    'ළදරු කිරිපිටි, ඩයපර්, ළදරු පිස්නා, ළදරු ඇඳුම්',
  ],
  'Rice, dhal, canned fish, biscuits, dry rations': [
    'அரிசி, பருப்பு, டின் மீன், பிஸ்கட், உலர் உணவு',
    'සහල්, පරිප්පු, ටින් මාළු, බිස්කට්, වියළි සලාක',
  ],
  'Clean clothes, rainwear, footwear, sarongs': [
    'சுத்தமான ஆடைகள், மழை ஆடைகள், காலணிகள், சாரங்கள்',
    'පිරිසිදු ඇඳුම්, වැසි ඇඳුම්, පාවහන්, සරම්',
  ],
  'Soap, toothbrushes, sanitary napkins, disinfectants': [
    'சவர்க்காரம், பல் துலக்கிகள், சுகாதாரத் துண்டுகள், கிருமிநாசினிகள்',
    'සබන්, දත් බුරුසු, සනීපාරක්ෂක තුවා, විෂබීජනාශක',
  ],
  'Mats, blankets, bedsheets, mosquito nets': [
    'பாய்கள், போர்வைகள், படுக்கை விரிப்புகள், நுளம்பு வலைகள்',
    'පැදුරු, බ්ලැන්කට්, ඇඳ ඇතිරිලි, මදුරු දැල්',
  ],

  // Offer / donation form
  'Donation Details': ['நன்கொடை விவரங்கள்', 'පරිත්‍යාග විස්තර'],
  'Item Details & Quantity': ['பொருள் விவரங்கள் & அளவு', 'භාණ්ඩ විස්තර සහ ප්‍රමාණය'],
  'Item Name / Description *': ['பொருளின் பெயர் / விளக்கம் *', 'භාණ්ඩයේ නම / විස්තරය *'],
  'Enter item name': ['பொருளின் பெயரை உள்ளிடவும்', 'භාණ්ඩයේ නම ඇතුළත් කරන්න'],
  'Quantity *': ['அளவு *', 'ප්‍රමාණය *'],
  'Enter quantity': ['அளவை உள்ளிடவும்', 'ප්‍රමාණය ඇතුළත් කරන්න'],
  'Unit': ['அலகு', 'ඒකකය'],
  'Enter Unit': ['அலகை உள்ளிடவும்', 'ඒකකය ඇතුළත් කරන්න'],
  'Min 1': ['குறைந்தது 1', 'අවම 1'],
  'Minimum quantity is 1': ['குறைந்தபட்ச அளவு 1', 'අවම ප්‍රමාණය 1 යි'],
  'Please enter an item name': ['பொருளின் பெயரை உள்ளிடவும்', 'කරුණාකර භාණ්ඩයේ නම ඇතුළත් කරන්න'],
  'Please enter quantity': ['அளவை உள்ளிடவும்', 'කරුණාකර ප්‍රමාණය ඇතුළත් කරන්න'],
  'Please enter a unit': ['அலகை உள்ளிடவும்', 'කරුණාකර ඒකකයක් ඇතුළත් කරන්න'],
  'Please select item condition': ['பொருளின் நிலையைத் தேர்ந்தெடுக்கவும்', 'කරුණාකර භාණ්ඩයේ තත්ත්වය තෝරන්න'],
  'Item Condition:': ['பொருளின் நிலை:', 'භාණ්ඩයේ තත්ත්වය:'],
  'New / Sealed': ['புதியது / முத்திரையிடப்பட்டது', 'නව / මුද්‍රා තැබූ'],
  'Brand New / Sealed': ['புத்தம் புதியது / முத்திரையிடப்பட்டது', 'සම්පූර්ණයෙන් නව / මුද්‍රා තැබූ'],
  'Gently Used': ['சிறிது பயன்படுத்தப்பட்டது', 'මඳක් භාවිත කළ'],
  'Good Condition': ['நல்ல நிலை', 'හොඳ තත්ත්වයේ'],
  'Add Item': ['பொருளைச் சேர்', 'භාණ්ඩය එක් කරන්න'],
  '+ Add Item': ['+ பொருளைச் சேர்', '+ භාණ්ඩය එක් කරන්න'],
  'Add Donation Item': ['நன்கொடைப் பொருளைச் சேர்', 'පරිත්‍යාග භාණ්ඩයක් එක් කරන්න'],
  'Remove item': ['பொருளை நீக்கு', 'භාණ්ඩය ඉවත් කරන්න'],
  'All catalog items are already added.': [
    'பட்டியலில் உள்ள எல்லாப் பொருட்களும் ஏற்கனவே சேர்க்கப்பட்டுள்ளன.',
    'ලැයිස්තුවේ සියලු භාණ්ඩ දැනටමත් එක් කර ඇත.',
  ],
  'Selected Supplies': ['தேர்ந்தெடுத்த பொருட்கள்', 'තෝරාගත් සැපයුම්'],
  'Requested Items': ['கோரப்பட்ட பொருட்கள்', 'ඉල්ලූ භාණ්ඩ'],
  'Supply Readiness': ['பொருட்களின் தயார்நிலை', 'සැපයුම් සූදානම'],
  'Ready to Donate': ['நன்கொடைக்குத் தயார்', 'පරිත්‍යාගයට සූදානම්'],
  'Ready to Donate – Supplies available now': [
    'நன்கொடைக்குத் தயார் – பொருட்கள் இப்போது உள்ளன',
    'පරිත්‍යාගයට සූදානම් – සැපයුම් දැන් ඇත',
  ],
  'Arranging Supplies': ['பொருட்களை ஏற்பாடு செய்கிறது', 'සැපයුම් සූදානම් කරමින්'],
  'Arranging Supplies – Preparing items': [
    'பொருட்களை ஏற்பாடு செய்கிறது – தயார் செய்கிறது',
    'සැපයුම් සූදානම් කරමින් – භාණ්ඩ සකසමින්',
  ],
  'Handover Method': ['ஒப்படைப்பு முறை', 'භාර දීමේ ක්‍රමය'],
  'Volunteer Pick-up': ['தன்னார்வலர் சேகரிப்பு', 'ස්වේච්ඡා සේවක එකතු කිරීම'],
  'Volunteer pickup': ['தன்னார்வலர் சேகரிப்பு', 'ස්වේච්ඡා සේවක එකතු කිරීම'],
  'A volunteer collects it from you': [
    'ஒரு தன்னார்வலர் உங்களிடமிருந்து சேகரிப்பார்',
    'ස්වේච්ඡා සේවකයෙක් ඔබෙන් එය එකතු කරයි',
  ],
  'Drop-off at Centre': ['மையத்தில் ஒப்படைத்தல்', 'මධ්‍යස්ථානයට භාර දීම'],
  'Drop-off at Relief Centre': ['நிவாரண மையத்தில் ஒப்படைத்தல்', 'සහන මධ්‍යස්ථානයට භාර දීම'],
  'Direct drop at local hub': ['உள்ளூர் மையத்தில் நேரடியாக ஒப்படைத்தல்', 'ප්‍රාදේශීය මධ්‍යස්ථානයට සෘජුව භාර දීම'],
  'Relief centre drop-off': ['நிவாரண மையத்தில் ஒப்படைப்பு', 'සහන මධ්‍යස්ථානයට භාර දීම'],
  'Request Pick-up': ['சேகரிப்பைக் கோருங்கள்', 'එකතු කිරීම ඉල්ලන්න'],
  'Pick-up Address': ['சேகரிப்பு முகவரி', 'එකතු කරන ලිපිනය'],
  'Pick-up Address *': ['சேகரிப்பு முகவரி *', 'එකතු කරන ලිපිනය *'],
  'Pick-up Address (Simulated)': ['சேகரிப்பு முகவரி (மாதிரி)', 'එකතු කරන ලිපිනය (අනුකරණ)'],
  'Pick-up Address (Simulated) *': ['சேகரிப்பு முகவரி (மாதிரி) *', 'එකතු කරන ලිපිනය (අනුකරණ) *'],
  'Pickup Address': ['சேகரிப்பு முகவரி', 'එකතු කරන ලිපිනය'],
  'Pickup address:': ['சேகரிப்பு முகவரி:', 'එකතු කරන ලිපිනය:'],
  'Pickup address is required': ['சேகரிப்பு முகவரி அவசியம்', 'එකතු කරන ලිපිනය අවශ්‍යයි'],
  'Enter the address.': ['முகவரியை உள்ளிடவும்.', 'ලිපිනය ඇතුළත් කරන්න.'],
  'Turn on location so a volunteer can find your pickup point.': [
    'தன்னார்வலர் உங்கள் சேகரிப்பு இடத்தைக் கண்டறிய இருப்பிடத்தை இயக்குங்கள்.',
    'ස්වේච්ඡා සේවකයාට ඔබගේ එකතු කරන ස්ථානය සොයා ගැනීමට ස්ථානය සක්‍රිය කරන්න.',
  ],
  'Special Instructions / Handling Notes': [
    'சிறப்பு அறிவுறுத்தல்கள் / கையாளும் குறிப்புகள்',
    'විශේෂ උපදෙස් / හැසිරවීමේ සටහන්',
  ],
  'Special Instructions / Handling Notes (Optional)': [
    'சிறப்பு அறிவுறுத்தல்கள் / கையாளும் குறிப்புகள் (விருப்பத்தேர்வு)',
    'විශේෂ උපදෙස් / හැසිරවීමේ සටහන් (විකල්ප)',
  ],
  'e.g. Expiry date: Dec 2027, packed in sealed cartons, requires cool dry storage': [
    'எ.கா. காலாவதி: டிச 2027, முத்திரையிட்ட பெட்டிகளில், குளிர்ந்த உலர்ந்த இடத்தில் வைக்கவும்',
    'උදා. කල් ඉකුත් වීම: දෙසැ 2027, මුද්‍රා තැබූ පෙට්ටිවල, සිසිල් වියළි ස්ථානයක තබන්න',
  ],
  'e.g. cans, barrels, pallets': ['எ.கா. டின்கள், பீப்பாய்கள், தட்டுகள்', 'උදා. ටින්, බැරල්, පැලට්'],
  'e.g. 0771234567': ['எ.கா. 0771234567', 'උදා. 0771234567'],
  'pieces (pcs)': ['துண்டுகள் (pcs)', 'කෑලි (pcs)'],
  'litres (L)': ['லீட்டர் (L)', 'ලීටර් (L)'],
  'grams (g)': ['கிராம் (g)', 'ග්‍රෑම් (g)'],
  'Continue Donation': ['நன்கொடையைத் தொடரவும்', 'පරිත්‍යාගය දිගටම කරන්න'],
  'Continue donation': ['நன்கொடையைத் தொடரவும்', 'පරිත්‍යාගය දිගටම කරන්න'],
  'Review Donation': ['நன்கொடையை மதிப்பாய்வு செய்க', 'පරිත්‍යාගය සමාලෝචනය කරන්න'],
  'Review Donation →': ['நன்கொடையை மதிப்பாய்வு செய்க →', 'පරිත්‍යාගය සමාලෝචනය කරන්න →'],
  'Review Supply Offer →': ['வழங்கலை மதிப்பாய்வு செய்க →', 'සැපයුම් පිරිනැමීම සමාලෝචනය කරන්න →'],
  '← Edit Details': ['← விவரங்களைத் திருத்து', '← විස්තර සංස්කරණය කරන්න'],
  'Edit Items & Quantities': ['பொருட்கள் & அளவுகளைத் திருத்து', 'භාණ්ඩ සහ ප්‍රමාණ සංස්කරණය කරන්න'],
  'Confirm Donation': ['நன்கொடையை உறுதிப்படுத்து', 'පරිත්‍යාගය තහවුරු කරන්න'],
  'Could not save your donation. Please try again.': [
    'உங்கள் நன்கொடையைச் சேமிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
    'ඔබගේ පරිත්‍යාගය සුරැකිය නොහැකි විය. නැවත උත්සාහ කරන්න.',
  ],
  'Donation Summary': ['நன்கொடைச் சுருக்கம்', 'පරිත්‍යාග සාරාංශය'],
  'Donation Overview': ['நன்கொடை மேலோட்டம்', 'පරිත්‍යාග දළ විශ්ලේෂණය'],
  'Download Donation Summary': ['நன்கொடைச் சுருக்கத்தைப் பதிவிறக்கு', 'පරිත්‍යාග සාරාංශය බාගන්න'],
  'Donation Destination': ['நன்கொடை சேருமிடம்', 'පරිත්‍යාගය යන ස්ථානය'],
  'Relief Destination': ['நிவாரணம் சேருமிடம்', 'සහන ගමනාන්තය'],
  'Relief Hub': ['நிவாரண மையம்', 'සහන මධ්‍යස්ථානය'],
  'Proposed Handover & Relief Hub': ['முன்மொழியப்பட்ட ஒப்படைப்பு & நிவாரண மையம்', 'යෝජිත භාර දීම සහ සහන මධ්‍යස්ථානය'],
  'Mannar Relief Centre': ['மன்னார் நிவாரண மையம்', 'මන්නාරම සහන මධ්‍යස්ථානය'],
  'Donor Offered Supply': ['நன்கொடையாளர் வழங்கிய பொருள்', 'පරිත්‍යාගශීලියා පිරිනැමූ සැපයුම'],
  'Anonymous Donor': ['அநாமதேய நன்கொடையாளர்', 'නිර්නාමික පරිත්‍යාගශීලියා'],
  'Anonymous Donor (Identity Protected)': [
    'அநாமதேய நன்கொடையாளர் (அடையாளம் பாதுகாக்கப்பட்டது)',
    'නිර්නාමික පරිත්‍යාගශීලියා (අනන්‍යතාව ආරක්ෂිතයි)',
  ],
  'Kind Donor': ['அன்பான நன்கொடையாளர்', 'කාරුණික පරිත්‍යාගශීලියා'],
  'Reference ID:': ['குறிப்பு எண்:', 'යොමු අංකය:'],
  'Demonstration Reference': ['மாதிரி குறிப்பு', 'ආදර්ශන යොමුව'],
  'Track Donation': ['நன்கொடையைக் கண்காணி', 'පරිත්‍යාගය නිරීක්ෂණය කරන්න'],
  'View in My Donations': ['எனது நன்கொடைகளில் பார்க்க', 'මගේ පරිත්‍යාග තුළ බලන්න'],
  'Back to My Donations': ['எனது நன்கொடைகளுக்குத் திரும்பு', 'මගේ පරිත්‍යාග වෙත ආපසු'],
  'Open My Donations to see the latest status.': [
    'சமீபத்திய நிலையைப் பார்க்க எனது நன்கொடைகளைத் திறக்கவும்.',
    'නවතම තත්ත්වය බැලීමට මගේ පරිත්‍යාග විවෘත කරන්න.',
  ],

  // My Donations
  'No Donation Records Yet': ['இன்னும் நன்கொடைப் பதிவுகள் இல்லை', 'තවම පරිත්‍යාග වාර්තා නැත'],
  'No Active Donations': ['செயலில் உள்ள நன்கொடைகள் இல்லை', 'සක්‍රිය පරිත්‍යාග නැත'],
  'No donation history yet.': ['இன்னும் நன்கொடை வரலாறு இல்லை.', 'තවම පරිත්‍යාග ඉතිහාසයක් නැත.'],
  "You haven't pledged any donations or offered supplies during this session.": [
    'இந்த அமர்வில் நீங்கள் எந்த நன்கொடையும் அளிக்கவோ பொருட்களை வழங்கவோ இல்லை.',
    'මෙම සැසියේදී ඔබ කිසිදු පරිත්‍යාගයක් හෝ සැපයුමක් පිරිනමා නැත.',
  ],
  'Pending requests, awaiting pickup, and in-transit donations appear here.': [
    'நிலுவையிலுள்ள, சேகரிப்புக்குக் காத்திருக்கும், வழியில் உள்ள நன்கொடைகள் இங்கே தோன்றும்.',
    'පොරොත්තු, එකතු කිරීමට රැඳී සිටින සහ ගමනේ පවතින පරිත්‍යාග මෙහි දිස් වේ.',
  ],
  'Completed, delivered, and cancelled donations will appear here.': [
    'முடிந்த, வழங்கப்பட்ட, ரத்து செய்யப்பட்ட நன்கொடைகள் இங்கே தோன்றும்.',
    'සම්පූර්ණ කළ, බෙදා හැරි සහ අවලංගු කළ පරිත්‍යාග මෙහි දිස් වේ.',
  ],
  'Offline demo mode — drafts are marked "Not Submitted".': [
    'ஆஃப்லைன் டெமோ நிலை — வரைவுகள் "சமர்ப்பிக்கப்படவில்லை" எனக் குறிக்கப்படும்.',
    'නොබැඳි ආදර්ශන ප්‍රකාරය — කෙටුම්පත් "ඉදිරිපත් කර නැත" ලෙස සලකුණු වේ.',
  ],
  'Submitted': ['சமர்ப்பிக்கப்பட்டது', 'ඉදිරිපත් කළා'],
  'Not Submitted': ['சமர்ப்பிக்கப்படவில்லை', 'ඉදිරිපත් කර නැත'],
  'Not Submitted (Offline Demo)': ['சமர்ப்பிக்கப்படவில்லை (ஆஃப்லைன் டெமோ)', 'ඉදිරිපත් කර නැත (නොබැඳි ආදර්ශන)'],
  'Not Submitted (Backend Unavailable)': [
    'சமர்ப்பிக்கப்படவில்லை (சேவையகம் கிடைக்கவில்லை)',
    'ඉදිරිපත් කර නැත (සේවාදායකය නොමැත)',
  ],
  'Submission Status:': ['சமர்ப்பிப்பு நிலை:', 'ඉදිරිපත් කිරීමේ තත්ත්වය:'],
  'Status: ': ['நிலை: ', 'තත්ත්වය: '],
  'Accepted': ['ஏற்கப்பட்டது', 'පිළිගත්තා'],
  'Completed': ['முடிந்தது', 'සම්පූර්ණයි'],
  'Delivered': ['வழங்கப்பட்டது', 'බෙදා හරින ලදී'],
  'Not Delivered': ['வழங்கப்படவில்லை', 'බෙදා හැර නැත'],
  'Not Delivered (In Transit / Pending Hub)': [
    'வழங்கப்படவில்லை (வழியில் / மையத்தில் நிலுவை)',
    'බෙදා හැර නැත (ගමනේ / මධ්‍යස්ථානයේ පොරොත්තු)',
  ],
  'Delivery': ['விநியோகம்', 'බෙදා හැරීම'],
  'Delivery Status:': ['விநியோக நிலை:', 'බෙදා හැරීමේ තත්ත්වය:'],
  'Delivery status:': ['விநியோக நிலை:', 'බෙදා හැරීමේ තත්ත්වය:'],
  'Collected': ['சேகரிக்கப்பட்டது', 'එකතු කළා'],
  'Collected (Handover Verified)': ['சேகரிக்கப்பட்டது (ஒப்படைப்பு சரிபார்க்கப்பட்டது)', 'එකතු කළා (භාර දීම තහවුරුයි)'],
  'Collected (Not Delivered)': ['சேகரிக்கப்பட்டது (வழங்கப்படவில்லை)', 'එකතු කළා (බෙදා හැර නැත)'],
  'Collected At': ['சேகரித்த நேரம்', 'එකතු කළ වේලාව'],
  'Collection Status': ['சேகரிப்பு நிலை', 'එකතු කිරීමේ තත්ත්වය'],
  'Collection status:': ['சேகரிப்பு நிலை:', 'එකතු කිරීමේ තත්ත්වය:'],
  'Donation Collected': ['நன்கொடை சேகரிக்கப்பட்டது', 'පරිත්‍යාගය එකතු කළා'],
  'Donation Delivered': ['நன்கொடை வழங்கப்பட்டது', 'පරිත්‍යාගය බෙදා හරින ලදී'],
  'Items collected and handover verified. Delivery status is tracked separately.': [
    'பொருட்கள் சேகரிக்கப்பட்டு ஒப்படைப்பு சரிபார்க்கப்பட்டது. விநியோக நிலை தனியாகக் கண்காணிக்கப்படுகிறது.',
    'භාණ්ඩ එකතු කර භාර දීම තහවුරු කළා. බෙදා හැරීමේ තත්ත්වය වෙනම නිරීක්ෂණය කෙරේ.',
  ],
  'Final Status': ['இறுதி நிலை', 'අවසාන තත්ත්වය'],
  'Pending coordination': ['ஒருங்கிணைப்பு நிலுவையில்', 'සම්බන්ධීකරණය පොරොත්තුවෙන්'],
  'Pending Volunteer Confirmation': ['தன்னார்வலர் உறுதிப்படுத்தல் நிலுவையில்', 'ස්වේච්ඡා සේවක තහවුරු කිරීම පොරොත්තුවෙන්'],
  'Waiting for Confirmation': ['உறுதிப்படுத்தலுக்குக் காத்திருக்கிறது', 'තහවුරු කිරීම සඳහා රැඳී සිටී'],
  'Waiting for volunteer confirmation.': ['தன்னார்வலர் உறுதிப்படுத்தலுக்குக் காத்திருக்கிறது.', 'ස්වේච්ඡා සේවක තහවුරු කිරීම සඳහා රැඳී සිටී.'],
  'Volunteer Accepted': ['தன்னார்வலர் ஏற்றுக்கொண்டார்', 'ස්වේච්ඡා සේවකයා පිළිගත්තා'],
  'Volunteer Accepted — Awaiting Pickup': [
    'தன்னார்வலர் ஏற்றுக்கொண்டார் — சேகரிப்புக்குக் காத்திருக்கிறது',
    'ස්වේච්ඡා සේවකයා පිළිගත්තා — එකතු කිරීමට රැඳී සිටී',
  ],
  'Pickup Confirmed (Awaiting Handover)': [
    'சேகரிப்பு உறுதி (ஒப்படைப்புக்குக் காத்திருக்கிறது)',
    'එකතු කිරීම තහවුරුයි (භාර දීමට රැඳී සිටී)',
  ],
  'Awaiting Drop-off (Offline Demo)': ['ஒப்படைப்புக்குக் காத்திருக்கிறது (ஆஃப்லைன் டெமோ)', 'භාර දීමට රැඳී සිටී (නොබැඳි ආදර්ශන)'],
  'Fulfillment & Handover': ['நிறைவேற்றம் & ஒப்படைப்பு', 'ඉටු කිරීම සහ භාර දීම'],
  'Handover Details': ['ஒப்படைப்பு விவரங்கள்', 'භාර දීමේ විස්තර'],
  'Pickup method:': ['சேகரிப்பு முறை:', 'එකතු කිරීමේ ක්‍රමය:'],
  'Protected': ['பாதுகாக்கப்பட்டது', 'ආරක්ෂිතයි'],
  'Protected (Drop-off)': ['பாதுகாக்கப்பட்டது (ஒப்படைப்பு)', 'ආරක්ෂිතයි (භාර දීම)'],
  'Offline Demo': ['ஆஃப்லைன் டெமோ', 'නොබැඳි ආදර්ශන'],
  'Offline demonstration record': ['ஆஃப்லைன் மாதிரிப் பதிவு', 'නොබැඳි ආදර්ශන වාර්තාව'],
  'Simulation': ['மாதிரி', 'අනුකරණය'],
  'Simulated Volunteer Pick-up': ['மாதிரி தன்னார்வலர் சேகரிப்பு', 'අනුකරණ ස්වේච්ඡා සේවක එකතු කිරීම'],
  'Simulated volunteer pick-up': ['மாதிரி தன்னார்வலர் சேகரிப்பு', 'අනුකරණ ස්වේච්ඡා සේවක එකතු කිරීම'],
  'Simulate Volunteer Acceptance': ['தன்னார்வலர் ஏற்பை மாதிரியாகக் காட்டு', 'ස්වේච්ඡා සේවක පිළිගැනීම අනුකරණය කරන්න'],

  // Pickup status / verification
  'Pickup Request Status': ['சேகரிப்புக் கோரிக்கை நிலை', 'එකතු කිරීමේ ඉල්ලීමේ තත්ත්වය'],
  'Pickup Request Update': ['சேகரிப்புக் கோரிக்கை புதுப்பிப்பு', 'එකතු කිරීමේ ඉල්ලීමේ යාවත්කාලීනය'],
  'Pickup Status': ['சேகரிப்பு நிலை', 'එකතු කිරීමේ තත්ත්වය'],
  'Pickup Summary': ['சேகரிப்புச் சுருக்கம்', 'එකතු කිරීමේ සාරාංශය'],
  'Pickup Verification': ['சேகரிப்புச் சரிபார்ப்பு', 'එකතු කිරීම තහවුරු කිරීම'],
  'Pickup Verification Ready': ['சேகரிப்புச் சரிபார்ப்பு தயார்', 'එකතු කිරීම තහවුරු කිරීමට සූදානම්'],
  'Assigned Volunteer': ['ஒதுக்கப்பட்ட தன்னார்வலர்', 'පවරන ලද ස්වේච්ඡා සේවකයා'],
  'Volunteer Details': ['தன்னார்வலர் விவரங்கள்', 'ස්වේච්ඡා සේවක විස්තර'],
  'Your volunteer': ['உங்கள் தன்னார்வலர்', 'ඔබගේ ස්වේච්ඡා සේවකයා'],
  'Rescue Volunteer': ['மீட்புத் தன்னார்வலர்', 'ගලවා ගැනීමේ ස්වේච්ඡා සේවකයා'],
  'Call Volunteer': ['தன்னார்வலரை அழை', 'ස්වේච්ඡා සේවකයාට අමතන්න'],
  'Authorized Volunteer Contact': ['அங்கீகரிக்கப்பட்ட தன்னார்வலர் தொடர்பு', 'අනුමත ස්වේච්ඡා සේවක සම්බන්ධතාව'],
  'Volunteer Verification': ['தன்னார்வலர் சரிபார்ப்பு', 'ස්වේච්ඡා සේවක තහවුරු කිරීම'],
  'Volunteer Verification (Offline Demo)': ['தன்னார்வலர் சரிபார்ப்பு (ஆஃப்லைன் டெமோ)', 'ස්වේච්ඡා සේවක තහවුරු කිරීම (නොබැඳි ආදර්ශන)'],
  'A volunteer has accepted your donation pickup request.': [
    'உங்கள் நன்கொடைச் சேகரிப்புக் கோரிக்கையை ஒரு தன்னார்வலர் ஏற்றுக்கொண்டார்.',
    'ඔබගේ පරිත්‍යාග එකතු කිරීමේ ඉල්ලීම ස්වේච්ඡා සේවකයෙක් පිළිගත්තා.',
  ],
  'Your volunteer has accepted the request. Use the QR code and OTP during collection.': [
    'உங்கள் தன்னார்வலர் கோரிக்கையை ஏற்றுக்கொண்டார். சேகரிப்பின்போது QR குறியீடு மற்றும் OTP-ஐப் பயன்படுத்துங்கள்.',
    'ඔබගේ ස්වේච්ඡා සේවකයා ඉල්ලීම පිළිගත්තා. එකතු කිරීමේදී QR කේතය සහ OTP භාවිත කරන්න.',
  ],
  'Your pickup QR code and verification code are available.': [
    'உங்கள் சேகரிப்பு QR குறியீடும் சரிபார்ப்புக் குறியீடும் தயார்.',
    'ඔබගේ එකතු කිරීමේ QR කේතය සහ තහවුරු කිරීමේ කේතය ලබා ගත හැක.',
  ],
  'Pickup QR Code': ['சேகரிப்பு QR குறியீடு', 'එකතු කිරීමේ QR කේතය'],
  'Your Pickup QR Code': ['உங்கள் சேகரிப்பு QR குறியீடு', 'ඔබගේ එකතු කිරීමේ QR කේතය'],
  'QR Code': ['QR குறியீடு', 'QR කේතය'],
  'QR Code is ready!': ['QR குறியீடு தயார்!', 'QR කේතය සූදානම්!'],
  'QR Code expired': ['QR குறியீடு காலாவதியானது', 'QR කේතය කල් ඉකුත් විය'],
  'QR Code verified & used': ['QR குறியீடு சரிபார்க்கப்பட்டுப் பயன்படுத்தப்பட்டது', 'QR කේතය තහවුරු කර භාවිත කළා'],
  'Show this QR code to your assigned volunteer during collection.': [
    'சேகரிப்பின்போது இந்த QR குறியீட்டை உங்கள் தன்னார்வலரிடம் காட்டுங்கள்.',
    'එකතු කිරීමේදී මෙම QR කේතය ඔබගේ ස්වේච්ඡා සේවකයාට පෙන්වන්න.',
  ],
  'Show this QR code to your assigned volunteer for pickup verification.': [
    'சேகரிப்புச் சரிபார்ப்புக்கு இந்த QR குறியீட்டை உங்கள் தன்னார்வலரிடம் காட்டுங்கள்.',
    'එකතු කිරීම තහවුරු කිරීමට මෙම QR කේතය ඔබගේ ස්වේච්ඡා සේවකයාට පෙන්වන්න.',
  ],
  'Backup Verification Code': ['மாற்றுச் சரிபார்ப்புக் குறியீடு', 'උපස්ථ තහවුරු කිරීමේ කේතය'],
  'The volunteer can verify this 6-digit code manually.': [
    'தன்னார்வலர் இந்த 6 இலக்கக் குறியீட்டைக் கைமுறையாகச் சரிபார்க்கலாம்.',
    'ස්වේච්ඡා සේවකයාට මෙම ඉලක්කම් 6 කේතය අතින් තහවුරු කළ හැක.',
  ],
  'Single-use code': ['ஒருமுறை மட்டும் பயன்படும் குறியீடு', 'එක් වරක් පමණක් භාවිත කළ හැකි කේතය'],
  'Used (Handover complete)': ['பயன்படுத்தப்பட்டது (ஒப்படைப்பு முடிந்தது)', 'භාවිත කළා (භාර දීම සම්පූර්ණයි)'],
  'Expired': ['காலாவதியானது', 'කල් ඉකුත් විය'],
  'Verified': ['சரிபார்க்கப்பட்டது', 'තහවුරු කළා'],
  'Verification': ['சரிபார்ப்பு', 'තහවුරු කිරීම'],
  'Verification Successful': ['சரிபார்ப்பு வெற்றி', 'තහවුරු කිරීම සාර්ථකයි'],
  'Verify OTP': ['OTP-ஐச் சரிபார்', 'OTP තහවුරු කරන්න'],
  'Verify QR': ['QR-ஐச் சரிபார்', 'QR තහවුරු කරන්න'],
  'Enter 6-digit Pickup OTP': ['6 இலக்க சேகரிப்பு OTP-ஐ உள்ளிடவும்', 'ඉලක්කම් 6 එකතු කිරීමේ OTP ඇතුළත් කරන්න'],
  'Enter the 6-digit pickup OTP to verify handover.': [
    'ஒப்படைப்பைச் சரிபார்க்க 6 இலக்க சேகரிப்பு OTP-ஐ உள்ளிடவும்.',
    'භාර දීම තහවුරු කිරීමට ඉලක්කම් 6 එකතු කිරීමේ OTP ඇතුළත් කරන්න.',
  ],
  'Enter a pickup OTP or verified QR credential.': [
    'சேகரிப்பு OTP அல்லது சரிபார்க்கப்பட்ட QR-ஐ உள்ளிடவும்.',
    'එකතු කිරීමේ OTP හෝ තහවුරු කළ QR ඇතුළත් කරන්න.',
  ],
  'Show Demo OTP (Testing)': ['டெமோ OTP-ஐக் காட்டு (சோதனை)', 'ආදර්ශන OTP පෙන්වන්න (පරීක්ෂණ)'],
  'Confirm Handover': ['ஒப்படைப்பை உறுதிப்படுத்து', 'භාර දීම තහවුරු කරන්න'],
  'Authorized volunteer handover verification.': [
    'அங்கீகரிக்கப்பட்ட தன்னார்வலர் ஒப்படைப்புச் சரிபார்ப்பு.',
    'අනුමත ස්වේච්ඡා සේවක භාර දීම තහවුරු කිරීම.',
  ],
  'Pickup verification failed. No collection was confirmed.': [
    'சேகரிப்புச் சரிபார்ப்பு தோல்வியடைந்தது. எந்தச் சேகரிப்பும் உறுதிப்படுத்தப்படவில்லை.',
    'එකතු කිරීම තහවුරු කිරීම අසාර්ථක විය. කිසිදු එකතු කිරීමක් තහවුරු නොවීය.',
  ],
  'Pickup verification was not accepted.': [
    'சேகரிப்புச் சரிபார்ப்பு ஏற்கப்படவில்லை.',
    'එකතු කිරීම තහවුරු කිරීම පිළිගත්තේ නැත.',
  ],
  'Pickup credentials could not be issued. No credential was fabricated.': [
    'சேகரிப்புச் சான்றுகளை வழங்க முடியவில்லை.',
    'එකතු කිරීමේ අක්තපත්‍ර නිකුත් කළ නොහැකි විය.',
  ],
  'Pickup item binding is unavailable. Verification cannot proceed.': [
    'சேகரிப்புப் பொருள் இணைப்பு கிடைக்கவில்லை. சரிபார்ப்பைத் தொடர முடியாது.',
    'එකතු කිරීමේ භාණ්ඩ සම්බන්ධතාව නොමැත. තහවුරු කිරීම කළ නොහැක.',
  ],
  'No pickup items are bound to this delivery.': [
    'இந்த விநியோகத்துடன் எந்தச் சேகரிப்புப் பொருட்களும் இணைக்கப்படவில்லை.',
    'මෙම බෙදා හැරීමට එකතු කිරීමේ භාණ්ඩ සම්බන්ධ කර නැත.',
  ],
  'No server delivery exists for this pledge. Verification is unavailable.': [
    'இந்த நன்கொடைக்கு விநியோகம் இல்லை. சரிபார்ப்பு கிடைக்காது.',
    'මෙම පරිත්‍යාගයට බෙදා හැරීමක් නොමැත. තහවුරු කිරීම ලබා ගත නොහැක.',
  ],
  'No server delivery exists. Pickup verification is unavailable.': [
    'விநியோகம் இல்லை. சேகரிப்புச் சரிபார்ப்பு கிடைக்காது.',
    'බෙදා හැරීමක් නොමැත. එකතු කිරීම තහවුරු කිරීම ලබා ගත නොහැක.',
  ],
  'Server-issued pickup credentials are unavailable until an accepted backend delivery exists.': [
    'ஏற்கப்பட்ட விநியோகம் இருக்கும் வரை சேகரிப்புச் சான்றுகள் கிடைக்காது.',
    'පිළිගත් බෙදා හැරීමක් ඇති වන තෙක් එකතු කිරීමේ අක්තපත්‍ර ලබා ගත නොහැක.',
  ],
  'Offline demo: Confirm Handover unlocks only after authorized QR or 6-digit OTP verification.': [
    'ஆஃப்லைன் டெமோ: அங்கீகரிக்கப்பட்ட QR அல்லது 6 இலக்க OTP சரிபார்ப்புக்குப் பிறகே ஒப்படைப்பை உறுதிப்படுத்தலாம்.',
    'නොබැඳි ආදර්ශන: අනුමත QR හෝ ඉලක්කම් 6 OTP තහවුරු කිරීමෙන් පසුව පමණක් භාර දීම තහවුරු කළ හැක.',
  ],
  'Pickup coordination is free. Direct dialing is disabled in offline demo mode to protect contact privacy.': [
    'சேகரிப்பு ஒருங்கிணைப்பு இலவசம். தொடர்புத் தனியுரிமைக்காக ஆஃப்லைன் டெமோவில் நேரடி அழைப்பு முடக்கப்பட்டுள்ளது.',
    'එකතු කිරීමේ සම්බන්ධීකරණය නොමිලේ. සම්බන්ධතා පෞද්ගලිකත්වය ආරක්ෂා කිරීමට නොබැඳි ආදර්ශනයේ සෘජු ඇමතුම් අක්‍රියයි.',
  ],
  'Pending verified contact for pickup': ['சேகரிப்புக்கான சரிபார்க்கப்பட்ட தொடர்பு நிலுவையில்', 'එකතු කිරීමට තහවුරු කළ සම්බන්ධතාව පොරොත්තුවෙන්'],
  'Pending verified contact (Offline Demo)': ['சரிபார்க்கப்பட்ட தொடர்பு நிலுவையில் (ஆஃப்லைன் டெமோ)', 'තහවුරු කළ සම්බන්ධතාව පොරොත්තුවෙන් (නොබැඳි ආදර්ශන)'],
  'Verified contact information in My Profile is required for actual pickup coordination.': [
    'உண்மையான சேகரிப்பு ஒருங்கிணைப்புக்கு எனது சுயவிவரத்தில் சரிபார்க்கப்பட்ட தொடர்பு விவரம் அவசியம்.',
    'සැබෑ එකතු කිරීමේ සම්බන්ධීකරණයට මගේ පැතිකඩේ තහවුරු කළ සම්බන්ධතා තොරතුරු අවශ්‍යයි.',
  ],
  'Shared with the volunteer who collects your donation.': [
    'உங்கள் நன்கொடையைச் சேகரிக்கும் தன்னார்வலருடன் பகிரப்படும்.',
    'ඔබගේ පරිත්‍යාගය එකතු කරන ස්වේච්ඡා සේවකයා සමඟ බෙදා ගැනේ.',
  ],
  'Relief pick-up van (Demo)': ['நிவாரணச் சேகரிப்பு வாகனம் (டெமோ)', 'සහන එකතු කිරීමේ වෑන් රථය (ආදර්ශන)'],
  'Demo Map': ['டெமோ வரைபடம்', 'ආදර්ශන සිතියම'],
  '2.4 km away (Demo) • Example Location Only': [
    '2.4 கி.மீ தொலைவில் (டெமோ) • உதாரண இடம் மட்டும்',
    'කි.මී. 2.4 ක් දුරින් (ආදර්ශන) • උදාහරණ ස්ථානයක් පමණි',
  ],
  'Get directions (Disabled for Unverified Centres)': [
    'வழிகாட்டல் (சரிபார்க்கப்படாத மையங்களுக்கு முடக்கப்பட்டது)',
    'මාර්ගෝපදේශ (තහවුරු නොකළ මධ්‍යස්ථාන සඳහා අක්‍රියයි)',
  ],
  'Add a valid mobile number in your donor profile ': [
    'உங்கள் நன்கொடையாளர் சுயவிவரத்தில் சரியான கைபேசி எண்ணைச் சேர்க்கவும் ',
    'ඔබගේ පරිත්‍යාගශීලී පැතිකඩට වලංගු ජංගම අංකයක් එක් කරන්න ',
  ],
  'Add a valid phone number in your donor profile ': [
    'உங்கள் நன்கொடையாளர் சுயவிவரத்தில் சரியான தொலைபேசி எண்ணைச் சேர்க்கவும் ',
    'ඔබගේ පරිත්‍යාගශීලී පැතිකඩට වලංගු දුරකථන අංකයක් එක් කරන්න ',
  ],
  '(Profile → Edit Profile) first.': ['(சுயவிவரம் → சுயவிவரத்தைத் திருத்து) முதலில்.', '(පැතිකඩ → පැතිකඩ සංස්කරණය) පළමුව.'],
  '(Profile → Edit Profile). The volunteer needs it to reach you.': [
    '(சுயவிவரம் → சுயவிவரத்தைத் திருத்து). தன்னார்வலர் உங்களைத் தொடர்பு கொள்ள இது தேவை.',
    '(පැතිකඩ → පැතිකඩ සංස්කරණය). ස්වේච්ඡා සේවකයාට ඔබව සම්බන්ධ කර ගැනීමට එය අවශ්‍යයි.',
  ],

  // Collection camera
  'Collection Camera': ['சேகரிப்புக் கேமரா', 'එකතු කිරීමේ කැමරාව'],
  'Collection Photo': ['சேகரிப்புப் புகைப்படம்', 'එකතු කිරීමේ ඡායාරූපය'],
  'Add Collection Photo': ['சேகரிப்புப் புகைப்படத்தைச் சேர்', 'එකතු කිරීමේ ඡායාරූපය එක් කරන්න'],
  'Add a photo of the donation items during handover.': [
    'ஒப்படைப்பின்போது நன்கொடைப் பொருட்களின் புகைப்படத்தைச் சேர்க்கவும்.',
    'භාර දීමේදී පරිත්‍යාග භාණ්ඩවල ඡායාරූපයක් එක් කරන්න.',
  ],
  'Donor consents to capturing donation items (avoid personal faces).': [
    'நன்கொடைப் பொருட்களைப் படம் எடுக்க நன்கொடையாளர் சம்மதிக்கிறார் (முகங்களைத் தவிர்க்கவும்).',
    'පරිත්‍යාග භාණ්ඩ ඡායාරූප ගැනීමට පරිත්‍යාගශීලියා එකඟයි (පුද්ගල මුහුණු වළක්වන්න).',
  ],
  'Please confirm donor consent to capture donation items first.': [
    'முதலில் நன்கொடையாளர் சம்மதத்தை உறுதிப்படுத்தவும்.',
    'කරුණාකර පළමුව පරිත්‍යාගශීලියාගේ එකඟතාව තහවුරු කරන්න.',
  ],
  'Take Photo': ['புகைப்படம் எடு', 'ඡායාරූපයක් ගන්න'],
  'Capture a photo': ['புகைப்படம் எடுக்கவும்', 'ඡායාරූපයක් ගන්න'],
  'Retake': ['மீண்டும் எடு', 'නැවත ගන්න'],
  'View Photo': ['புகைப்படத்தைப் பார்', 'ඡායාරූපය බලන්න'],
  'Flip Camera': ['கேமராவை மாற்று', 'කැමරාව මාරු කරන්න'],
  'Only one camera available': ['ஒரு கேமரா மட்டுமே உள்ளது', 'එක් කැමරාවක් පමණක් ඇත'],
  'Failed to capture photo. Please try again.': ['புகைப்படம் எடுக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.', 'ඡායාරූපය ගැනීමට නොහැකි විය. නැවත උත්සාහ කරන්න.'],
  'Unable to start camera preview.': ['கேமரா முன்னோட்டத்தைத் தொடங்க முடியவில்லை.', 'කැමරා පෙරදසුන ආරම්භ කළ නොහැක.'],
  'Camera access is unavailable or permission was denied.': [
    'கேமரா அணுகல் இல்லை அல்லது அனுமதி மறுக்கப்பட்டது.',
    'කැමරා ප්‍රවේශය නොමැත හෝ අවසරය ප්‍රතික්ෂේප විය.',
  ],
  'Camera permission denied or camera is unavailable.': [
    'கேமரா அனுமதி மறுக்கப்பட்டது அல்லது கேமரா இல்லை.',
    'කැමරා අවසරය ප්‍රතික්ෂේප විය හෝ කැමරාව නොමැත.',
  ],
  'No camera detected or camera permission was denied.': [
    'கேமரா கண்டறியப்படவில்லை அல்லது அனுமதி மறுக்கப்பட்டது.',
    'කැමරාවක් හමු නොවීය හෝ අවසරය ප්‍රතික්ෂේප විය.',
  ],
  'AI-generated image': ['AI உருவாக்கிய படம்', 'AI මගින් සෑදූ රූපය'],

  // Notifications
  'Mark all as read': ['அனைத்தையும் படித்ததாகக் குறி', 'සියල්ල කියවූ ලෙස සලකුණු කරන්න'],
  'Your donation updates and relief alerts will appear here.': [
    'உங்கள் நன்கொடை புதுப்பிப்புகளும் நிவாரண எச்சரிக்கைகளும் இங்கே தோன்றும்.',
    'ඔබගේ පරිත්‍යාග යාවත්කාලීන සහ සහන ඇඟවීම් මෙහි දිස් වේ.',
  ],
  'Demo notification — create a pickup donation to open live verification.': [
    'டெமோ அறிவிப்பு — நேரடிச் சரிபார்ப்புக்கு ஒரு சேகரிப்பு நன்கொடையை உருவாக்குங்கள்.',
    'ආදර්ශන දැනුම්දීම — සජීවී තහවුරු කිරීම සඳහා එකතු කිරීමේ පරිත්‍යාගයක් සාදන්න.',
  ],
  'Just now': ['இப்போது', 'දැන්'],
  '1 minute ago': ['1 நிமிடம் முன்', 'මිනිත්තු 1 කට පෙර'],
  '1 hour ago': ['1 மணி நேரம் முன்', 'පැය 1 කට පෙර'],
  'Yesterday': ['நேற்று', 'ඊයේ'],
  'Donation updates': ['நன்கொடை புதுப்பிப்புகள்', 'පරිත්‍යාග යාවත්කාලීන'],
  'Need alerts': ['தேவை எச்சரிக்கைகள்', 'අවශ්‍යතා ඇඟවීම්'],
  'Notification Preferences': ['அறிவிப்பு விருப்பங்கள்', 'දැනුම්දීම් මනාප'],
  'Notification preferences': ['அறிவிப்பு விருப்பங்கள்', 'දැනුම්දීම් මනාප'],
  'Notifications off': ['அறிவிப்புகள் முடக்கம்', 'දැනුම්දීම් අක්‍රියයි'],

  // Donor profile
  'Edit Profile': ['சுயவிவரத்தைத் திருத்து', 'පැතිකඩ සංස්කරණය කරන්න'],
  'Save Changes': ['மாற்றங்களைச் சேமி', 'වෙනස්කම් සුරකින්න'],
  'Full Name': ['முழுப் பெயர்', 'සම්පූර්ණ නම'],
  'Your full name': ['உங்கள் முழுப் பெயர்', 'ඔබගේ සම්පූර්ණ නම'],
  'Contact Number': ['தொடர்பு எண்', 'සම්බන්ධතා අංකය'],
  'Contact number': ['தொடர்பு எண்', 'සම්බන්ධතා අංකය'],
  'Mobile Number': ['கைபேசி எண்', 'ජංගම අංකය'],
  'Mobile or Email': ['கைபேசி அல்லது மின்னஞ்சல்', 'ජංගම හෝ විද්‍යුත් තැපෑල'],
  'Password': ['கடவுச்சொல்', 'මුරපදය'],
  'Personal Address': ['தனிப்பட்ட முகவரி', 'පෞද්ගලික ලිපිනය'],
  'Not added yet': ['இன்னும் சேர்க்கப்படவில்லை', 'තවම එක් කර නැත'],
  'Language': ['மொழி', 'භාෂාව'],
  'Select Language': ['மொழியைத் தேர்ந்தெடுக்கவும்', 'භාෂාව තෝරන්න'],
  'Tamil': ['தமிழ்', 'දෙමළ'],
  'Sinhala': ['சிங்களம்', 'සිංහල'],
  'Change Profile Photo': ['சுயவிவரப் படத்தை மாற்று', 'පැතිකඩ ඡායාරූපය වෙනස් කරන්න'],
  'Photo change requires account verification. Not available in offline mode.': [
    'புகைப்படம் மாற்ற கணக்குச் சரிபார்ப்பு தேவை. ஆஃப்லைன் நிலையில் கிடைக்காது.',
    'ඡායාරූපය වෙනස් කිරීමට ගිණුම් තහවුරු කිරීම අවශ්‍යයි. නොබැඳි ප්‍රකාරයේ ලබා ගත නොහැක.',
  ],
  'Could not update your account. Please try again.': [
    'உங்கள் கணக்கைப் புதுப்பிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
    'ඔබගේ ගිණුම යාවත්කාලීන කළ නොහැකි විය. නැවත උත්සාහ කරන්න.',
  ],

  // Donor sign-in (demo)
  'Donor Sign In': ['நன்கொடையாளர் உள்நுழைவு', 'පරිත්‍යාගශීලී පිවිසුම'],
  'Donor Registration': ['நன்கொடையாளர் பதிவு', 'පරිත්‍යාගශීලී ලියාපදිංචිය'],
  'Sign In': ['உள்நுழை', 'පිවිසෙන්න'],
  'Register': ['பதிவு செய்', 'ලියාපදිංචි වන්න'],
  'Sign In (Disabled in Demo)': ['உள்நுழை (டெமோவில் முடக்கப்பட்டது)', 'පිවිසෙන්න (ආදර්ශනයේ අක්‍රියයි)'],
  'Register (Disabled in Demo)': ['பதிவு செய் (டெமோவில் முடக்கப்பட்டது)', 'ලියාපදිංචි වන්න (ආදර්ශනයේ අක්‍රියයි)'],
  'Continue in Demo Mode (No Sign-In Required)': [
    'டெமோ நிலையில் தொடரவும் (உள்நுழைவு தேவையில்லை)',
    'ආදර්ශන ප්‍රකාරයේ දිගටම යන්න (පිවිසුම අවශ්‍ය නැත)',
  ],

  // Districts
  'Ampara': ['அம்பாறை', 'අම්පාර'],
  'Anuradhapura': ['அனுராதபுரம்', 'අනුරාධපුරය'],
  'Badulla': ['பதுளை', 'බදුල්ල'],
  'Batticaloa': ['மட்டக்களப்பு', 'මඩකලපුව'],
  'Colombo': ['கொழும்பு', 'කොළඹ'],
  'Galle': ['காலி', 'ගාල්ල'],
  'Gampaha': ['கம்பஹா', 'ගම්පහ'],
  'Hambantota': ['அம்பாந்தோட்டை', 'හම්බන්තොට'],
  'Jaffna': ['யாழ்ப்பாணம்', 'යාපනය'],
  'Kalutara': ['களுத்துறை', 'කළුතර'],
  'Kandy': ['கண்டி', 'මහනුවර'],
  'Kegalle': ['கேகாலை', 'කෑගල්ල'],
  'Kilinochchi': ['கிளிநொச்சி', 'කිලිනොච්චිය'],
  'Kurunegala': ['குருணாகல்', 'කුරුණෑගල'],
  'Mannar': ['மன்னார்', 'මන්නාරම'],
  'Matale': ['மாத்தளை', 'මාතලේ'],
  'Matara': ['மாத்தறை', 'මාතර'],
  'Monaragala': ['மொணராகலை', 'මොණරාගල'],
  'Mullaitivu': ['முல்லைத்தீவு', 'මුලතිව්'],
  'Nuwara Eliya': ['நுவரெலியா', 'නුවරඑළිය'],
  'Polonnaruwa': ['பொலன்னறுவை', 'පොළොන්නරුව'],
  'Puttalam': ['புத்தளம்', 'පුත්තලම'],
  'Ratnapura': ['இரத்தினபுரி', 'රත්නපුර'],
  'Trincomalee': ['திருகோணமலை', 'ත්‍රිකුණාමලය'],
  'Vavuniya': ['வவுனியா', 'වවුනියාව'],
};
