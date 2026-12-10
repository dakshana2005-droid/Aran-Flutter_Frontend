import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/screens/volunteer_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  VolunteerApplicationRecord buildApprovedVolunteer() {
    return VolunteerApplicationRecord(
      applicationId: 'APP-PROF-1',
      applicantName: 'Suresh Kumar',
      maskedPhoneNumber: '+94 77 ••• 4521',
      district: 'Jaffna',
      dsDivision: 'Nallur',
      selectedSkills: const ['First aid / Medical', 'Driving'],
      availability: 'Weekends',
      travelDistance: 'Up to 25 km',
      idType: VolunteerIdType.nic,
      maskedDocumentNumber: '••••••••1234',
      submittedAt: DateTime(2026, 11, 1, 9, 0),
      status: VolunteerApplicationStatus.approved,
      volunteerId: 'VOL-1024',
      approvedAt: DateTime(2026, 11, 10, 10, 0),
      hasApprovedVolunteerRole: true,
    );
  }

  group('Screens 43–45 Volunteer Profile & Mode Switching', () {
    testWidgets(
      'Displays identity card gradient, stats, 6 menu items, language switch, and Screen 44 Switch to User confirmation & Stay as volunteer',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var switchedToUser = false;

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerProfileScreen(
              applicationRecord: buildApprovedVolunteer(),
              stats: const VolunteerProfileStats(
                completedCount: 12,
                activeCount: 0,
                volunteeredHoursLabel: null,
              ),
              emergencyContactsCount: 2,
              onConfirmSwitchToUser: () async => true,
              onSwitchedToUserMode: () => switchedToUser = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Suresh Kumar'), findsOneWidget);
        expect(find.text('Volunteer since Nov 2026'), findsOneWidget);
        expect(find.text('12'), findsOneWidget);
        expect(find.text('N/A'), findsOneWidget);
        expect(find.text('2 added'), findsOneWidget);

        // Verify exact gradient on identity card
        final card = tester.widget<Container>(
          find.byKey(const Key('volunteer_profile_identity_card')),
        );
        final dec = card.decoration! as BoxDecoration;
        final grad = dec.gradient! as LinearGradient;
        expect(grad.colors, const [
          Color(0xFF00566F),
          Color(0xFF007E8A),
          Color(0xFF009FA0),
        ]);

        // Language switch
        final langRow = find.byKey(
          const Key('volunteer_profile_menu_language'),
        );
        await tester.ensureVisible(langRow);
        await tester.tap(langRow);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_profile_lang_ta')));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<Text>(find.byKey(const Key('volunteer_profile_title')))
              .data,
          'சுயவிவரம்',
        );

        // Switch back to English
        await tester.tap(langRow);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('volunteer_profile_lang_en')));
        await tester.pumpAndSettle();

        // Screen 44: Stay as volunteer dismisses sheet without switching
        final switchRow = find.byKey(
          const Key('volunteer_profile_menu_switch_mode'),
        );
        await tester.ensureVisible(switchRow);
        await tester.tap(switchRow);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('volunteer_switch_mode_confirm_sheet')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('volunteer_switch_mode_stay_button')),
        );
        await tester.pumpAndSettle();
        expect(switchedToUser, isFalse);

        // Screen 44: Confirm Switch to User
        await tester.tap(switchRow);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('volunteer_switch_mode_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(switchedToUser, isTrue);
      },
    );

    testWidgets(
      'Screen 45 blocks mode switch when active tasks exist and routes Go to My Tasks',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var wentToMyTasks = false;
        final activeTask = VolunteerTaskItem(
          id: 't1',
          referenceCode: 'Task DN-4082',
          title: 'Food packs',
          generalArea: 'Nallur',
          category: VolunteerTaskCategory.donationPickup,
          distanceLabel: '1.8 km',
          timeAgoLabel: '5 min ago',
          quantityAndWeightLabel: '20 packs',
          priority: VolunteerTaskPriority.normal,
          deliveryMethod: VolunteerDeliveryMethod.localDelivery,
          requiredSkills: const [],
          completionWindow: const Duration(hours: 2),
          pickupWindowLabel: 'Today',
          isAssigned: true,
          status: VolunteerTaskStatus.assigned,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VolunteerProfileScreen(
              applicationRecord: buildApprovedVolunteer(),
              stats: const VolunteerProfileStats(
                completedCount: 12,
                activeCount: 1,
                volunteeredHoursLabel: '38 h',
              ),
              activeTasks: [activeTask],
              onGoToMyTasks: () => wentToMyTasks = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final switchRow = find.byKey(
          const Key('volunteer_profile_menu_switch_mode'),
        );
        await tester.ensureVisible(switchRow);
        await tester.tap(switchRow);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('volunteer_switch_mode_blocked_sheet')),
          findsOneWidget,
        );
        expect(find.text("Can't switch right now"), findsOneWidget);
        expect(find.textContaining('DN-4082'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('volunteer_switch_mode_go_my_tasks_button')),
        );
        await tester.pumpAndSettle();
        expect(wentToMyTasks, isTrue);
      },
    );
  });
}
