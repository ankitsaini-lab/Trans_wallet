import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:transwallet/products/Profile%20screen/profilescreen_Controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ProfilescreenController formattedVersion updates dynamically', () async {
    PackageInfo.setMockInitialValues(
      appName: 'Transcorp Wallet',
      packageName: 'com.transcorp.wallet',
      version: '1.0.10',
      buildNumber: '11',
      buildSignature: '',
    );

    final controller = ProfilescreenController();
    expect(controller.formattedVersion, equals('Transcorp'));

    await controller.fetchAppVersion();

    expect(controller.appVersion.value, equals('1.0.10'));
    expect(controller.appBuildNumber.value, equals('11'));
    expect(controller.formattedVersion, equals('Transcorp v1.0.10'));
  });
}
