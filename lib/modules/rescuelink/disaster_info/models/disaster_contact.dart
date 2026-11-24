import 'package:aran/core/constants/app_constants.dart';

/// Represents the type of visual emblem displayed on a disaster contact card.
enum DisasterEmblemType {
  /// Disaster Management Centre (DMC) emergency shield/crest emblem.
  dmc,

  /// Department of Meteorology weather cloud with rain & lightning.
  meteorology,

  /// Department of Irrigation dam with water reservoir.
  irrigation,
}

/// Data model representing an official Sri Lankan disaster management contact.
class DisasterContact {
  /// Ordinal identifier or prefix, e.g. "1."
  final String index;

  /// Official name of the government department or centre.
  final String name;

  /// Description of the organization's disaster-related scope.
  final String description;

  /// Phone number displayed to the user.
  final String displayPhone;

  /// Normalized phone number passed to the tel: dialer URI.
  final String dialNumber;

  /// Verified official government website URL.
  final String websiteUrl;

  /// Asset path to the organization's official logo image.
  final String logoAsset;

  /// Type of emblem displayed on the card (used as fallback).
  final DisasterEmblemType emblemType;

  /// Optional contextual note (e.g. 24/7 hotline confirmation).
  final String? note;

  const DisasterContact({
    required this.index,
    required this.name,
    required this.description,
    required this.displayPhone,
    required this.dialNumber,
    required this.websiteUrl,
    required this.logoAsset,
    required this.emblemType,
    this.note,
  });

  /// Full formatted title, e.g. "1. Disaster Management Centre (DMC)"
  String get fullTitle => '$index $name';

  /// Default verified disaster contacts following official Sri Lankan sources.
  static const List<DisasterContact> defaultContacts = [
    DisasterContact(
      index: '1.',
      name: 'Disaster Management Centre (DMC)',
      description: 'Emergency coordination and disaster response.',
      displayPhone: '117',
      dialNumber: '117',
      websiteUrl: 'https://www.dmc.gov.lk',
      logoAsset: RescueLinkAssets.dmcLogo,
      emblemType: DisasterEmblemType.dmc,
      note: '24/7 National Disaster Emergency Hotline',
    ),
    DisasterContact(
      index: '2.',
      name: 'Department of Meteorology',
      description: 'Weather forecasts, warnings and advisories.',
      displayPhone: '+94 11 269 4847',
      dialNumber: '+94112694847',
      websiteUrl: 'http://www.meteo.gov.lk',
      logoAsset: RescueLinkAssets.meteorologyLogo,
      emblemType: DisasterEmblemType.meteorology,
      note: '24/7 National Meteorological Centre forecasting hotline',
    ),
    DisasterContact(
      index: '3.',
      name: 'Department of Irrigation',
      description: 'Flood updates and reservoir water levels.',
      displayPhone: '+94 11 258 4984',
      dialNumber: '+94112584984',
      websiteUrl: 'https://www.irrigation.gov.lk',
      logoAsset: RescueLinkAssets.irrigationLogo,
      emblemType: DisasterEmblemType.irrigation,
      note: 'Director General of Irrigation / Flood Monitoring division',
    ),
  ];
}
