import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi/models/settings.dart';
import 'package:mangayomi/providers/storage_provider.dart';
import 'package:mangayomi/services/automatic_backups.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:path/path.dart' as p;

import '../support/test_paths.dart';

void main() {
  late Directory documents;
  String? opened;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    debugPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugPlatformOverride = null);
    documents = useTestFolders();
    opened = null;
    const channel = MethodChannel(
      'com.kodjodevf.mangayomi.local_directory_access',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, (_) async => opened);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  });

  test('a picked download folder is found where iOS has it now, or the '
      "app's own folder stands in", () async {
    Future<String> folderFor(String picked) async =>
        (await StorageProvider().getDirectory(
          settings: Settings(downloadLocation: picked),
        ))!.path;
    final here = testFolder().path;
    final gone = p.join(here, 'gone');

    expect(await folderFor(''), documents.path);
    expect(await folderFor(here), here);
    expect(await folderFor(gone), documents.path);
    opened = here;
    expect(await folderFor(gone), here);
    opened = gone;
    expect(await folderFor(gone), documents.path);
  });

  test("backups and the database stay in the app's own folder", () async {
    expect(
      (await automaticBackupDirectory('/var/old-install/backup')).path,
      startsWith(documents.path),
    );
    expect(
      (await StorageProvider().getDatabaseDirectory())!.path,
      p.join(documents.path, 'databases'),
    );
  });
}
