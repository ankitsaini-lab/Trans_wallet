import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:transwallet/products/minKYCScreen/minkycScreen_Controller.dart';
import 'package:transwallet/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('create_mpin_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall methodCall) async => tempDir.path,
        );
    await GetStorage.init();
    await GetStorage().erase();
    Get.reset();
    Get.testMode = true;
    Get.put(ApiService());
  });

  tearDown(() async {
    Get.reset();
    try {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  testWidgets(
    'CreateMpinScreen: back button option is removed from the screen',
    (WidgetTester tester) async {
      final box = GetStorage();
      box.write('mpin_set', false);
      box.write('has_mpin', false);
      box.write('is_mpin_set', false);

      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: CreateMpinScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1: Create MPIN
      expect(find.text('Create MPIN'), findsOneWidget);

      // Back button is not present on Step 1
      expect(find.byIcon(Icons.arrow_back_ios), findsNothing);

      // Enter new MPIN: 5, 6, 7, 8
      for (final digit in ['5', '6', '7', '8']) {
        await tester.tap(find.text(digit));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Step 2: Confirm MPIN
      expect(find.text('Confirm MPIN'), findsOneWidget);

      // Back button option is removed
      expect(find.byIcon(Icons.arrow_back_ios), findsNothing);

      // "Change new MPIN" link is available to return to step 1
      final changeMpinFinder = find.text('Change new MPIN');
      expect(changeMpinFinder, findsOneWidget);
      await tester.tap(changeMpinFinder);
      await tester.pumpAndSettle();

      // Returned to Step 1
      expect(find.text('Create MPIN'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios), findsNothing);
    },
  );

  testWidgets(
    'CreateMpinScreen: clearing or deleting on Confirm MPIN screen does not clear new MPIN',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: CreateMpinScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1: Create MPIN
      expect(find.text('Create MPIN'), findsOneWidget);

      // Enter new MPIN: 5, 6, 7, 8
      for (final digit in ['5', '6', '7', '8']) {
        await tester.tap(find.text(digit));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Step 2: Confirm MPIN
      expect(find.text('Confirm MPIN'), findsOneWidget);

      // Enter 2 digits in Confirm MPIN: 5, 6
      await tester.tap(find.text('5'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('6'));
      await tester.pump(const Duration(milliseconds: 50));

      // Now tap backspace twice to delete the 2 digits
      final backspaceFinder = find.byIcon(Icons.backspace_outlined);
      expect(backspaceFinder, findsOneWidget);

      await tester.tap(backspaceFinder);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(backspaceFinder);
      await tester.pump(const Duration(milliseconds: 50));

      // Tap backspace a 3rd time (when confirm MPIN is already empty)
      await tester.tap(backspaceFinder);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      // Assert: Must STILL be on Confirm MPIN screen!
      // New MPIN was NOT cleared or affected!
      expect(find.text('Confirm MPIN'), findsOneWidget);
      expect(find.text('Create MPIN'), findsNothing);

      // Long press backspace to trigger onClear
      await tester.longPress(backspaceFinder);
      await tester.pumpAndSettle();

      // Assert: Still on Confirm MPIN screen!
      expect(find.text('Confirm MPIN'), findsOneWidget);

      // Enter mismatched PIN: 5, 6, 7, 9
      for (final digit in ['5', '6', '7', '9']) {
        await tester.tap(find.text(digit));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Assert: Shows error "MPINs do not match. Try again." and STILL on Confirm MPIN screen
      expect(find.text('MPINs do not match. Try again.'), findsOneWidget);
      expect(find.text('Confirm MPIN'), findsOneWidget);

      // Now tap "Change new MPIN" link to intentionally go back to step 1
      final changeMpinFinder = find.text('Change new MPIN');
      expect(changeMpinFinder, findsOneWidget);
      await tester.tap(changeMpinFinder);
      await tester.pumpAndSettle();

      // Assert: Now on Step 1 (Create MPIN)
      expect(find.text('Create MPIN'), findsOneWidget);
    },
  );
}
