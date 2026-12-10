import '../../home/repositories/nearfix_provider_api_repository.dart';
import '../../quotations/repositories/nearfix_quotation_api_repository.dart';
import '../models/booking_model.dart';
import 'live_booking_sync.dart';
import 'nearfix_booking_api_repository.dart';

/// Loads the signed-in provider's live jobs and keeps them in the local
/// booking repository, so the job screens see the same state as the backend.
Future<List<BookingModel>> loadLiveProviderJobs(
  NearFixBookingApiRepository api,
  NearFixProviderApiRepository providerApi, {
  NearFixQuotationApiRepository? quotations,
}) async {
  final live = await LiveBookingSync.syncProviderJobs(
    api,
    providerApi,
    quotations: quotations,
  );
  return List<BookingModel>.unmodifiable(live);
}
