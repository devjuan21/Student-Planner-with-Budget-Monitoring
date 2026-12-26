import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:student_planner/app/app.dart';
import 'package:student_planner/core/neumorphic/neumorphic_connected_folders.dart';
import 'package:student_planner/core/neumorphic/neumorphic_containers.dart';
import 'package:student_planner/core/neumorphic/neumorphic_navigation_dock.dart';

void main() {
  testWidgets(
    'renders floating Neumorphic dock and switches all 5 compact destinations',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const ProviderScope(child: StudentPlannerApp()));
      await tester.pumpAndSettle();

      final dock = find.byType(NeumorphicNavigationDock);
      expect(dock, findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NeumorphicConnectedFolders), findsOneWidget);
      expect(find.text("Today's Schedule"), findsOneWidget);
      expect(find.text('Upcoming Tasks'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(NeumorphicSculptedPanel),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(NeumorphicSculptedPanel), findsOneWidget);

      // Verify all 5 destinations exist inside the dock and work cleanly
      await tester.tap(
        find.descendant(of: dock, matching: find.text('Schedule')),
      );
      await tester.pumpAndSettle();
      expect(find.text('No schedule entries'), findsOneWidget);

      await tester.tap(find.descendant(of: dock, matching: find.text('Tasks')));
      await tester.pumpAndSettle();
      expect(find.text('No tasks recorded'), findsOneWidget);

      await tester.tap(
        find.descendant(of: dock, matching: find.text('Calendar')),
      );
      await tester.pumpAndSettle();
      expect(find.text('No calendar events'), findsOneWidget);

      await tester.tap(
        find.descendant(of: dock, matching: find.text('Budget')),
      );
      await tester.pumpAndSettle();
      expect(find.text('No budget records yet'), findsOneWidget);

      await tester.tap(
        find.descendant(of: dock, matching: find.text('Dashboard')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Budget Overview'), findsOneWidget);

      // Secondary Settings destination & dark mode toggle
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.dark);
    },
  );

  testWidgets('renders NavigationRail on wider viewports', (tester) async {
    tester.view.physicalSize = const Size(900, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: StudentPlannerApp()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NeumorphicNavigationDock), findsNothing);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
