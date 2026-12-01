import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:aran/modules/nearfix/home/repositories/customer_saved_address_repository.dart';
import 'package:aran/modules/nearfix/home/screens/customer_saved_addresses_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const repository = CustomerSavedAddressRepository();
  final add = find.byKey(const ValueKey('add_saved_address'));
  final save = find.byKey(const ValueKey('save_address'));
  Finder field(String name) => find.byKey(ValueKey('address_$name'));

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String name, String value) async {
    final input = field(name);
    await tester.ensureVisible(input);
    await tester.pumpAndSettle();
    await tester.enterText(input, value);
    await tester.pumpAndSettle();
  }

  testWidgets('keeps the address cards and blank form top-aligned on desktop', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(home: CustomerSavedAddressesScreen()),
    );
    await tester.pumpAndSettle();

    final header = tester.getRect(find.byType(AppBar));
    final firstCard = tester.getRect(find.byType(Card).first);
    expect(firstCard.top - header.bottom, inInclusiveRange(12, 16));
    expect(firstCard.center.dx, closeTo(header.center.dx, 1));
    expect(firstCard.width, lessThanOrEqualTo(520));
    expect(find.byTooltip('Back').hitTestable(), findsOneWidget);
    final edit = tester.getCenter(
      find.byKey(const ValueKey('edit_address_sample-home')),
    );
    final delete = tester.getCenter(
      find.byKey(const ValueKey('delete_address_sample-home')),
    );
    expect(edit.dy, closeTo(delete.dy, 1));
    expect(edit.dx, lessThan(delete.dx));

    final newLocation = find.text('New Location');
    expect(newLocation, findsOneWidget);
    expect(
      tester.getTopLeft(newLocation).dy,
      greaterThan(tester.getBottomLeft(add).dy),
    );
    expect(
      tester.getTopLeft(field('city')).dy,
      tester.getTopLeft(field('postal')).dy,
    );
    for (final name in ['label', 'street', 'city', 'postal']) {
      expect(
        tester.widget<TextFormField>(field(name)).controller?.text,
        isEmpty,
      );
    }
    await enter(tester, 'city', 'Unsaved city');
    await tap(tester, find.byTooltip('Close'));
    expect(newLocation, findsNothing);
    await tap(tester, add);
    expect(newLocation, findsOneWidget);
    expect(
      tester.widget<TextFormField>(field('city')).controller?.text,
      isEmpty,
    );
  });

  testWidgets('adds, persists, and edits one address with a single default', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: CustomerSavedAddressesScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('No. 42, Galle Road, Colombo 03.'), findsOneWidget);
    expect(
      find.text('Level 12, World Trade Center, Echelon Square, Colombo 01.'),
      findsOneWidget,
    );
    expect(find.text('Demo address'), findsNWidgets(2));
    expect(find.text('DEFAULT'), findsOneWidget);

    await tap(tester, add);
    expect(find.text('New Location'), findsOneWidget);
    await tap(tester, save);
    expect(find.text('This field is required.'), findsNWidgets(4));
    expect(await repository.load(), hasLength(2));
    await enter(tester, 'label', '  Parents  ');
    await enter(tester, 'street', '  1 Sample Road   ');
    await enter(tester, 'city', '  Kandy ');
    await enter(tester, 'postal', '1234');
    await tap(tester, save);
    expect(find.text('Enter a five-digit postal code.'), findsOneWidget);
    expect(await repository.load(), hasLength(2));
    await enter(tester, 'postal', ' 20000 ');
    await tap(tester, save);
    expect(find.text('New Location'), findsNothing);
    expect(find.text('Parents'), findsOneWidget);
    expect(find.text('1 Sample Road, Kandy.'), findsOneWidget);
    expect(find.text('Address saved locally.'), findsOneWidget);
    final addresses = await repository.load();
    final added = addresses.singleWhere(
      (address) => address.label == 'Parents',
    );
    expect(added.postalCode, '20000');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      const MaterialApp(home: CustomerSavedAddressesScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Parents'), findsOneWidget);
    final edit = find.byKey(ValueKey('edit_address_${added.id}'));
    await tap(tester, edit);
    expect(find.text('Edit Location'), findsOneWidget);
    expect(find.text('Update Address'), findsOneWidget);
    expect(find.text('20000'), findsOneWidget);
    await enter(tester, 'label', 'Family');
    await tap(tester, find.byTooltip('Close'));
    expect(find.text('Parents'), findsOneWidget);
    expect(find.text('Family'), findsNothing);

    await tap(tester, edit);
    await enter(tester, 'label', 'Family');
    await tap(tester, field('default'));
    await tap(tester, save);
    expect(find.text('DEFAULT'), findsOneWidget);
    final edited = await repository.load();
    expect(edited, hasLength(3));
    expect(edited.singleWhere((address) => address.isDefault).id, added.id);
    expect(
      edited.singleWhere((address) => address.id == added.id).label,
      'Family',
    );
  });

  testWidgets(
    'delete requires confirmation and preserves an empty saved list',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: CustomerSavedAddressesScreen()),
      );
      await tester.pumpAndSettle();
      Future<void> confirmDelete(String id, String button) async {
        await tap(tester, find.byKey(ValueKey('delete_address_$id')));
        final dialog = find.byType(AlertDialog);
        expect(find.text('Delete Address'), findsOneWidget);
        expect(
          find.text('Are you sure you want to delete this saved address?'),
          findsOneWidget,
        );
        await tap(
          tester,
          find.descendant(of: dialog, matching: find.text(button)),
        );
      }

      await confirmDelete('sample-home', 'Cancel');
      expect(await repository.load(), hasLength(2));
      await confirmDelete('sample-home', 'Delete');
      expect((await repository.load()).single.isDefault, isTrue);
      await confirmDelete('sample-work', 'Delete');
      expect(find.text('No saved addresses yet.'), findsOneWidget);
      expect(await repository.load(), isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        const MaterialApp(home: CustomerSavedAddressesScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.text('No saved addresses yet.'), findsOneWidget);
      await tap(tester, add);
      await enter(tester, 'label', 'Gym');
      await enter(tester, 'street', '4 Example Road');
      await enter(tester, 'city', 'Jaffna');
      await enter(tester, 'postal', '40000');
      await tap(tester, save);
      expect((await repository.load()).single.isDefault, isTrue);
    },
  );

  testWidgets('Tamil labels and long addresses fit a compact viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final preference = NearFixCustomerLocale();
    addTearDown(preference.dispose);
    await preference.save(const Locale('ta'));
    await tester.pumpWidget(
      NearFixCustomerLocaleScope(
        locale: preference,
        child: const MaterialApp(home: CustomerSavedAddressesScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('சேமித்த முகவரிகள்'), findsOneWidget);
    expect(find.text('புதிய முகவரியைச் சேர்'), findsOneWidget);
    expect(
      find.text('Level 12, World Trade Center, Echelon Square, Colombo 01.'),
      findsOneWidget,
    );
    await tap(tester, add);
    expect(find.text('புதிய இருப்பிடம்'), findsOneWidget);
    await enter(tester, 'postal', 'zip');
    await tap(tester, save);
    expect(
      find.text('ஐந்து இலக்க அஞ்சல் குறியீட்டை உள்ளிடவும்.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
