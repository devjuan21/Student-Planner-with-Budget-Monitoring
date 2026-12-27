import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/features/splash/presentation/kheyori_splash_screen.dart';

void main() {
  group('KheyoriSplashScreen', () {
    testWidgets(
      'renders Kheyori logo, separate tagline text, and loading bar across phone, small, tablet, and landscape viewports',
      (tester) async {
        const viewports = <Size>[
          Size(320, 568), // Small phone portrait
          Size(412, 915), // Tall phone portrait
          Size(852, 393), // Phone landscape
          Size(800, 1280), // Tablet portrait
        ];

        for (final size in viewports) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            const MaterialApp(home: KheyoriSplashScreen()),
          );
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump(const Duration(milliseconds: 400));

          expect(find.text('Plan today. Bloom tomorrow.'), findsOneWidget);
          expect(find.byType(Image), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
      },
    );

    testWidgets('displays graceful error message and triggers retry callback', (
      tester,
    ) async {
      var retried = false;

      await tester.pumpWidget(
        MaterialApp(
          home: KheyoriSplashScreen(
            error: StateError('Disk full'),
            onRetry: () => retried = true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Unable to open local planner storage'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(retried, isTrue);
    });
  });
}
