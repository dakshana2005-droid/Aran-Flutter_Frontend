import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/modules/rescuelink/donations/donation_needs_screen.dart';
import 'package:aran/modules/rescuelink/donations/donation_summary_pdf.dart';

void main() {
  test('buildDonationSummaryPdfBytes generates valid multi-item A4 PDF bytes', () async {
    TestWidgetsFlutterBinding.ensureInitialized();

    final items = List.generate(
      14,
      (i) => DonationItemPledge(
        title: 'Relief Item ${i + 1}',
        asset: 'assets/images/rescuelink/need_food_packs_final.png',
        fallback: Icons.inventory_2_outlined,
        unit: 'packs',
        targetQuantity: '100 packs',
        quantity: 5 + i,
        condition: 'Brand New / Sealed',
      ),
    );

    final pledge = DonationPledge(
      area: 'Mannar',
      reliefCentre: 'Pending coordination',
      items: items,
      fulfillmentType: DonationFulfillmentType.dropOff,
      scheduledSlot: 'Pending coordination',
      donorName: 'Anonymous Donor',
      contactPhone: '+94 77 999 8888',
      pickupAddress: 'Secret Address 123',
      isAnonymous: true,
      specialNotes: 'Store in a cool dry place',
      createdAt: DateTime(2026, 12, 1, 8, 0),
      referenceId: 'DEMO-TEST-2026-4321',
      isSubmittedToBackend: false,
      submissionStatus: 'Not Submitted (Offline Demo)',
      supplyReadiness: 'Ready to Donate',
    );

    final bytes = await buildDonationSummaryPdfBytes(
      pledge: pledge,
      selectedDistrict: 'Mannar',
    );

    expect(bytes.length, greaterThan(1000));
    final header = ascii.decode(bytes.sublist(0, 5));
    expect(header, '%PDF-');
  });

  testWidgets(
    'DonationConfirmationScreen shows Download Donation Summary button without duplicating records',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(600 * 2, 1000 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final store = DemonstrationDonationStore.instance;
      store.clear();

      final pledge = DonationPledge(
        area: 'Mannar',
        reliefCentre: 'Pending coordination',
        items: [
          DonationItemPledge(
            title: 'Food packs',
            asset: 'assets/images/rescuelink/need_food_packs_final.png',
            fallback: Icons.inventory_2_outlined,
            unit: 'packs',
            targetQuantity: '250 packs',
            quantity: 10,
          ),
        ],
        fulfillmentType: DonationFulfillmentType.dropOff,
        scheduledSlot: 'Pending coordination',
        donorName: 'Anonymous Donor',
        contactPhone: '',
        pickupAddress: null,
        isAnonymous: true,
        specialNotes: 'Fragile cartons',
        createdAt: DateTime(2026, 12, 1, 8, 0),
        referenceId: 'DEMO-TEST-2026-7777',
      );
      store.addPledge(pledge);

      await tester.pumpWidget(
        MaterialApp(
          home: DonationConfirmationScreen(pledge: pledge),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Download Donation Summary'), findsOneWidget);
      expect(find.byIcon(Icons.download_rounded), findsOneWidget);
      expect(find.text('Back to Donor Home'), findsNothing);
      expect(find.text('View in My Donations'), findsOneWidget);

      await tester.ensureVisible(find.text('Download Donation Summary'));
      await tester.tap(find.text('Download Donation Summary'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(store.pledges.length, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
