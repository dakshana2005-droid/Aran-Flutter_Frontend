import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo.dart';
import 'package:aran/modules/aran/authentication/widgets/aran_logo_placeholder.dart';

void main() {
  Widget wrapWidget(Widget child) {
    return MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AranLogo Widget Tests', () {
    testWidgets('renders AranLogo with default settings', (tester) async {
      await tester.pumpWidget(wrapWidget(const AranLogo()));

      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);

      final imageWidget = tester.widget<Image>(imageFinder);
      expect(imageWidget.semanticLabel, equals('ARAN Logo'));
      expect(imageWidget.height, equals(96.0));
      expect(imageWidget.fit, equals(BoxFit.contain));

      final assetImage = imageWidget.image as AssetImage;
      expect(assetImage.assetName, equals(AppAssets.logo));
    });

    testWidgets(
      'renders AranLogo header factory with expected height and alignment',
      (tester) async {
        await tester.pumpWidget(wrapWidget(const AranLogo.header()));

        final imageWidget = tester.widget<Image>(find.byType(Image));
        expect(imageWidget.height, equals(44.0));
        expect(imageWidget.alignment, equals(Alignment.centerLeft));
      },
    );

    testWidgets('renders AranLogo hero factory with expected height', (
      tester,
    ) async {
      await tester.pumpWidget(wrapWidget(const AranLogo.hero()));

      final imageWidget = tester.widget<Image>(find.byType(Image));
      expect(imageWidget.height, equals(130.0));
    });

    testWidgets('renders AranLogoPlaceholder adapting to AranLogo', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWidget(const AranLogoPlaceholder(size: 75.0)),
      );

      expect(find.byType(AranLogo), findsOneWidget);
      final imageWidget = tester.widget<Image>(find.byType(Image));
      expect(imageWidget.height, equals(75.0));
    });
  });
}
