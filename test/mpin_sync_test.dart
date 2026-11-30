import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:transwallet/services/app_lock_service.dart';
import 'package:transwallet/services/auth_service.dart';
import 'package:transwallet/widgets/setup_mpin_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mpin_sync_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall methodCall) async => tempDir.path,
        );
    await GetStorage.init();
    await GetStorage().erase();
    Get.reset();
    Get.testMode = true;
  });

  tearDown(() async {
    Get.reset();
    try {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  test('MPIN state synchronization: mpinSet = true', () {
    final box = GetStorage();

    // Simulate backend response with mpinSet: true
    final data = {
      'name': 'ankit kumar saini',
      'mpinSet': true,
    };

    final bool isMpinConfigured = data['mpinSet'] == true ||
        data['hasMpin'] == true ||
        data['isMpinSet'] == true;
    box.write('has_mpin', isMpinConfigured);
    box.write('mpin_set', isMpinConfigured);
    box.write('is_mpin_set', isMpinConfigured);

    expect(isUserMpinConfigured, true);
    expect(box.read<bool>('mpin_set'), true);
    expect(box.read<bool>('has_mpin'), true);
  });

  test('MPIN state synchronization: mpinSet = false', () {
    final box = GetStorage();
    box.write('mpin_set', true);
    box.write('saved_mpin', '1234');

    // Simulate backend response with mpinSet: false
    final data = {
      'name': 'ankit kumar saini',
      'mpinSet': false,
    };

    final bool isMpinConfigured = data['mpinSet'] == true ||
        data['hasMpin'] == true ||
        data['isMpinSet'] == true;
    box.write('has_mpin', isMpinConfigured);
    box.write('mpin_set', isMpinConfigured);
    box.write('is_mpin_set', isMpinConfigured);
    if (!isMpinConfigured) {
      box.remove('saved_mpin');
      box.remove('remembered_mpin');
    }

    expect(isUserMpinConfigured, false);
    expect(box.read<bool>('mpin_set'), false);
    expect(box.read<bool>('has_mpin'), false);
    expect(box.read<String>('saved_mpin'), isNull);
  });

  test('App Lock is disabled when mpinSet is false, and enabled when true', () async {
    final box = GetStorage();
    box.write('is_logged_in', true);
    box.write('accessToken', 'test_token');
    box.write('has_mpin', false);
    box.write('mpin_set', false);
    box.write('is_mpin_set', false);

    Get.put(AuthService());
    final lockService = Get.put(AppLockService());
    await lockService.init();

    // When MPIN is false:
    expect(lockService.hasMpin, isFalse);
    expect(lockService.isAppLockEnabled, isFalse);
    expect(lockService.canAppLock, isFalse);

    // Manual lock must be aborted
    lockService.lockApp();
    expect(lockService.isLocked.value, isFalse);

    // Cold start lock must be aborted
    lockService.lockForColdStart();
    expect(lockService.isLocked.value, isFalse);

    // Setting app lock enabled directly should reject when hasMpin is false
    lockService.setAppLockEnabled(true);
    expect(lockService.isAppLockEnabled, isFalse);
    expect(box.read<bool>('app_lock_enabled'), isFalse);

    // Now user sets MPIN (mpinSet = true)
    box.write('has_mpin', true);
    box.write('mpin_set', true);
    box.write('is_mpin_set', true);
    box.write('saved_mpin', '1234');
    lockService.setAppLockEnabled(true);

    expect(lockService.hasMpin, isTrue);
    expect(lockService.isAppLockEnabled, isTrue);
    expect(lockService.canAppLock, isTrue);

    // Now locking works as expected
    lockService.lockApp();
    expect(lockService.isLocked.value, isTrue);
  });
}
