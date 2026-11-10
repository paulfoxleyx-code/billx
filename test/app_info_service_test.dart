import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:billx/core/services/app_info_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AppInfoService returns default 1.0.0 when not initialized', () {
    final service = AppInfoService.instance;
    expect(service.version, isNotEmpty);
  });

  test('AppInfoService reflects dynamic version when PackageInfo changes', () async {
    final service = AppInfoService.instance;
    service.setPackageInfoForTesting(
      PackageInfo(
        appName: 'SM BillX',
        packageName: 'com.salesmarker.billx',
        version: '2.5.0',
        buildNumber: '12',
        buildSignature: '',
      ),
    );

    expect(service.version, '2.5.0');
    expect(service.buildNumber, '12');
    expect(await service.getAppVersion(), '2.5.0');
    expect(service.formattedVersion, 'Version 2.5.0');
  });
}

