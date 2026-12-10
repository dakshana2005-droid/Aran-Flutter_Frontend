import 'package:aran/modules/rescuelink/volunteers/l10n/volunteer_registration_l10n.dart';
import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_my_tasks_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  VolunteerApplicationRecord buildApprovedVolunteer() {
    return VolunteerApplicationRecord(
      applicationId: 'APP-MT-1',
      applicantName: 'Suresh Kumar',
      maskedPhoneNumber: '+94 77 ••• 4521',
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['First aid / Medical'],
      availability: 'Anytime',
      travelDistance: 'Up to 25 km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••1234',
      submittedAt: DateTime(2026, 11, 10, 9, 0),
      status: VolunteerApplicationStatus.approved,
      volunteerId: 'VOL-1024',
      approvedAt: DateTime(2026, 11, 11, 10, 0),
      hasApprovedVolunteerRole: true,
    );
  }

  VolunteerTaskItem buildTask({
    required String id,
    required String ref,
    required String title,
    VolunteerPickupStage pickupStage = VolunteerPickupStage.accepted,
    VolunteerDeliveryStage deliveryStage = VolunteerDeliveryStage.collected,
  }) {
    return VolunteerTaskItem(
      id: id,
      referenceCode: ref,
      title: title,
      generalArea: 'Nallur',
      category: VolunteerTaskCategory.donationPickup,
      distanceLabel: '3.2 km',
      timeAgoLabel: '5 min ago',
      quantityAndWeightLabel: '20 packs',
      priority: VolunteerTaskPriority.normal,
      deliveryMethod: VolunteerDeliveryMethod.localDelivery,
      requiredSkills: const [],
      completionWindow: const Duration(hours: 2),
      pickupWindowLabel: 'Today',
      deliveryDestinationName: 'Jaffna Relief Centre',
      deliveryDistanceLabel: '3.2 km left',
      deliveryEtaLabel: '10:20 AM',
      pickupStage: pickupStage,
      deliveryStage: deliveryStage,
      isAssigned: true,
      status: VolunteerTaskStatus.assigned,
    );
  }

  group('Screens 41–42 My Tasks Workflow', () {
    testWidgets(
      'Displays Active, Completed, Cancelled tabs with actual counts, continuation routing, Saved·syncing, My incident reports, and Screen 42 empty cancelled state',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        VolunteerTaskItem? continuedTask;
        var findNewTasksTapped = false;

        final active1 = buildTask(
          id: 't1',
          ref: 'Task DN-4082',
          title: 'Food packs · Local delivery',
          pickupStage: VolunteerPickupStage.collected,
          deliveryStage: VolunteerDeliveryStage.onTheWay,
        );
        final active2 = buildTask(
          id: 't2',
          ref: 'Task DN-4079',
          title: 'Medical kits · Hub transfer',
          pickupStage: VolunteerPickupStage.collected,
          deliveryStage: VolunteerDeliveryStage.arrived,
        );
        final completed1 = buildTask(
          id: 't3',
          ref: 'Task DN-4001',
          title: 'Water bottles · Local delivery',
          pickupStage: VolunteerPickupStage.collected,
          deliveryStage: VolunteerDeliveryStage.delivered,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerMyTasksScreen(
              applicationRecord: buildApprovedVolunteer(),
              activeTasks: [active1, active2],
              completedTasks: [completed1],
              cancelledTasks: const [],
              syncStatesByTaskId: const {
                't2': VolunteerTaskSyncState.savedSyncing,
              },
              sentIncidentCount: 1,
              pendingIncidentCount: 1,
              onContinueTask: (t) => continuedTask = t,
              onFindNewTasks: () => findNewTasksTapped = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Active (2)'), findsOneWidget);
        expect(find.text('Completed (1)'), findsOneWidget);
        expect(find.text('Cancelled (0)'), findsOneWidget);
        expect(find.text('1 in progress · 1 syncing'), findsOneWidget);
        expect(find.text('On the way'), findsOneWidget);
        expect(find.text('Saved · syncing'), findsOneWidget);
        expect(find.text('1 sent · 1 pending sync'), findsOneWidget);

        // Continue delivery button invokes callback with active1
        await tester.tap(
          find.byKey(const Key('volunteer_my_tasks_continue_t1')),
        );
        await tester.pumpAndSettle();
        expect(continuedTask?.id, 't1');

        // Completed tab
        await tester.tap(
          find.byKey(const Key('volunteer_my_tasks_tab_completed')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_my_tasks_completed_card_t3')),
          findsOneWidget,
        );

        // Cancelled tab -> Screen 42 empty state + Find new tasks
        await tester.tap(
          find.byKey(const Key('volunteer_my_tasks_tab_cancelled')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Nothing cancelled'), findsOneWidget);
        expect(find.text('No cancelled tasks'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('volunteer_my_tasks_find_new_button')),
        );
        await tester.pumpAndSettle();
        expect(findNewTasksTapped, isTrue);
      },
    );

    testWidgets(
      'Renders EN, TA, SI across 320px, 360px, 390px, and 430px without overflow',
      (WidgetTester tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final width in [320.0, 360.0, 390.0, 430.0]) {
          tester.view.physicalSize = Size(width, 852);
          tester.view.devicePixelRatio = 1.0;

          for (final lang in VolunteerLanguage.values) {
            await tester.pumpWidget(
              MaterialApp(
                key: ValueKey('mt_${width}_${lang.name}'),
                home: VolunteerMyTasksScreen(
                  applicationRecord: buildApprovedVolunteer(),
                  initialLanguage: lang,
                  activeTasks: [
                    buildTask(
                      id: 't1',
                      ref: 'Task DN-4082',
                      title: 'Food packs · Local delivery',
                      pickupStage: VolunteerPickupStage.collected,
                      deliveryStage: VolunteerDeliveryStage.onTheWay,
                    ),
                  ],
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
      },
    );
  });
}
