import '../models/transport_fee_model.dart';

/// Repository managing provider transport fee settings and persistence.
///
/// In the current NearFix architecture, local session storage provides
/// simulated persistence across screen reopenings and transitions.
/// In production, this will synchronize with the NearFix Provider Settings API.
class TransportFeeRepository {
  TransportFeeRepository._();

  static final TransportFeeRepository instance = TransportFeeRepository._();

  /// Flag indicating simulated in-memory persistence when backend sync is pending.
  static const bool isBackendSyncSimulated = true;

  /// In-memory persistence keyed by provider ID to ensure provider isolation.
  static final Map<String, TransportFeeSettings> _settingsStore = {
    'default_provider': const TransportFeeSettings(
      providerId: 'default_provider',
      feeType: TransportFeeType.free,
      fixedFee: 350.0,
      baseFee: 200.0,
      chargePerKm: 50.0,
    ),
    'ravi_ac_01': const TransportFeeSettings(
      providerId: 'ravi_ac_01',
      feeType: TransportFeeType.distanceBased,
      fixedFee: 400.0,
      baseFee: 250.0,
      chargePerKm: 60.0,
    ),
  };

  /// Retrieves the transport fee settings for a specific provider.
  TransportFeeSettings getSettings(String providerId) {
    if (!_settingsStore.containsKey(providerId)) {
      _settingsStore[providerId] = TransportFeeSettings(
        providerId: providerId,
        feeType: TransportFeeType.free,
        fixedFee: 350.0,
        baseFee: 200.0,
        chargePerKm: 50.0,
      );
    }
    return _settingsStore[providerId]!;
  }

  /// Saves transport fee settings for a provider.
  Future<bool> saveSettings(TransportFeeSettings settings) async {
    _settingsStore[settings.providerId] = settings;
    return true;
  }

  /// Calculates the transport fee for a provider and a given travel distance.
  double calculateTransportFee({
    required String providerId,
    required double distanceKm,
  }) {
    final settings = getSettings(providerId);
    return settings.calculateFee(distanceKm);
  }

  /// Resets the store to default demonstration state.
  static void reset() {
    _settingsStore.clear();
    _settingsStore['default_provider'] = const TransportFeeSettings(
      providerId: 'default_provider',
      feeType: TransportFeeType.free,
      fixedFee: 350.0,
      baseFee: 200.0,
      chargePerKm: 50.0,
    );
    _settingsStore['ravi_ac_01'] = const TransportFeeSettings(
      providerId: 'ravi_ac_01',
      feeType: TransportFeeType.distanceBased,
      fixedFee: 400.0,
      baseFee: 250.0,
      chargePerKm: 60.0,
    );
  }
}
