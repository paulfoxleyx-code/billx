import 'package:billx_storage/billx_storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(BillxStoragePlatform.channelName);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('invokes native plugin channel methods with expected arguments', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'getAndroidSdkInt':
          return 34;
        case 'hasLegacyWritePermission':
          return true;
        case 'requestLegacyWritePermission':
          return true;
        case 'saveAutoBackup':
          return <Object?, Object?>{
            'id': 'content://media/external/file/42',
            'name': 'BillX_Backup_Store_2026-12-07.xlsx',
            'modifiedAtMillis': 1700000000000,
            'sizeBytes': 3,
            'locationLabel': 'Documents/BillX',
          };
        case 'listOwnedBackups':
          return <Object?>[
            <Object?, Object?>{
              'id': 'content://media/external/file/42',
              'name': 'BillX_Backup_Store_2026-12-07.xlsx',
              'modifiedAtMillis': 1700000000000,
              'sizeBytes': 3,
              'locationLabel': 'Documents/BillX',
            },
          ];
        case 'deleteOwnedBackup':
          return true;
      }
      return null;
    });

    expect(await BillxStoragePlatform.getAndroidSdkInt(), 34);
    expect(await BillxStoragePlatform.hasLegacyWritePermission(), isTrue);
    expect(await BillxStoragePlatform.requestLegacyWritePermission(), isTrue);

    final saved = await BillxStoragePlatform.saveAutoBackup(
      fileName: 'BillX_Backup_Store_2026-12-07.xlsx',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    expect(saved.id, 'content://media/external/file/42');
    expect(saved.locationLabel, 'Documents/BillX');

    final listed = await BillxStoragePlatform.listOwnedBackups();
    expect(listed, hasLength(1));
    expect(listed.single.name, 'BillX_Backup_Store_2026-12-07.xlsx');

    expect(
      await BillxStoragePlatform.deleteOwnedBackup(id: saved.id),
      isTrue,
    );
    expect(calls.map((c) => c.method), [
      'getAndroidSdkInt',
      'hasLegacyWritePermission',
      'requestLegacyWritePermission',
      'saveAutoBackup',
      'listOwnedBackups',
      'deleteOwnedBackup',
    ]);
  });
}
