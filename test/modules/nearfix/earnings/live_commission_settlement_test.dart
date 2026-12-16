import 'package:aran/modules/nearfix/earnings/models/earnings_models.dart';
import 'package:aran/modules/nearfix/earnings/services/demo_earnings_store.dart';
import 'package:aran/modules/nearfix/home/repositories/nearfix_provider_api_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Backend with two paid cash jobs, LKR 250 commission each, none collected.
class _FakeProviderApi extends Fake implements NearFixProviderApiRepository {
  @override
  Future<List<Map<String, dynamic>>> getEarningsHistory({
    CancelToken? cancelToken,
  }) async => [
    for (final id in ['job-a-000001', 'job-b-000002'])
      {
        'paymentId': 'pay-$id',
        'jobId': id,
        'method': 'Cash',
        'status': 'Paid',
        'isSimulated': false,
        'labourLkr': 2500,
        'transportLkr': 0,
        'totalLkr': 2500,
        'commissionLkr': 250,
        'paidAtUtc': '2026-12-16T10:00:00Z',
        'createdAtUtc': '2026-12-16T09:00:00Z',
      },
  ];

  @override
  Future<List<Map<String, dynamic>>> getCommissionHistory({
    CancelToken? cancelToken,
  }) async => [
    for (final id in ['job-a-000001', 'job-b-000002'])
      {
        'jobId': id,
        'paymentId': 'pay-$id',
        'commissionDueLkr': 250,
        'deductedLkr': 0,
        'outstandingLkr': 250,
      },
  ];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DemoEarningsStore.reset();
  });
  tearDown(DemoEarningsStore.reset);

  test('Settle Now moves outstanding to collected and survives a refresh', () async {
    final api = _FakeProviderApi();
    await DemoEarningsStore.syncFromBackend(api);
    expect(DemoEarningsStore.totalCommissionOutstanding, 500);
    expect(DemoEarningsStore.totalCommissionCollected, 0);

    DemoEarningsStore.recordSettlement(amount: 500, method: 'Bank Transfer');
    expect(DemoEarningsStore.totalCommissionOutstanding, 0);
    expect(DemoEarningsStore.totalCommissionCollected, 500);
    expect(
      DemoEarningsStore.settlements.every((s) => s.status == 'Simulated'),
      isTrue,
    );

    // Let the settlement be saved, then re-read the backend (Earnings opens).
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await DemoEarningsStore.syncFromBackend(api);
    expect(DemoEarningsStore.totalCommissionOutstanding, 0);
    expect(DemoEarningsStore.totalCommissionCollected, 500);
    expect(
      DemoEarningsStore.records.every(
        (r) => r.commissionSettlementStatus == CommissionSettlementStatus.settled,
      ),
      isTrue,
    );
  });

  test('a partial settlement stays partial after a refresh', () async {
    final api = _FakeProviderApi();
    await DemoEarningsStore.syncFromBackend(api);
    DemoEarningsStore.recordSettlement(amount: 100, method: 'Cash Deposit');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await DemoEarningsStore.syncFromBackend(api);
    expect(DemoEarningsStore.totalCommissionCollected, 100);
    expect(DemoEarningsStore.totalCommissionOutstanding, 400);
  });
}
