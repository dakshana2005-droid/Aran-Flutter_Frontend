import 'package:flutter/material.dart';

import '../../../../l10n/nearfix_localizations.dart';
import '../controllers/booking_rating_controller.dart';
import '../models/booking_rating.dart';

/// English source text for every label of the "Rate Your Experience" card.
///
/// Translations:
/// - Tamil uses the existing NearFix customer mechanism: the entries live in
///   `_customerTamil` (`lib/l10n/nearfix_customer_strings.dart`) and are read
///   through [NearFixCustomerText] and `context.customerLabel`.
/// - Sinhala: the NearFix customer language preference does not offer
///   Sinhala yet and that mechanism has no Sinhala table, so the Sinhala text
///   is kept in [bookingRatingSinhala] and is used whenever the customer
///   locale is `si`.
class BookingRatingStrings {
  BookingRatingStrings._();

  static const title = 'Rate Your Experience';
  static const subtitle = 'How was your service?';

  /// `{provider}` is replaced with the provider's name after translation.
  static const subtitleWithProvider = 'How was your service with {provider}?';
  static const providerPlaceholder = '{provider}';
  static const checking = 'Checking review status...';
  static const loadError = BookingRatingController.loadErrorMessage;
  static const submitError = BookingRatingController.submitErrorMessage;
  static const reviewTooLong = BookingRatingController.reviewTooLongMessage;
  static const tryAgain = 'Try Again';
  static const unavailable = 'Rating is not available for this booking yet.';
  static const tapToRate = 'Tap a star to rate';
  static const reviewHint = 'Write a review (optional)';
  static const submit = 'Submit Review';
  static const skip = 'Skip for Now';
  static const thankYou = 'Thank you for your review!';
  static const thankYouDetail =
      'Your feedback helps other customers choose trusted providers.';
  static const pendingPublish =
      "It will appear on the provider's profile once it is published.";
  static const alreadyReviewed = 'You have already reviewed this booking.';
  static const skipped = 'Rating skipped for now.';
  static const rateNow = 'Rate Now';

  /// Accessible "N out of 5" label for a star value.
  static String outOfFive(int stars) =>
      '$stars out of ${BookingRatingScale.maxStars}';

  /// Every label the card can show, for translation checks.
  static final List<String> all = List.unmodifiable([
    title,
    subtitle,
    subtitleWithProvider,
    checking,
    loadError,
    submitError,
    reviewTooLong,
    tryAgain,
    unavailable,
    tapToRate,
    reviewHint,
    submit,
    skip,
    thankYou,
    thankYouDetail,
    pendingPublish,
    alreadyReviewed,
    skipped,
    rateNow,
    ...BookingRatingScale.descriptions,
    for (
      var stars = BookingRatingScale.minStars;
      stars <= BookingRatingScale.maxStars;
      stars++
    )
      outOfFive(stars),
  ]);
}

/// Sinhala text for the rating card, keyed by the English source text.
const Map<String, String> bookingRatingSinhala = {
  BookingRatingStrings.title: 'ඔබේ අත්දැකීම ශ්‍රේණිගත කරන්න',
  BookingRatingStrings.subtitle: 'ඔබේ සේවාව කෙසේ විය?',
  BookingRatingStrings.subtitleWithProvider:
      '{provider} ලබා දුන් සේවාව කෙසේ විය?',
  BookingRatingStrings.checking: 'සමාලෝචන තත්ත්වය පරීක්ෂා කරමින්...',
  BookingRatingStrings.loadError:
      'සමාලෝචන තත්ත්වය පරීක්ෂා කළ නොහැකි විය. කරුණාකර නැවත උත්සාහ කරන්න.',
  BookingRatingStrings.submitError:
      'ඔබේ සමාලෝචනය ඉදිරිපත් කළ නොහැකි විය. කරුණාකර නැවත උත්සාහ කරන්න.',
  BookingRatingStrings.reviewTooLong:
      'ඔබේ සමාලෝචනය අක්ෂර ${BookingRatingScale.maxReviewLength}ක් හෝ ඊට අඩු විය යුතුය.',
  BookingRatingStrings.tryAgain: 'නැවත උත්සාහ කරන්න',
  BookingRatingStrings.unavailable:
      'මෙම වෙන්කිරීම සඳහා ශ්‍රේණිගත කිරීම තවම ලබා ගත නොහැක.',
  BookingRatingStrings.tapToRate: 'ශ්‍රේණිගත කිරීමට තරුවක් තට්ටු කරන්න',
  BookingRatingStrings.reviewHint: 'සමාලෝචනයක් ලියන්න (අත්‍යවශ්‍ය නොවේ)',
  BookingRatingStrings.submit: 'සමාලෝචනය ඉදිරිපත් කරන්න',
  BookingRatingStrings.skip: 'දැනට මඟ හරින්න',
  BookingRatingStrings.thankYou: 'ඔබේ සමාලෝචනයට ස්තූතියි!',
  BookingRatingStrings.thankYouDetail: 'ඔබේ ප්‍රතිචාරය අනෙකුත් පාරිභෝගිකයින්ට විශ්වාසදායී සේවා සපයන්නන් තෝරා ගැනීමට උපකාරී වේ.',
  BookingRatingStrings.pendingPublish:
      'එය ප්‍රකාශයට පත් කළ පසු සේවා සපයන්නාගේ පැතිකඩෙහි දිස්වනු ඇත.',
  BookingRatingStrings.alreadyReviewed:
      'ඔබ දැනටමත් මෙම වෙන්කිරීම සමාලෝචනය කර ඇත.',
  BookingRatingStrings.skipped: 'ශ්‍රේණිගත කිරීම දැනට මඟ හරින ලදී.',
  BookingRatingStrings.rateNow: 'දැන් ශ්‍රේණිගත කරන්න',
  'Very Poor': 'ඉතා දුර්වලයි',
  'Poor': 'දුර්වලයි',
  'Average': 'සාමාන්‍යයි',
  'Good': 'හොඳයි',
  'Excellent': 'විශිෂ්ටයි',
  '1 out of 5': '5න් 1',
  '2 out of 5': '5න් 2',
  '3 out of 5': '5න් 3',
  '4 out of 5': '5න් 4',
  '5 out of 5': '5න් 5',
};

bool _isSinhala(BuildContext context) =>
    NearFixCustomerLocaleScope.of(context).value.languageCode == 'si';

/// [english] in the current NearFix customer language: Sinhala from
/// [bookingRatingSinhala], otherwise the existing customer mechanism
/// (Tamil or English). Unknown text, such as a server message, stays as is.
String bookingRatingLabel(BuildContext context, String english) =>
    _isSinhala(context)
    ? bookingRatingSinhala[english] ?? english
    : context.customerLabel(english);

/// The card's subtitle, naming the provider when known.
String bookingRatingSubtitle(BuildContext context, String providerName) {
  final name = providerName.trim();
  if (name.isEmpty) {
    return bookingRatingLabel(context, BookingRatingStrings.subtitle);
  }
  return bookingRatingLabel(
    context,
    BookingRatingStrings.subtitleWithProvider,
  ).replaceAll(BookingRatingStrings.providerPlaceholder, name);
}

/// A fixed rating-card label in the current NearFix customer language.
class BookingRatingText extends StatelessWidget {
  const BookingRatingText(
    this.english, {
    super.key,
    this.style,
    this.textAlign,
  });

  final String english;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    if (!_isSinhala(context)) {
      return NearFixCustomerText(english, style: style, textAlign: textAlign);
    }
    return Text(
      bookingRatingSinhala[english] ?? english,
      locale: const Locale('si'),
      style: style,
      textAlign: textAlign,
    );
  }
}
