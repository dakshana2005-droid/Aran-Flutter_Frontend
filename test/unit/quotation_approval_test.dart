import 'package:flutter_test/flutter_test.dart';
import 'package:aran/core/storage/local_booking_storage.dart';
import 'package:aran/modules/nearfix/bookings/models/booking_model.dart';
import 'package:aran/modules/nearfix/bookings/repositories/booking_repository.dart';
import 'package:aran/modules/nearfix/bookings/screens/new_requests_screen.dart';
import 'package:aran/modules/nearfix/bookings/utils/booking_schedule_utils.dart';
import 'package:aran/modules/nearfix/earnings/models/earnings_models.dart';
import 'package:aran/modules/nearfix/earnings/services/demo_earnings_store.dart';
import 'package:aran/modules/nearfix/earnings/services/olympus_commission_calculator.dart';
import 'package:aran/modules/nearfix/home/screens/availability_screen.dart';
import 'package:aran/modules/nearfix/home/screens/notifications_screen.dart';
import 'package:aran/modules/nearfix/providers/models/transport_fee_model.dart';
import 'package:aran/modules/nearfix/providers/repositories/transport_fee_repository.dart';
import 'package:aran/modules/nearfix/quotations/models/demo_quote.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    BookingClock.reset();
    DemoAvailabilityStore.emergencyPause = false;
    LocalBookingStorage.clear();
    BookingRepository.resetDemoState();
    DemoQuoteStore.clear();
    DemoEarningsStore.reset();
    ProviderNotificationStore.resetDemoState();
  });

  tearDown(() {
    BookingClock.reset();
    DemoAvailabilityStore.emergencyPause = false;
  });

  group('Quotation Approval Logic - Unit Tests', () {
    test('1. confirmRequestBooking creates booking with isQuoteApproved == false for new request', () {
      final request = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(request);

      expect(booking.isQuoteApproved, isFalse,
          reason: 'Request acceptance must not imply quotation approval');
      expect(booking.approvedQuoteAmount, isNull);
    });

    test('2. confirmRequestBooking preserves isQuoteApproved == true for already approved booking', () {
      final request = NewRequestsScreen.mockRequests.first;
      // First confirm
      final booking1 = BookingRepository.confirmRequestBooking(request);
      expect(booking1.isQuoteApproved, isFalse);

      // Save a quote and simulate approval
      final draft = DemoQuoteDraft(
        requestId: request.effectiveId,
        providerId: booking1.providerId,
        serviceTitle: request.title,
        items: const [
          DemoQuoteItem(
            id: 'item_1',
            category: 'Labour',
            description: 'Fix wiring',
            amount: 4500,
          ),
        ],
        total: 4500,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);
      final approvalSuccess = BookingRepository.simulateQuoteApproval(booking1.id, approvedAmount: 4500);
      expect(approvalSuccess, isTrue);
      final approvedBooking = BookingRepository.getBookingById(booking1.id);
      expect(approvedBooking, isNotNull);
      expect(approvedBooking!.isQuoteApproved, isTrue);
      expect(approvedBooking.approvedQuoteAmount, 4500);

      // Re-confirming / reopening job details preserves approval
      final booking2 = BookingRepository.confirmRequestBooking(request);
      expect(booking2.isQuoteApproved, isTrue,
          reason: 'Existing approved status must be preserved when reopening job details');
      expect(booking2.approvedQuoteAmount, 4500);
    });

    test('3. DemoQuoteStore.saveDraft initializes or preserves quoteStatus: awaitingApproval', () {
      final draft = DemoQuoteDraft(
        requestId: 'req_test_01',
        serviceTitle: 'AC Repair',
        items: const [],
        total: 3000,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );

      final saved = DemoQuoteStore.saveDraft(draft);
      expect(saved, isTrue);

      final retrieved = DemoQuoteStore.getDraft('req_test_01');
      expect(retrieved, isNotNull);
      expect(retrieved!.quoteStatus, equals(DemoQuoteStatus.awaitingApproval));
      expect(retrieved.status, equals('Awaiting Customer Approval'));
    });

    test('4. DemoQuoteStore.saveDraft blocks overwriting approved and rejected quotations', () {
      final draft = DemoQuoteDraft(
        requestId: 'req_test_02',
        serviceTitle: 'Plumbing',
        items: const [],
        total: 5000,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);

      // Approve the quote
      final approved = DemoQuoteStore.approveQuote('req_test_02');
      expect(approved, isTrue);

      // Attempt to overwrite approved quote
      final modifiedDraft = DemoQuoteDraft(
        requestId: 'req_test_02',
        serviceTitle: 'Plumbing Modified',
        items: const [],
        total: 8000,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );

      final overwriteResult = DemoQuoteStore.saveDraft(modifiedDraft, preventOverwriteIfApproved: true);
      expect(overwriteResult, isFalse,
          reason: 'Cannot overwrite an already approved quotation draft');

      final current = DemoQuoteStore.getDraft('req_test_02');
      expect(current!.total, 5000);
      expect(current.quoteStatus, equals(DemoQuoteStatus.approved));

      // Test rejected quote cannot be overwritten
      final draftReject = DemoQuoteDraft(
        requestId: 'req_test_reject',
        serviceTitle: 'Roof Repair',
        items: const [],
        total: 10000,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draftReject);
      DemoQuoteStore.rejectQuote('req_test_reject');

      final overwriteReject = DemoQuoteStore.saveDraft(
        draftReject.copyWith(total: 12000),
        preventOverwriteIfApproved: true,
      );
      expect(overwriteReject, isFalse,
          reason: 'Cannot overwrite or silently reset a rejected quotation draft');
      expect(DemoQuoteStore.getDraft('req_test_reject')!.quoteStatus, equals(DemoQuoteStatus.rejected));
    });

    test('5. DemoQuoteStore.saveDraft blocks duplicate submission of pending quotation when preventOverwriteIfSubmitted is true', () {
      final draft = DemoQuoteDraft(
        requestId: 'req_test_pending_sub',
        serviceTitle: 'Cleaning',
        items: const [],
        total: 2500,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);

      final duplicateDraft = DemoQuoteDraft(
        requestId: 'req_test_pending_sub',
        serviceTitle: 'Cleaning Changed',
        items: const [],
        total: 4000,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );

      final result = DemoQuoteStore.saveDraft(
        duplicateDraft,
        preventOverwriteIfSubmitted: true,
      );
      expect(result, isFalse, reason: 'Duplicate submission of pending quotation must be rejected');
      expect(DemoQuoteStore.getDraft('req_test_pending_sub')!.total, 2500);
    });

    test('6. DemoQuoteStore.approveQuote transitions awaitingApproval to approved', () {
      final draft = DemoQuoteDraft(
        requestId: 'req_test_03',
        serviceTitle: 'Electrical',
        items: const [],
        total: 2500,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);

      expect(DemoQuoteStore.getDraft('req_test_03')!.quoteStatus, equals(DemoQuoteStatus.awaitingApproval));

      final success = DemoQuoteStore.approveQuote('req_test_03');
      expect(success, isTrue);

      final updated = DemoQuoteStore.getDraft('req_test_03');
      expect(updated!.quoteStatus, equals(DemoQuoteStatus.approved));
      expect(updated.status, equals('Approved'));
    });

    test('7. DemoQuoteStore.approveQuote rejects invalid transitions', () {
      // Non-existent quote
      expect(DemoQuoteStore.approveQuote('non_existent'), isFalse);

      // Already approved quote cannot be approved again
      final draft = DemoQuoteDraft(
        requestId: 'req_test_04',
        serviceTitle: 'Masonry',
        items: const [],
        total: 10000,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.approved,
      );
      DemoQuoteStore.saveDraft(draft);
      expect(DemoQuoteStore.approveQuote('req_test_04'), isFalse);

      // Rejected quote cannot transition to approved directly
      final draft2 = DemoQuoteDraft(
        requestId: 'req_test_05',
        serviceTitle: 'Carpentry',
        items: const [],
        total: 4000,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.rejected,
      );
      DemoQuoteStore.saveDraft(draft2);
      expect(DemoQuoteStore.approveQuote('req_test_05'), isFalse);
    });

    test('8. DemoQuoteStore.rejectQuote transitions awaitingApproval to rejected', () {
      final draft = DemoQuoteDraft(
        requestId: 'req_test_06',
        serviceTitle: 'Painting',
        items: const [],
        total: 12000,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);

      final success = DemoQuoteStore.rejectQuote('req_test_06');
      expect(success, isTrue);

      final updated = DemoQuoteStore.getDraft('req_test_06');
      expect(updated!.quoteStatus, equals(DemoQuoteStatus.rejected));
      expect(updated.status, equals('Rejected'));
    });

    test('9. DemoQuoteStore.rejectQuote rejects invalid transitions', () {
      expect(DemoQuoteStore.rejectQuote('non_existent'), isFalse);

      final draft = DemoQuoteDraft(
        requestId: 'req_test_07',
        serviceTitle: 'Cleaning',
        items: const [],
        total: 2000,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.approved,
      );
      DemoQuoteStore.saveDraft(draft);
      expect(DemoQuoteStore.rejectQuote('req_test_07'), isFalse);
    });

    test('10. BookingRepository.simulateQuoteApproval validates submitted total and blocks overrides', () {
      final request = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(request);

      final draft = DemoQuoteDraft(
        requestId: request.effectiveId,
        providerId: booking.providerId,
        serviceTitle: request.title,
        items: const [],
        total: 7500,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);

      // Incorrect override amount must fail
      final mismatch = BookingRepository.simulateQuoteApproval(booking.id, approvedAmount: 99999);
      expect(mismatch, isFalse, reason: 'External amount override must not overwrite submitted total');

      // Negative or invalid amounts must fail
      expect(BookingRepository.simulateQuoteApproval(booking.id, approvedAmount: -500), isFalse);
      expect(BookingRepository.simulateQuoteApproval(booking.id, approvedAmount: 0), isFalse);
      expect(BookingRepository.simulateQuoteApproval(booking.id, approvedAmount: double.nan), isFalse);
      expect(BookingRepository.simulateQuoteApproval(booking.id, approvedAmount: double.infinity), isFalse);

      // Matching amount succeeds and uses canonical draft total
      final approvalSuccess = BookingRepository.simulateQuoteApproval(booking.id, approvedAmount: 7500);
      expect(approvalSuccess, isTrue);
      final updatedBooking = BookingRepository.getBookingById(booking.id);
      expect(updatedBooking, isNotNull);
      expect(updatedBooking!.isQuoteApproved, isTrue);
      expect(updatedBooking.approvedQuoteAmount, 7500);

      // Verify DemoQuoteStore draft is also updated to approved
      final updatedDraft = DemoQuoteStore.getDraft(request.effectiveId);
      expect(updatedDraft!.quoteStatus, equals(DemoQuoteStatus.approved));
    });

    test('11. BookingRepository.simulateQuoteApproval rejects cancelled bookings and missing records', () {
      // Non-existent booking lookup
      expect(BookingRepository.simulateQuoteApproval('non_existent_id'), isFalse);

      // Cancelled booking
      final request = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(request);
      BookingRepository.cancelBooking(booking.id, reason: 'Customer changed mind');

      final draft = DemoQuoteDraft(
        requestId: request.effectiveId,
        providerId: booking.providerId,
        serviceTitle: request.title,
        items: const [],
        total: 5000,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);

      final res = BookingRepository.simulateQuoteApproval(booking.id);
      expect(res, isFalse, reason: 'Cannot approve quotation for a cancelled booking');
      expect(DemoQuoteStore.getDraft(request.effectiveId)!.quoteStatus, equals(DemoQuoteStatus.awaitingApproval),
          reason: 'Quotation status must not change if booking approval fails');
    });

    test('12. BookingRepository.simulateQuoteRejection synchronizes with DemoQuoteStore and clears approved amount', () {
      final request = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(request);

      final draft = DemoQuoteDraft(
        requestId: request.effectiveId,
        providerId: booking.providerId,
        serviceTitle: request.title,
        items: const [],
        total: 6200,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);

      final rejectionSuccess = BookingRepository.simulateQuoteRejection(booking.id, rejectionReason: 'Too expensive');
      expect(rejectionSuccess, isTrue);
      final updatedBooking = BookingRepository.getBookingById(booking.id);
      expect(updatedBooking, isNotNull);
      expect(updatedBooking!.isQuoteApproved, isFalse);
      expect(updatedBooking.approvedQuoteAmount, isNull);

      // Verify DemoQuoteStore draft is also updated to rejected
      final updatedDraft = DemoQuoteStore.getDraft(request.effectiveId);
      expect(updatedDraft!.quoteStatus, equals(DemoQuoteStatus.rejected));

      // Rejection on non-existent booking must return false and not affect other drafts
      expect(BookingRepository.simulateQuoteRejection('ghost_booking_id'), isFalse);
    });

    test('13. Unauthorized job progression is blocked when quote is not approved', () {
      final request = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(request);
      expect(booking.isQuoteApproved, isFalse);

      // simulateWorkStarted and startJob must fail
      expect(BookingRepository.simulateWorkStarted(booking.id), isFalse,
          reason: 'Work cannot start without quotation approval');
      expect(BookingRepository.startJob(booking.id), isFalse,
          reason: 'startJob cannot start work without quotation approval');

      // Booking remains confirmed and not inProgress
      var current = BookingRepository.getBookingById(booking.id);
      expect(current!.status, equals(BookingStatus.confirmed));

      // Now approve the quotation
      final draft = DemoQuoteDraft(
        requestId: request.effectiveId,
        providerId: booking.providerId,
        serviceTitle: request.title,
        items: const [],
        total: 3500,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);
      BookingRepository.simulateQuoteApproval(booking.id);

      // Now work can start
      expect(BookingRepository.startJob(booking.id), isTrue);
      current = BookingRepository.getBookingById(booking.id);
      expect(current!.status, equals(BookingStatus.inProgress));
      expect(current.serviceProgress, equals('Work in Progress'));
    });

    test('14. Quotation-required booking without a submitted quotation cannot be approved (no-draft fallback rejected)', () {
      final request = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(request);
      expect(booking.isQuoteApproved, isFalse);

      // Attempt to approve booking when NO draft has been prepared or submitted
      expect(DemoQuoteStore.getDraft(booking.id), isNull);
      final approvalAttempt = BookingRepository.simulateQuoteApproval(booking.id);
      expect(approvalAttempt, isFalse,
          reason: 'Quotation-required booking cannot be approved without a submitted quotation');

      // Attempt with externally supplied amount or estimated total must also fail
      expect(BookingRepository.simulateQuoteApproval(booking.id, approvedAmount: 5000), isFalse,
          reason: 'Estimated amount or external amount cannot bypass quotation approval');

      // Booking remains unapproved
      final unapproved = BookingRepository.getBookingById(booking.id);
      expect(unapproved!.isQuoteApproved, isFalse);
      expect(unapproved.approvedQuoteAmount, isNull);
    });

    test('15. Safe ID matching rejects ambiguous identifiers, loose prefixes, and empty inputs', () {
      final request = NewRequestsScreen.mockRequests.first; // effectiveId: 'req_001'
      final booking = BookingRepository.confirmRequestBooking(request);

      final draft = DemoQuoteDraft(
        requestId: booking.id,
        providerId: booking.providerId,
        serviceTitle: request.title,
        items: const [],
        total: 3800,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);

      // Empty and invalid IDs must fail
      expect(BookingRepository.simulateQuoteApproval(''), isFalse);
      expect(BookingRepository.simulateQuoteApproval('   '), isFalse);
      expect(BookingRepository.simulateQuoteApproval('#'), isFalse);

      // Prefix-stripped or loose variants ('001', 'req-001') must NOT match 'req_001'
      expect(BookingRepository.simulateQuoteApproval('001'), isFalse,
          reason: 'Substring "001" must not loosely match "req_001"');
      expect(BookingRepository.simulateQuoteApproval('req-001'), isFalse,
          reason: 'Unrelated prefix "req-001" must not match "req_001"');

      // Exact identifier succeeds
      expect(BookingRepository.simulateQuoteApproval(booking.id), isTrue);
    });

    test('16. Cross-provider approval and rejection are prevented', () {
      final request = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(request); // providerId: 'ravi_ac_01'

      final draft = DemoQuoteDraft(
        requestId: booking.id,
        providerId: 'another_provider_99', // Mismatched provider
        serviceTitle: request.title,
        items: const [],
        total: 4200,
        savedAt: DateTime.now(),
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draft);

      // Passing mismatched providerId must fail
      final crossApproval = BookingRepository.simulateQuoteApproval(
        booking.id,
        providerId: 'malicious_or_other_provider',
      );
      expect(crossApproval, isFalse, reason: 'Cross-provider approval must be rejected');

      final crossRejection = BookingRepository.simulateQuoteRejection(
        booking.id,
        providerId: 'malicious_or_other_provider',
      );
      expect(crossRejection, isFalse, reason: 'Cross-provider rejection must be rejected');

      // Booking and draft remain unchanged
      final check = BookingRepository.getBookingById(booking.id);
      expect(check!.isQuoteApproved, isFalse);
      expect(DemoQuoteStore.getDraft(booking.id)!.quoteStatus, equals(DemoQuoteStatus.awaitingApproval));
    });

    test('17. Legitimate direct bookings remain unaffected and already approved', () {
      // Historical direct booking NF-88242
      final directBooking = BookingRepository.getBookingById('NF-88242');
      expect(directBooking, isNotNull);
      expect(directBooking!.isQuoteApproved, isTrue,
          reason: 'Direct customer bookings are pre-approved and unaffected by quotation lifecycle');
    });

    test('18. Missing or blank provider identity on draft or parameter cannot bypass isolation', () {
      final request = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(request);

      // Draft with null providerId
      final draftNoProvider = DemoQuoteDraft(
        requestId: booking.id,
        serviceTitle: request.title,
        items: const [],
        total: 5000,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(draftNoProvider, preventOverwriteIfSubmitted: false);

      // Approval with null draft.providerId must fail
      expect(
        BookingRepository.simulateQuoteApproval(booking.id),
        isFalse,
        reason: 'Quotation with missing providerId cannot be approved for a linked booking',
      );
      // Rejection with null draft.providerId must fail
      expect(
        BookingRepository.simulateQuoteRejection(booking.id),
        isFalse,
        reason: 'Quotation with missing providerId cannot be rejected for a linked booking',
      );

      // Draft with empty/blank providerId
      final draftBlankProvider = draftNoProvider.copyWith(providerId: '   ');
      DemoQuoteStore.saveDraft(draftBlankProvider, preventOverwriteIfSubmitted: false);

      expect(
        BookingRepository.simulateQuoteApproval(booking.id),
        isFalse,
        reason: 'Quotation with blank providerId cannot bypass isolation',
      );
      expect(
        BookingRepository.simulateQuoteRejection(booking.id),
        isFalse,
        reason: 'Quotation with blank providerId cannot bypass isolation',
      );

      // Draft with matching providerId, but blank providerId parameter passed
      final validDraft = draftNoProvider.copyWith(providerId: booking.providerId);
      DemoQuoteStore.saveDraft(validDraft, preventOverwriteIfSubmitted: false);

      expect(
        BookingRepository.simulateQuoteApproval(booking.id, providerId: '  '),
        isFalse,
        reason: 'Blank providerId parameter cannot bypass isolation',
      );
      expect(
        BookingRepository.simulateQuoteRejection(booking.id, providerId: '  '),
        isFalse,
        reason: 'Blank providerId parameter cannot bypass isolation',
      );

      // Verify booking remains unapproved
      expect(BookingRepository.getBookingById(booking.id)!.isQuoteApproved, isFalse);
    });

    test('19. Store-level overwrite protection protects submitted quotations by default', () {
      // 1. Pending submitted quote
      final pendingDraft = DemoQuoteDraft(
        requestId: 'req_store_protect_pending',
        providerId: 'prov_test',
        serviceTitle: 'Electrical Service',
        items: const [],
        total: 3000,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      expect(DemoQuoteStore.saveDraft(pendingDraft), isTrue);

      // Attempting to overwrite without specifying flags must be blocked by default
      final overwriteAttempt = pendingDraft.copyWith(total: 9999);
      expect(
        DemoQuoteStore.saveDraft(overwriteAttempt),
        isFalse,
        reason: 'Default saveDraft must protect submitted pending quotations from silent overwriting',
      );
      expect(DemoQuoteStore.getDraft('req_store_protect_pending')!.total, 3000);

      // 2. Approved quote
      final approvedDraft = DemoQuoteDraft(
        requestId: 'req_store_protect_approved',
        providerId: 'prov_test',
        serviceTitle: 'Plumbing Service',
        items: const [],
        total: 4000,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.approved,
      );
      expect(DemoQuoteStore.saveDraft(approvedDraft), isTrue);
      expect(
        DemoQuoteStore.saveDraft(approvedDraft.copyWith(total: 8888)),
        isFalse,
        reason: 'Default saveDraft must protect approved quotations',
      );

      // 3. Rejected quote
      final rejectedDraft = DemoQuoteDraft(
        requestId: 'req_store_protect_rejected',
        providerId: 'prov_test',
        serviceTitle: 'AC Repair',
        items: const [],
        total: 5000,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.rejected,
      );
      expect(DemoQuoteStore.saveDraft(rejectedDraft), isTrue);
      expect(
        DemoQuoteStore.saveDraft(rejectedDraft.copyWith(total: 7777)),
        isFalse,
        reason: 'Default saveDraft must protect rejected quotations',
      );
    });

    test('20. Legitimate unsent draft editing is preserved', () {
      // Unsent local draft (isSent: false)
      final unsentDraft = DemoQuoteDraft(
        requestId: 'req_unsent_draft_edit',
        providerId: 'prov_draft_01',
        serviceTitle: 'Carpentry',
        items: const [
          DemoQuoteItem(id: '1', category: 'Labour', description: 'Table repair', amount: 2000),
        ],
        total: 2000,
        savedAt: DateTime.now(),
        isSent: false,
      );

      // Initial save of unsent draft
      expect(DemoQuoteStore.saveDraft(unsentDraft), isTrue);

      // Subsequent edits to unsent draft must succeed
      final editedDraft = unsentDraft.copyWith(
        items: const [
          DemoQuoteItem(id: '1', category: 'Labour', description: 'Table repair', amount: 2000),
          DemoQuoteItem(id: '2', category: 'Materials', description: 'Varnish', amount: 800),
        ],
        total: 2800,
      );
      expect(
        DemoQuoteStore.saveDraft(editedDraft),
        isTrue,
        reason: 'Legitimate unsent draft editing must be preserved',
      );
      expect(DemoQuoteStore.getDraft('req_unsent_draft_edit')!.total, 2800);

      // Once sent/submitted, subsequent modifications are locked
      final submittedDraft = editedDraft.copyWith(isSent: true);
      expect(DemoQuoteStore.saveDraft(submittedDraft), isTrue);

      final postSubmitEdit = submittedDraft.copyWith(total: 5000);
      expect(
        DemoQuoteStore.saveDraft(postSubmitEdit),
        isFalse,
        reason: 'Once submitted, quotation cannot be silently overwritten',
      );
      expect(DemoQuoteStore.getDraft('req_unsent_draft_edit')!.total, 2800);
    });

    test('21. Standalone demo quotation behavior is preserved', () {
      final approvalDraft = DemoQuoteDraft(
        requestId: 'req_standalone_demo_approve',
        serviceTitle: 'Direct Quote Approve',
        items: const [],
        total: 3500,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(approvalDraft, preventOverwriteIfSubmitted: false);

      // Direct approval on DemoQuoteStore works independently of booking repository
      expect(DemoQuoteStore.approveQuote('req_standalone_demo_approve'), isTrue);
      expect(DemoQuoteStore.getDraft('req_standalone_demo_approve')!.quoteStatus, equals(DemoQuoteStatus.approved));

      final rejectionDraft = DemoQuoteDraft(
        requestId: 'req_standalone_demo_reject',
        serviceTitle: 'Direct Quote Reject',
        items: const [],
        total: 2800,
        savedAt: DateTime.now(),
        isSent: true,
        quoteStatus: DemoQuoteStatus.awaitingApproval,
      );
      DemoQuoteStore.saveDraft(rejectionDraft, preventOverwriteIfSubmitted: false);

      // Direct rejection on DemoQuoteStore works independently of booking repository
      expect(DemoQuoteStore.rejectQuote('req_standalone_demo_reject'), isTrue);
      expect(DemoQuoteStore.getDraft('req_standalone_demo_reject')!.quoteStatus, equals(DemoQuoteStatus.rejected));
    });

    test('22. completeJob and simulateWorkFinished enforce valid lifecycle and quotation approval', () {
      BookingRepository.resetDemoState();

      // 1. Unapproved confirmed booking cannot be completed
      final unapproved = BookingRepository.getAllBookings().firstWhere(
        (b) => b.status == BookingStatus.confirmed && !b.isQuoteApproved,
        orElse: () => BookingRepository.getAllBookings().first,
      );
      if (!unapproved.isQuoteApproved) {
        expect(BookingRepository.completeJob(unapproved.id), isFalse);
      }

      // 2. Cancelled booking cannot be completed
      final cancelled = BookingRepository.getAllBookings().firstWhere(
        (b) => b.status == BookingStatus.cancelled,
      );
      expect(BookingRepository.completeJob(cancelled.id), isFalse);
      expect(BookingRepository.simulateWorkFinished(cancelled.id), isFalse);

      // 3. In-progress job with approved quote can be completed
      final inProgress = BookingRepository.getAllBookings().firstWhere(
        (b) => b.status == BookingStatus.inProgress && b.isQuoteApproved,
      );
      expect(BookingRepository.completeJob(inProgress.id), isTrue);

      // Verify payment status remains strictly untouched
      final completed = BookingRepository.getBookingById(inProgress.id);
      expect(completed!.status, equals(BookingStatus.completed));
      expect(completed.paymentStatus, equals(inProgress.paymentStatus));

      // 4. Duplicate completion is rejected
      expect(BookingRepository.completeJob(inProgress.id), isFalse);
      expect(BookingRepository.simulateWorkFinished(inProgress.id), isFalse);
    });
  });

  group('One Active Booking Restriction', () {
    setUp(() {
      LocalBookingStorage.clear();
      BookingRepository.resetDemoState();
      NewRequestsScreen.resetDemoState();
      DemoQuoteStore.clear();
      DemoEarningsStore.reset();
      DemoAvailabilityStore.reset();
      TransportFeeRepository.reset();
    });

    test('1. Initial active booking count for ravi_ac_01 is zero', () {
      expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isFalse);
      expect(BookingRepository.activeBookingCountForProvider('ravi_ac_01'), 0);
    });

    test('2. First request acceptance creates one active booking and snapshots charges', () {
      final req = NewRequestsScreen.mockRequests.first; // Tap Repair, distance 2.3 km, serviceCharge 3500
      final booking = BookingRepository.confirmRequestBooking(req, isDirectCharge: true);
      expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isTrue);
      expect(BookingRepository.activeBookingCountForProvider('ravi_ac_01'), 1);
      expect(booking.serviceCharge, 3500);
      // ravi_ac_01 default distanceBased: 2.3 * 60 = 138.0 (excludes base fee)
      expect(booking.transportFee, closeTo(138.0, 0.01));
      expect(booking.estimatedTotal, closeTo(3638.0, 0.01));
    });

    test('3. Second same-day and future-date requests are blocked while active booking exists', () {
      final req1 = NewRequestsScreen.mockRequests[0]; // Today
      final req2 = NewRequestsScreen.mockRequests[1]; // Today
      final req3 = NewRequestsScreen.mockRequests[2]; // Tomorrow
      BookingRepository.confirmRequestBooking(req1, isDirectCharge: true);
      expect(() => BookingRepository.confirmRequestBooking(req2, isDirectCharge: true),
          throwsA(isA<StateError>()));
      expect(() => BookingRepository.confirmRequestBooking(req3, isDirectCharge: true),
          throwsA(isA<StateError>()));
    });

    test('4. Transport fee snapshot is preserved when provider later changes transport settings', () async {
      final req = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(req, isDirectCharge: true);
      final originalTransport = booking.transportFee;

      await TransportFeeRepository.instance.saveSettings(
        const TransportFeeSettings(
          providerId: 'ravi_ac_01',
          feeType: TransportFeeType.fixed,
          fixedFee: 999,
        ),
      );

      final reloaded = BookingRepository.getBookingById(booking.id)!;
      expect(reloaded.transportFee, equals(originalTransport));
    });

    test('5. Free and Fixed transport fee options are recorded accurately (0 for Free)', () async {
      await TransportFeeRepository.instance.saveSettings(
        const TransportFeeSettings(
          providerId: 'ravi_ac_01',
          feeType: TransportFeeType.free,
        ),
      );
      final req = NewRequestsScreen.mockRequests.first;
      final freeBooking = BookingRepository.confirmRequestBooking(req, isDirectCharge: true);
      expect(freeBooking.transportFee, 0);

      BookingRepository.startJob(freeBooking.id, providerId: 'ravi_ac_01');
      BookingRepository.completeJob(freeBooking.id, providerId: 'ravi_ac_01');

      await TransportFeeRepository.instance.saveSettings(
        const TransportFeeSettings(
          providerId: 'ravi_ac_01',
          feeType: TransportFeeType.fixed,
          fixedFee: 500,
        ),
      );
      final req2 = NewRequestsScreen.mockRequests[1];
      final fixedBooking = BookingRepository.confirmRequestBooking(req2, isDirectCharge: true);
      expect(fixedBooking.transportFee, 500);
    });

    test('6. Start Job and Complete Job enforce provider identity and prevent duplicate completion', () {
      final req = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(req, isDirectCharge: true);

      // Wrong provider cannot start or complete
      expect(BookingRepository.startJob(booking.id, providerId: 'other_provider'), isFalse);
      expect(BookingRepository.startJob(booking.id, providerId: 'ravi_ac_01'), isTrue);
      expect(BookingRepository.getBookingById(booking.id)!.status, BookingStatus.inProgress);

      expect(BookingRepository.completeJob(booking.id, providerId: 'other_provider'), isFalse);
      expect(BookingRepository.completeJob(booking.id, providerId: 'ravi_ac_01'), isTrue);

      final completed = BookingRepository.getBookingById(booking.id)!;
      expect(completed.status, BookingStatus.completed);
      expect(completed.completionDateTime, isNotNull);
      expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isFalse);

      // Duplicate completion rejected
      expect(BookingRepository.completeJob(booking.id, providerId: 'ravi_ac_01'), isFalse);
    });

    test('7. Valid cancellation and completion unlock next request without touching manual availability', () {
      DemoAvailabilityStore.emergencyPause = true;
      final req1 = NewRequestsScreen.mockRequests[0];
      final req2 = NewRequestsScreen.mockRequests[1];
      final b1 = BookingRepository.confirmRequestBooking(req1, isDirectCharge: true);
      expect(BookingRepository.cancelBooking(b1.id, reason: 'Provider unavailable'), isTrue);
      expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isFalse);
      // Manual unavailability preserved
      expect(DemoAvailabilityStore.isUnavailable, isTrue);

      // Second request succeeds at repository level after first is cancelled
      final b2 = BookingRepository.confirmRequestBooking(req2, isDirectCharge: true);
      expect(b2.status, BookingStatus.confirmed);
    });

    test('8. Completed service records pending earnings excluding transport fee from commissionable labour', () {
      final req = NewRequestsScreen.mockRequests.first; // serviceCharge 3500, transport 388
      final booking = BookingRepository.confirmRequestBooking(req, isDirectCharge: true);
      BookingRepository.startJob(booking.id, providerId: 'ravi_ac_01');
      BookingRepository.completeJob(booking.id, providerId: 'ravi_ac_01');
      final completed = BookingRepository.getBookingById(booking.id)!;
      DemoEarningsStore.recordCompletedService(completed);
      // Duplicate call ignored
      DemoEarningsStore.recordCompletedService(completed);

      final matches = DemoEarningsStore.records.where((r) => r.id == booking.id).toList();
      expect(matches.length, 1);
      final record = matches.first;
      expect(record.paymentStatus, CustomerPaymentStatus.pending);
      expect(record.totalCommissionAssessed, 0);
      expect(completed.hasActualPayment, isFalse);
      expect(completed.amountLabel, 'Final Amount');
      DemoEarningsStore.recordCustomerPayment(completed.id);
      final paid = BookingRepository.getBookingById(completed.id)!;
      expect(paid.displayPaymentStatus, 'Paid (Demo)');
      expect(paid.amountLabel, 'Paid Amount');
      expect(DemoEarningsStore.findById(completed.id)!.totalCommissionAssessed,
          350.0);
      expect(record.laborAmount, 3500.0);
      expect(record.materialsAmount, closeTo(138.0, 0.01));
      // Commission is calculated only on laborAmount (10% of 3500 = 350), not transport
      expect(OlympusCommissionCalculator.calculate(record.laborAmount).totalCommission, 350.0);
    });
  });

  group('NearFix Provider Complete Lifecycle - Unit Tests', () {
    test('9. Acceptance timestamp persists 2-hour direct cancellation boundary (< 2h allowed, >= 2h blocked)', () {
      final acceptAt = DateTime(2026, 12, 1, 9, 0);
      BookingClock.setCustomTime(acceptAt);

      final req = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(req, isDirectCharge: true);

      expect(booking.acceptanceTimestamp, acceptAt);
      expect(booking.directCancellationDeadline, DateTime(2026, 12, 1, 11, 0));
      expect(booking.canCancelDirectly(DateTime(2026, 12, 1, 10, 59, 59)), isTrue);
      expect(booking.canCancelDirectly(DateTime(2026, 12, 1, 11, 0)), isFalse);
      expect(booking.canCancelDirectly(DateTime(2026, 12, 1, 11, 0, 1)), isFalse);

      // Exact boundary (>= 2 hours) rejects direct cancellation
      BookingClock.setCustomTime(DateTime(2026, 12, 1, 11, 0));
      expect(BookingRepository.cancelBookingDirectly(booking.id), isFalse);
      expect(BookingRepository.getBookingById(booking.id)!.status, BookingStatus.confirmed);

      // Inside 2 hours (< 2 hours) succeeds and records customer notification event
      BookingClock.setCustomTime(DateTime(2026, 12, 1, 10, 45));
      expect(BookingRepository.cancelBookingDirectly(booking.id), isTrue);

      final cancelled = BookingRepository.getBookingById(booking.id)!;
      expect(cancelled.status, BookingStatus.cancelled);
      expect(cancelled.cancellationMethod, CancellationMethod.directWithinTwoHours);
      expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isFalse);
      expect(
        BookingRepository.preparedCustomerEvents.any(
          (e) => e.bookingId == booking.id && e.type == 'cancellation',
        ),
        isTrue,
      );
      // Cancelled bookings never create earnings
      DemoEarningsStore.recordCompletedService(cancelled);
      expect(
        DemoEarningsStore.records.where((r) => r.jobReference == booking.id),
        isEmpty,
      );
    });

    test('10. Direct cancellation enforces provider identity and blocks started/completed/arrival-pending jobs', () {
      final t0 = DateTime(2026, 12, 1, 9, 0);
      BookingClock.setCustomTime(t0);

      final req = NewRequestsScreen.mockRequests.first;
      final booking = BookingRepository.confirmRequestBooking(req, isDirectCharge: true);

      // Wrong provider rejected
      expect(
        BookingRepository.cancelBookingDirectly(booking.id, providerId: 'other_provider'),
        isFalse,
      );

      // After requesting arrival, direct cancel is disallowed
      BookingClock.setCustomTime(t0.add(const Duration(minutes: 20)));
      expect(BookingRepository.requestArrivalConfirmation(booking.id), isTrue);
      expect(BookingRepository.cancelBookingDirectly(booking.id), isFalse);
    });

    test('11. Admin Permission late cancellation validates explanation, stays active until approved, and emits notification', () {
      final acceptAt = DateTime(2026, 12, 1, 8, 0);
      BookingClock.setCustomTime(acceptAt);

      final req = NewRequestsScreen.mockRequests[0];
      final booking = BookingRepository.confirmRequestBooking(req, isDirectCharge: true);

      // Expired 2 hours later
      BookingClock.setCustomTime(acceptAt.add(const Duration(hours: 2, minutes: 5)));
      expect(BookingRepository.cancelBookingDirectly(booking.id), isFalse);

      // Short/empty explanation rejected
      expect(
        BookingRepository.submitAdminCancellationRequest(booking.id, explanation: '   '),
        isFalse,
      );
      expect(
        BookingRepository.submitAdminCancellationRequest(booking.id, explanation: 'abc'),
        isFalse,
      );

      // Valid submission moves to pending admin permission while staying Confirmed & Busy
      expect(
        BookingRepository.submitAdminCancellationRequest(
          booking.id,
          explanation: 'Vehicle breakdown on the way to service location.',
        ),
        isTrue,
      );
      final pending = BookingRepository.getBookingById(booking.id)!;
      expect(pending.status, BookingStatus.confirmed);
      expect(pending.cancellationPendingType, CancellationPendingType.adminPermission);
      expect(pending.isCancellationPending, isTrue);
      expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isTrue);
      expect(pending.canRequestArrival, isFalse);

      // Rejection keeps booking active & sends rejection notification
      expect(
        BookingRepository.simulateCancellationDecision(
          booking.id,
          approved: false,
          rejectionReason: 'Please coordinate replacement technician first.',
        ),
        isTrue,
      );
      final afterReject = BookingRepository.getBookingById(booking.id)!;
      expect(afterReject.status, BookingStatus.confirmed);
      expect(afterReject.isCancellationPending, isFalse);
      expect(
        afterReject.cancellationRejectionReason,
        'Please coordinate replacement technician first.',
      );
      expect(
        ProviderNotificationStore.allNotifications.any(
          (n) =>
              n.bookingId == booking.id &&
              n.notificationTitle == 'Cancellation Rejected',
        ),
        isTrue,
      );

      // Resubmit valid reason and approve
      BookingClock.setCustomTime(acceptAt.add(const Duration(hours: 2, minutes: 15)));
      expect(
        BookingRepository.submitAdminCancellationRequest(
          booking.id,
          explanation: 'Hospital emergency confirmed with dispatch.',
        ),
        isTrue,
      );
      BookingClock.setCustomTime(acceptAt.add(const Duration(hours: 2, minutes: 20)));
      expect(
        BookingRepository.simulateCancellationDecision(booking.id, approved: true),
        isTrue,
      );
      final approved = BookingRepository.getBookingById(booking.id)!;
      expect(approved.status, BookingStatus.cancelled);
      expect(approved.cancellationMethod, CancellationMethod.adminPermission);
      expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isFalse);
      expect(
        ProviderNotificationStore.allNotifications.any(
          (n) =>
              n.bookingId == booking.id &&
              n.notificationTitle == 'Cancellation Approved',
        ),
        isTrue,
      );
    });

    test('12. Valid Reason late cancellation validates reason category & explanation, handles acceptance/rejection', () {
      final acceptAt = DateTime(2026, 12, 1, 8, 0);
      BookingClock.setCustomTime(acceptAt);

      final req = NewRequestsScreen.mockRequests[1];
      final booking = BookingRepository.confirmRequestBooking(req, isDirectCharge: true);

      BookingClock.setCustomTime(acceptAt.add(const Duration(hours: 2, minutes: 30)));
      // Missing category or short explanation fails
      expect(
        BookingRepository.submitValidReasonCancellation(
          booking.id,
          reasonCategory: '',
          explanation: 'Severe fever',
        ),
        isFalse,
      );
      expect(
        BookingRepository.submitValidReasonCancellation(
          booking.id,
          reasonCategory: BookingRepository.validCancellationReasons.first,
          explanation: 'bad',
        ),
        isFalse,
      );

      // Valid reason submission
      expect(
        BookingRepository.submitValidReasonCancellation(
          booking.id,
          reasonCategory: BookingRepository.validCancellationReasons.first,
          explanation: 'Admitted to clinic with high fever since morning.',
        ),
        isTrue,
      );
      final pending = BookingRepository.getBookingById(booking.id)!;
      expect(pending.cancellationPendingType, CancellationPendingType.validReason);
      expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isTrue);

      // Accepted valid reason cancels booking and sends notification
      BookingClock.setCustomTime(acceptAt.add(const Duration(hours: 2, minutes: 40)));
      expect(
        BookingRepository.simulateCancellationDecision(booking.id, approved: true),
        isTrue,
      );
      final accepted = BookingRepository.getBookingById(booking.id)!;
      expect(accepted.status, BookingStatus.cancelled);
      expect(accepted.cancellationMethod, CancellationMethod.validReason);
      expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isFalse);
      expect(
        ProviderNotificationStore.allNotifications.any(
          (n) =>
              n.bookingId == booking.id &&
              n.notificationTitle == 'Valid Reason Accepted',
        ),
        isTrue,
      );
    });

    test('13. Customer Arrival & Completion Confirmations gate status transitions and prevent duplicate Pending Payments', () {
      final t0 = DateTime(2026, 12, 1, 9, 0);
      BookingClock.setCustomTime(t0);

      final req = NewRequestsScreen.mockRequests.first; // 3500 + 138 = 3638
      final booking = BookingRepository.confirmRequestBooking(req, isDirectCharge: true);

      // Cannot complete before inProgress
      expect(BookingRepository.requestCompletionConfirmation(booking.id), isFalse);

      // Request arrival confirmation
      BookingClock.setCustomTime(t0.add(const Duration(minutes: 10)));
      expect(BookingRepository.requestArrivalConfirmation(booking.id), isTrue);
      expect(
        BookingRepository.getBookingById(booking.id)!.status,
        BookingStatus.confirmed,
      );
      expect(
        BookingRepository.preparedCustomerEvents.any(
          (e) => e.bookingId == booking.id && e.type == 'arrival_confirmation_request',
        ),
        isTrue,
      );

      // Customer says not arrived -> stays confirmed and notifies provider
      BookingClock.setCustomTime(t0.add(const Duration(minutes: 12)));
      expect(
        BookingRepository.simulateCustomerArrivalConfirmation(
          booking.id,
          confirmed: false,
          rejectionReason: 'Gate is locked, please wait outside.',
        ),
        isTrue,
      );
      expect(
        BookingRepository.getBookingById(booking.id)!.status,
        BookingStatus.confirmed,
      );
      expect(
        ProviderNotificationStore.allNotifications.any(
          (n) =>
              n.bookingId == booking.id &&
              n.notificationTitle == 'Customer Has Not Confirmed Arrival',
        ),
        isTrue,
      );

      // Provider retries arrival confirmation and customer confirms
      BookingClock.setCustomTime(t0.add(const Duration(minutes: 15)));
      expect(BookingRepository.requestArrivalConfirmation(booking.id), isTrue);
      BookingClock.setCustomTime(t0.add(const Duration(minutes: 16)));
      expect(
        BookingRepository.simulateCustomerArrivalConfirmation(booking.id, confirmed: true),
        isTrue,
      );
      final inProgress = BookingRepository.getBookingById(booking.id)!;
      expect(inProgress.status, BookingStatus.inProgress);
      expect(inProgress.jobStartTimestamp, t0.add(const Duration(minutes: 16)));
      expect(
        ProviderNotificationStore.allNotifications.any(
          (n) =>
              n.bookingId == booking.id &&
              n.notificationTitle == 'Customer Confirmed Arrival',
        ),
        isTrue,
      );

      // Request completion confirmation -> rejection keeps In Progress
      BookingClock.setCustomTime(t0.add(const Duration(minutes: 45)));
      expect(BookingRepository.requestCompletionConfirmation(booking.id), isTrue);
      expect(
        BookingRepository.getBookingById(booking.id)!.status,
        BookingStatus.inProgress,
      );

      BookingClock.setCustomTime(t0.add(const Duration(minutes: 46)));
      expect(
        BookingRepository.simulateCustomerCompletionConfirmation(
          booking.id,
          confirmed: false,
          rejectionReason: 'Pipe still drips slowly.',
        ),
        isTrue,
      );
      expect(
        BookingRepository.getBookingById(booking.id)!.status,
        BookingStatus.inProgress,
      );
      expect(
        ProviderNotificationStore.allNotifications.any(
          (n) =>
              n.bookingId == booking.id &&
              n.notificationTitle == 'Service Completion Not Confirmed',
        ),
        isTrue,
      );
      expect(
        DemoEarningsStore.pendingCustomerPayments
            .where((r) => r.id == booking.id),
        isEmpty,
      );

      // Capture baseline paid earnings & commission before completion
      final baselinePaidEarnings = DemoEarningsStore.totalPaidLaborEarnings;
      final baselineCommission = DemoEarningsStore.totalAssessedCommission;

      // Retry completion & customer confirms -> Completed + Pending Payment synced without altering Paid totals
      BookingClock.setCustomTime(t0.add(const Duration(minutes: 55)));
      expect(BookingRepository.requestCompletionConfirmation(booking.id), isTrue);
      BookingClock.setCustomTime(t0.add(const Duration(minutes: 56)));
      expect(
        BookingRepository.simulateCustomerCompletionConfirmation(booking.id, confirmed: true),
        isTrue,
      );

      final completed = BookingRepository.getBookingById(booking.id)!;
      expect(completed.status, BookingStatus.completed);
      expect(BookingRepository.hasActiveBookingForProvider('ravi_ac_01'), isFalse);

      // Duplicate call rejected
      expect(
        BookingRepository.simulateCustomerCompletionConfirmation(booking.id, confirmed: true),
        isFalse,
      );

      final pending = DemoEarningsStore.pendingCustomerPayments
          .where((r) => r.id == booking.id)
          .toList();
      expect(pending.length, 1);
      expect(pending.first.laborAmount, 3500.0);
      expect(pending.first.materialsAmount, 138.0);
      expect(pending.first.totalCustomerInvoice, 3638.0);
      expect(pending.first.isTransportFeeBreakdown, isTrue);

      // Unpaid booking must not affect gross paid labor earnings or assessed commission yet
      expect(DemoEarningsStore.totalPaidLaborEarnings, baselinePaidEarnings);
      expect(DemoEarningsStore.totalAssessedCommission, baselineCommission);

      // Recording customer payment generates Customer Payment Received notification and computes commission on labor only (excluding transport)
      BookingClock.setCustomTime(t0.add(const Duration(minutes: 60)));
      DemoEarningsStore.recordCustomerPayment(
        pending.first.id,
        method: 'Cash',
      );
      expect(DemoEarningsStore.totalPaidLaborEarnings, baselinePaidEarnings + 3500.0);
      expect(DemoEarningsStore.totalAssessedCommission, baselineCommission + 350.0);
      expect(
        ProviderNotificationStore.allNotifications.any(
          (n) =>
              n.bookingId == booking.id &&
              n.notificationTitle == 'Service Completion Confirmed',
        ),
        isTrue,
      );
      expect(
        ProviderNotificationStore.allNotifications.any(
          (n) =>
              n.bookingId == booking.id &&
              n.notificationTitle == 'Customer Payment Pending',
        ),
        isTrue,
      );
      expect(
        ProviderNotificationStore.allNotifications.any(
          (n) =>
              n.bookingId == booking.id &&
              n.notificationTitle == 'Customer Payment Received',
        ),
        isTrue,
      );
    });

    test('14. Notifications remain strictly sorted newest-first and deduplicated across categories', () {
      final now = DateTime.now().add(const Duration(minutes: 5));
      final t1 = now;
      final t2 = now.add(const Duration(minutes: 5));
      final t3 = now.add(const Duration(minutes: 10));

      ProviderNotificationStore.recordBookingLifecycleNotification(
        id: 'dup_test_1',
        title: 'First Event',
        sender: 'NearFix',
        message: 'Oldest dynamic event',
        category: ProviderNotificationCategory.bookings,
        providerId: 'ravi_ac_01',
        timestamp: t1,
      );
      ProviderNotificationStore.recordBookingLifecycleNotification(
        id: 'dup_test_1',
        title: 'First Event Duplicate',
        sender: 'NearFix',
        message: 'Should be ignored',
        category: ProviderNotificationCategory.bookings,
        providerId: 'ravi_ac_01',
        timestamp: t3,
      );
      ProviderNotificationStore.recordBookingLifecycleNotification(
        id: 'pay_test_2',
        title: 'Payment Event',
        sender: 'Billing System',
        message: 'Middle event',
        category: ProviderNotificationCategory.payments,
        providerId: 'ravi_ac_01',
        timestamp: t2,
      );
      ProviderNotificationStore.recordBookingLifecycleNotification(
        id: 'book_test_3',
        title: 'Newest Event',
        sender: 'Customer',
        message: 'Newest dynamic event',
        category: ProviderNotificationCategory.bookings,
        providerId: 'ravi_ac_01',
        timestamp: t3,
      );

      final all = ProviderNotificationStore.getFilteredNotifications(
        ProviderNotificationFilter.all,
      );
      expect(all.where((n) => n.id == 'dup_test_1').length, 1);
      expect(all.first.id, 'book_test_3');

      for (int i = 0; i < all.length - 1; i++) {
        expect(
          all[i].timestamp.isBefore(all[i + 1].timestamp),
          isFalse,
          reason: 'Notifications must remain sorted newest first',
        );
      }
    });
  });
}
