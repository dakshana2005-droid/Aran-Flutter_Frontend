import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_home_dashboard_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_live_map_screen.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_task_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  VolunteerApplicationRecord buildApprovedVolunteer() {
    return VolunteerApplicationRecord(
      applicationId: 'APP-MAP-1',
      applicantName: 'K. Aravind',
      maskedPhoneNumber: '+94 77 ••• 4521',
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['First aid / Medical'],
      availability: 'Anytime',
      travelDistance: 'Up to 25 km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••1234',
      submittedAt: DateTime(2026, 12, 1, 9, 41),
      status: VolunteerApplicationStatus.approved,
      volunteerId: 'VOL-1024',
      approvedAt: DateTime(2026, 12, 2, 10, 0),
      hasApprovedVolunteerRole: true,
    );
  }

  VolunteerLiveMapSnapshot buildSnapshot({
    bool isFromCache = false,
    DateTime? lastUpdated,
  }) {
    final task = VolunteerTaskItem(
      id: 'task_don_1',
      title: 'Food packs · Nallur',
      generalArea: 'Nallur, Jaffna',
      category: VolunteerTaskCategory.donationPickup,
      distanceLabel: '1.8 km',
      timeAgoLabel: '5 min ago',
      referenceCode: 'Task DN-4082',
      quantityAndWeightLabel: '20 packs',
      priority: VolunteerTaskPriority.urgent,
      deliveryMethod: VolunteerDeliveryMethod.localDelivery,
      requiredSkills: const [],
      completionWindow: const Duration(hours: 2),
      pickupWindowLabel: 'Today',
      protectedDonorName: 'R. Thivakaran',
      protectedPickupAddress: 'PRIVATE STREET ADDRESS 99',
      pickupLatitude: 9.6695,
      pickupLongitude: 80.0310,
    );

    return VolunteerLiveMapSnapshot(
      volunteerLatitude: 9.6640,
      volunteerLongitude: 80.0245,
      lastUpdated: lastUpdated ?? DateTime(2026, 12, 7, 10, 2),
      isFromCache: isFromCache,
      items: [
        VolunteerLiveMapItem(
          id: 'don_1',
          kind: VolunteerMapLocationKind.donation,
          title: 'Food packs · Nallur',
          approximateArea: 'Nallur, Jaffna',
          subtitle: '20 packs · approx. area. Exact address after you accept.',
          latitude: 9.6695,
          longitude: 80.0310,
          distanceKm: 1.8,
          estimatedMinutes: 6,
          isUrgent: true,
          taskItem: task,
        ),
        const VolunteerLiveMapItem(
          id: 'hub_1',
          kind: VolunteerMapLocationKind.hub,
          title: 'Relief hub · Nallur',
          approximateArea: 'Nallur, Jaffna',
          subtitle: 'Open · accepts food & medical',
          latitude: 9.6625,
          longitude: 80.0320,
          distanceKm: 2.4,
          hubAcceptsLabel: 'Accepts: food packs, medical',
        ),
        const VolunteerLiveMapItem(
          id: 'inc_1',
          kind: VolunteerMapLocationKind.incident,
          title: 'Flooding · Nallur Bridge',
          approximateArea: 'Nallur, Jaffna',
          subtitle: 'Road partially flooded',
          latitude: 9.6590,
          longitude: 80.0205,
          distanceKm: 1.1,
          isVerifiedIncident: false,
          incidentSeverity: VolunteerIncidentSeverity.high,
        ),
      ],
    );
  }

  group('Screens 38–39 Live Map Workflow', () {
    testWidgets(
      'Navigates from Dashboard Map tab, filters markers/list with counts, selects/dismisses marker without exposing private donor address, and opens View details',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerHomeDashboardScreen(
              applicationRecord: buildApprovedVolunteer(),
              liveMapSnapshot: buildSnapshot(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Navigate via Map bottom-nav tab
        await tester.tap(find.text('Map'));
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerLiveMapScreen), findsOneWidget);
        expect(find.text('Updated 10:02 AM'), findsOneWidget);

        // Private donor street address is never exposed on Live Map
        expect(find.textContaining('PRIVATE STREET ADDRESS 99'), findsNothing);

        // 2. Filter counts match actual items
        expect(find.text('All 3'), findsOneWidget);
        expect(find.text('Donations 1'), findsOneWidget);
        expect(find.text('Hubs 1'), findsOneWidget);
        expect(find.text('Incidents 1'), findsOneWidget);
        expect(find.text('NEARBY · 3'), findsOneWidget);

        // Filter to Donations
        await tester.tap(
          find.byKey(const Key('volunteer_live_map_filter_donations')),
        );
        await tester.pumpAndSettle();
        expect(find.text('NEARBY · 1'), findsOneWidget);
        expect(
          find.byKey(const Key('volunteer_live_map_nearby_card_don_1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('volunteer_live_map_nearby_card_hub_1')),
          findsNothing,
        );

        // 3. Select donation marker -> Screen 39 selection card
        await tester.tap(
          find.byKey(const Key('volunteer_live_map_marker_don_1')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_live_map_selection_card')),
          findsOneWidget,
        );
        expect(find.text('1.8 km · 6 min'), findsOneWidget);
        expect(find.text('Urgent'), findsOneWidget);

        // 4. Close selection card with X -> restores Nearby list & preserves Donations filter
        await tester.tap(
          find.byKey(const Key('volunteer_live_map_close_selection_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_live_map_selection_card')),
          findsNothing,
        );
        expect(find.text('NEARBY · 1'), findsOneWidget);

        // 5. Re-select and tap View details -> opens VolunteerTaskDetailsScreen
        await tester.tap(
          find.byKey(const Key('volunteer_live_map_nearby_card_don_1')),
        );
        await tester.pumpAndSettle();
        final viewDetailsBtn = find.byKey(
          const Key('volunteer_live_map_view_details_button'),
        );
        await tester.ensureVisible(viewDetailsBtn);
        await tester.tap(viewDetailsBtn);
        await tester.pumpAndSettle();
        expect(find.byType(VolunteerTaskDetailsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Offline cached map shows outdated warning, distinguishes unverified incidents, and renders EN/TA/SI across 320px–430px without overflow',
      (WidgetTester tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerLiveMapScreen(
              applicationRecord: buildApprovedVolunteer(),
              hasInternetConnection: false,
              snapshot: buildSnapshot(isFromCache: true),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_live_map_offline_banner')),
          findsOneWidget,
        );

        final incCard = find.byKey(
          const Key('volunteer_live_map_nearby_card_inc_1'),
        );
        await tester.ensureVisible(incCard);
        await tester.tap(incCard);
        await tester.pumpAndSettle();
        expect(find.text('Unverified report'), findsOneWidget);

        for (final width in [320.0, 360.0, 390.0, 430.0]) {
          tester.view.physicalSize = Size(width, 852);
          tester.view.devicePixelRatio = 1.0;

          for (final lang in VolunteerLanguage.values) {
            await tester.pumpWidget(
              MaterialApp(
                key: ValueKey('map_${width}_${lang.name}'),
                home: VolunteerLiveMapScreen(
                  applicationRecord: buildApprovedVolunteer(),
                  initialLanguage: lang,
                  snapshot: buildSnapshot(),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'Screen 40 Offline Live Map shows MAP NOT DOWNLOADED, disables download when internet required, displays NEARBY · SAVED LIST, and handles empty offline cache',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerLiveMapScreen(
              applicationRecord: buildApprovedVolunteer(),
              hasInternetConnection: false,
              snapshot: VolunteerLiveMapSnapshot(
                items: buildSnapshot(isFromCache: true).items,
                lastUpdated: DateTime(2026, 12, 7, 9, 41),
                isFromCache: true,
                offlineDownloadInfo: const VolunteerOfflineMapDownloadInfo(
                  regionName: 'Jaffna',
                  downloadSizeLabel: '12 MB',
                  supportsOfflineDownload: true,
                  requiresInternetForDownload: true,
                  isDownloaded: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('MAP NOT DOWNLOADED'), findsOneWidget);
        expect(find.text('Download Jaffna map · 12 MB'), findsOneWidget);
        expect(
          tester
              .widget<OutlinedButton>(
                find.byKey(const Key('volunteer_live_map_download_button')),
              )
              .onPressed,
          isNull,
        );
        expect(find.text('NEARBY · SAVED LIST'), findsOneWidget);

        // Empty offline cache
        await tester.pumpWidget(
          MaterialApp(
            key: const ValueKey('offline_empty_map'),
            home: VolunteerLiveMapScreen(
              applicationRecord: buildApprovedVolunteer(),
              hasInternetConnection: false,
              snapshot: const VolunteerLiveMapSnapshot(
                items: [],
                isFromCache: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No saved locations available offline.'), findsOneWidget);
      },
    );
  });
}
