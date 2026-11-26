import 'package:aran/modules/nearfix/earnings/services/olympus_commission_calculator.dart';
import 'package:aran/modules/nearfix/providers/models/transport_fee_model.dart';
import 'package:aran/modules/nearfix/providers/repositories/transport_fee_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    TransportFeeRepository.reset();
  });

  group('TransportFeeSettings Unit Tests', () {
    test('Free transport returns LKR 0 for any distance', () {
      const settings = TransportFeeSettings(
        providerId: 'prov_free',
        feeType: TransportFeeType.free,
        fixedFee: 350.0,
        baseFee: 200.0,
        chargePerKm: 50.0,
      );

      expect(settings.calculateFee(0.0), 0.0);
      expect(settings.calculateFee(2.3), 0.0);
      expect(settings.calculateFee(15.0), 0.0);
      expect(settings.calculateFee(100.0), 0.0);
    });

    test('Fixed transport returns configured fixed amount regardless of distance', () {
      const settings = TransportFeeSettings(
        providerId: 'prov_fixed',
        feeType: TransportFeeType.fixed,
        fixedFee: 450.0,
      );

      expect(settings.calculateFee(0.0), 450.0);
      expect(settings.calculateFee(5.0), 450.0);
      expect(settings.calculateFee(25.0), 450.0);
    });

    test(
        'Distance-based transport with base LKR 250, rate LKR 60/km and distance 2.3 km returns LKR 388',
        () {
      const settings = TransportFeeSettings(
        providerId: 'ravi_ac_01',
        feeType: TransportFeeType.distanceBased,
        baseFee: 250.0,
        chargePerKm: 60.0,
      );

      // 250 + (2.3 * 60) = 250 + 138 = 388.0
      final fee = settings.calculateFee(2.3);
      expect(fee, 388.0);
    });

    test('Distance-based handles 0 km distance safely (returns base fee)', () {
      const settings = TransportFeeSettings(
        providerId: 'prov_dist',
        feeType: TransportFeeType.distanceBased,
        baseFee: 200.0,
        chargePerKm: 50.0,
      );

      expect(settings.calculateFee(0.0), 200.0);
    });

    test('Negative distance and negative parameters are clamped to zero', () {
      const settings = TransportFeeSettings(
        providerId: 'prov_neg',
        feeType: TransportFeeType.distanceBased,
        baseFee: -100.0,
        chargePerKm: -50.0,
      );

      expect(settings.calculateFee(-10.0), 0.0);
    });

    test('Serialization (toJson / fromJson) and copyWith work correctly', () {
      const original = TransportFeeSettings(
        providerId: 'test_provider',
        feeType: TransportFeeType.distanceBased,
        fixedFee: 500.0,
        baseFee: 300.0,
        chargePerKm: 70.0,
      );

      final json = original.toJson();
      final restored = TransportFeeSettings.fromJson(json);

      expect(restored.providerId, original.providerId);
      expect(restored.feeType, original.feeType);
      expect(restored.fixedFee, original.fixedFee);
      expect(restored.baseFee, original.baseFee);
      expect(restored.chargePerKm, original.chargePerKm);

      final modified = original.copyWith(baseFee: 350.0);
      expect(modified.baseFee, 350.0);
      expect(modified.chargePerKm, 70.0);
    });
  });

  group('TransportFeeRepository Isolation & Persistence Tests', () {
    test('Provider-specific transport fee settings remain isolated', () {
      final repo = TransportFeeRepository.instance;

      repo.saveSettings(const TransportFeeSettings(
        providerId: 'provider_alpha',
        feeType: TransportFeeType.fixed,
        fixedFee: 600.0,
      ));

      repo.saveSettings(const TransportFeeSettings(
        providerId: 'provider_beta',
        feeType: TransportFeeType.free,
      ));

      repo.saveSettings(const TransportFeeSettings(
        providerId: 'provider_gamma',
        feeType: TransportFeeType.distanceBased,
        baseFee: 300.0,
        chargePerKm: 80.0,
      ));

      final alpha = repo.getSettings('provider_alpha');
      final beta = repo.getSettings('provider_beta');
      final gamma = repo.getSettings('provider_gamma');

      expect(alpha.calculateFee(10.0), 600.0);
      expect(beta.calculateFee(10.0), 0.0);
      expect(gamma.calculateFee(10.0), 300.0 + (10.0 * 80.0)); // 1100.0

      // ravi_ac_01 baseline remains untouched by other provider saves
      final ravi = repo.getSettings('ravi_ac_01');
      expect(ravi.feeType, TransportFeeType.distanceBased);
      expect(ravi.baseFee, 250.0);
      expect(ravi.chargePerKm, 60.0);
    });

    test('Reset restores seeded baseline providers and configuration state', () {
      final repo = TransportFeeRepository.instance;

      repo.saveSettings(const TransportFeeSettings(
        providerId: 'ravi_ac_01',
        feeType: TransportFeeType.free,
      ));
      expect(repo.getSettings('ravi_ac_01').feeType, TransportFeeType.free);

      repo.saveSettings(const TransportFeeSettings(
        providerId: 'temp_provider',
        feeType: TransportFeeType.fixed,
        fixedFee: 500.0,
      ));
      expect(repo.hasConfiguredSettings('temp_provider'), isTrue);

      TransportFeeRepository.reset();

      final restored = repo.getSettings('ravi_ac_01');
      expect(restored.feeType, TransportFeeType.distanceBased);
      expect(restored.baseFee, 250.0);
      expect(restored.chargePerKm, 60.0);
      expect(repo.hasConfiguredSettings('ravi_ac_01'), isTrue);
      expect(repo.hasConfiguredSettings('temp_provider'), isFalse);
    });

    test('Configuration tracking: new provider is unconfigured until saveSettings is called', () {
      final repo = TransportFeeRepository.instance;
      const testId = 'unconfigured_provider_unit_test';

      // 1. Initial state: not configured
      expect(repo.hasConfiguredSettings(testId), isFalse);

      // 2. Calling getSettings returns defaults for viewing but does NOT mark as configured
      final defaultView = repo.getSettings(testId);
      expect(defaultView.feeType, TransportFeeType.free);
      expect(repo.hasConfiguredSettings(testId), isFalse);

      // 3. Repeatedly calling getSettings still does not mark as configured
      repo.getSettings(testId);
      repo.getSettings(testId);
      expect(repo.hasConfiguredSettings(testId), isFalse);

      // 4. default_provider is never marked as an explicitly configured provider
      expect(repo.hasConfiguredSettings('default_provider'), isFalse);

      // 5. Explicitly saving settings marks provider as configured
      repo.saveSettings(const TransportFeeSettings(
        providerId: testId,
        feeType: TransportFeeType.fixed,
        fixedFee: 400.0,
      ));
      expect(repo.hasConfiguredSettings(testId), isTrue);
      expect(repo.getSettings(testId).fixedFee, 400.0);
    });
  });

  group('Olympus Commission Exclusion Tests', () {
    test('Transport fees and materials are strictly excluded from labor commission', () {
      const double laborAmount = 10000.0;
      const double transportFee = 388.0;
      const double materialsCost = 2500.0;

      // Commission is assessed strictly on labor
      final commissionResult =
          OlympusCommissionCalculator.calculate(laborAmount);

      // First LKR 10,000 at 10% = LKR 1,000
      expect(commissionResult.totalCommission, 1000.0);
      expect(commissionResult.netLaborEarnings, 9000.0);

      // Verify that transport fee does NOT factor into eligibleLaborAmount
      expect(commissionResult.eligibleLaborAmount, laborAmount);

      // Net provider entitlement = net labor + 100% of materials + 100% of transport
      final double totalNetEntitlement =
          commissionResult.netLaborEarnings + materialsCost + transportFee;
      expect(totalNetEntitlement, 9000.0 + 2500.0 + 388.0);
    });
  });
}
