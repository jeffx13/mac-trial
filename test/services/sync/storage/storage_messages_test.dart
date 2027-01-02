import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi/l10n/generated/app_localizations_en.dart';
import 'package:mangayomi/models/sync_preference.dart';
import 'package:mangayomi/services/sync/storage/storage_providers.dart';
import 'package:mangayomi/services/sync_server.dart';
import 'package:mangayomi_sync/mangayomi_sync.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/test_app.dart';
import '../../../support/test_db.dart';
import '../../../support/test_paths.dart';
import 'memory_storage.dart';

void main() {
  testWidgets('files that cannot be read are told at the end, all in one '
      'message, and only once', (tester) async {
    useTestFolders();
    final storage = MemoryStorage();
    Uint8List zipped(String text) =>
        Uint8List.fromList(gzip.encode(utf8.encode(text)));
    storage.files
      ..['sync/${'1' * 16}-00000001-changes.json.gz'] = zipped(
        '{"version": 2, "device": "PC"}',
      )
      ..['sync/${'2' * 16}-00000001-changes.json.gz'] = zipped(
        '{"version": 2, "device": "Mac"}',
      );
    final db = (await tester.runAsync(openTestDb))!;
    db.writeTxnSync(
      () => db.syncPreferences.putSync(
        SyncPreference(
          syncId: 1,
          server: 'https://cloud.example.org',
          storage: SyncPreference.webDav,
          syncOn: true,
        ),
      ),
    );
    final store = MemorySyncStore();
    final container = ProviderContainer(
      overrides: [
        syncStorageProvider.overrideWith((ref) async => storage),
        syncStorageDeviceProvider.overrideWith(
          (ref) async => (id: '3' * 16, name: 'phone'),
        ),
        syncStorageStoreProvider.overrideWith(
          (ref) async => (store: store as SyncStore, clear: () async {}),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(testApp(const SizedBox()));
    final l10n = AppLocalizationsEn();

    Future<List<String>> told() async {
      await tester.runAsync(
        () => container
            .read(syncServerProvider(syncId: 1).notifier)
            .startSync(l10n, false),
      );
      await tester.pumpAndSettle();
      final words = [
        for (final text in tester.widgetList<Text>(find.byType(Text)))
          text.data ?? '',
      ];
      BotToast.cleanAll();
      await tester.pumpAndSettle();
      return words;
    }

    expect(await told(), [
      '${l10n.storage_file_newer('PC')}\n${l10n.storage_file_newer('Mac')}',
    ]);
    expect(await told(), [l10n.sync_finished]);
  });
}
