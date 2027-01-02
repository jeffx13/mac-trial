import 'dart:io';

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/modules/library/widgets/library_dialogs.dart';
import 'package:mangayomi/repositories/settings_repository.dart';
import 'package:mangayomi/services/local_books/file_scanner.dart';
import 'package:mangayomi/services/local_books/local_folder_providers.dart';
import 'package:mangayomi/services/local_books/local_folders.dart';
import 'package:mangayomi/services/local_books/open_rules.dart';
import 'package:mangayomi/services/local_books/scan_report.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../support/epub.dart';
import '../../support/platform.dart';
import '../../support/test_app.dart';
import '../../support/test_db.dart';
import '../../support/test_paths.dart';

final _released = <Map>[];
final _refused = <String>{};

/// Answers as LocalDirectories.swift does
Future<Object?> _iPhone(MethodCall call) async {
  final path = (call.arguments as Map?)?['path'] as String? ?? '';
  switch (call.method) {
    case 'listDirectory':
      final folder = Directory(path);
      if (!folder.existsSync() || _refused.contains(path)) {
        throw PlatformException(code: 'list_failed');
      }
      return [
        for (final entry in folder.listSync())
          {
            'path': entry.path,
            'type': entry is Directory ? 'directory' : 'file',
            'downloaded': 'yes',
          },
      ];
    case 'releaseDirectory':
      _released.add(call.arguments as Map);
    case 'ensureDownloaded':
      return File(path).existsSync();
  }
  return null;
}

void main() {
  late Directory root;
  late Isar db;
  late ProviderContainer container;
  late Ref ref;
  final refProvider = Provider<Ref>((ref) => ref);

  setUp(() async {
    _released.clear();
    _refused.clear();
    root = useTestFolders();
    db = await openTestDb();
    container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(localFoldersStateProvider, (_, _) {});
    ref = container.read(refProvider);
    const channel = MethodChannel(
      'com.kodjodevf.mangayomi.local_directory_access',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, _iPhone);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  });

  Future<List<String>> told(WidgetTester tester, {bool asked = false}) async {
    await tester.runAsync(() => scanLocalFolders(ref, asked: asked));
    await tester.pumpAndSettle();
    final words = [
      for (final text in tester.widgetList<Text>(find.byType(Text)))
        text.data ?? '',
    ];
    BotToast.cleanAll();
    await tester.pumpAndSettle();
    return words;
  }

  testWidgets(
    'a new install has no books of its own yet, and that is no trouble',
    (tester) async {
      await tester.pumpWidget(testApp(const SizedBox()));
      expect(await told(tester), isEmpty);

      final shelf = p.join(root.path, 'Shelf');
      Directory(shelf).createSync();
      writeEpub(p.join(shelf, 'Dune.epub'), 'Dune');
      container.read(localFoldersStateProvider.notifier).add(shelf);
      expect(await told(tester, asked: true), isEmpty);
      expect(
        [
          for (final f in container.read(localScanReportStateProvider).folders)
            (f.name, f.reach, f.titles),
        ],
        [
          ('local', FolderReach.reachable, 0),
          ('Shelf', FolderReach.reachable, 1),
        ],
      );
    },
    variant: onIPhone,
  );

  testWidgets(
    'a picked folder out of reach is named as the app calls it, once until '
    'the user asks',
    (tester) async {
      await tester.pumpWidget(testApp(const SizedBox()));
      final gone = p.join(root.path, 'elsewhere', 'local');
      final name = container.read(localFoldersStateProvider.notifier).add(gone);
      expect(name, 'Local');
      const message =
          "Couldn't open Local: the folder is no longer accessible. Pick it "
          'again.';
      expect(await told(tester), [message]);
      expect(await told(tester), isEmpty);
      expect(await told(tester, asked: true), [message]);
    },
    variant: onIPhone,
  );

  testWidgets(
    'a folder that goes leaves the access of the others and of the downloads',
    (tester) async {
      final folders = container.read(localFoldersStateProvider.notifier);
      final shelf = p.join(root.path, 'Shelf');
      final inside = p.join(shelf, 'Manga');
      await tester.runAsync(
        () => settingsRepository.update(
          (s) => s
            ..downloadLocation = shelf
            ..earlierDownloadLocations = [p.join(shelf, 'Before')],
        ),
      );
      final name = folders.add(shelf);
      folders
        ..add(inside)
        ..remove(name);
      await tester.pump();
      expect(_released.single['path'], shelf);
      expect(
        _released.single['keeping'],
        containsAll([inside, shelf, p.join(shelf, 'Before')]),
      );
    },
    variant: onIPhone,
  );

  testWidgets('what went wrong in a scan stands in one message', (
    tester,
  ) async {
    await tester.pumpWidget(testApp(const SizedBox()));
    final folders = container.read(localFoldersStateProvider.notifier);
    final shelf = Directory(p.join(root.path, 'Shelf'))..createSync();
    File(p.join(shelf.path, 'Torn.epub')).writeAsStringSync('no book');
    folders
      ..add(shelf.path)
      ..add(p.join(root.path, 'Gone'));
    final [message] = await told(tester, asked: true);
    expect(message.split('\n'), [
      contains('open Gone: the folder is no longer accessible'),
      contains('read Torn.epub: damaged'),
    ]);
  }, variant: onIPhone);

  testWidgets(
    'a title whose folder was deleted in Files can still be deleted, not one '
    'whose folder is only refused',
    (tester) async {
      await tester.runAsync(() async {
        final series = Directory(p.join(root.path, 'Shelf', 'Series'))
          ..createSync(recursive: true);
        writeEpub(p.join(series.path, 'One.epub'), 'One');
        container
            .read(localFoldersStateProvider.notifier)
            .add(p.dirname(series.path));
        await scanLocalFolders(ref);
        final title = db.mangas.filter().nameEqualTo('Series').findFirstSync()!;
        _refused.add(series.path);
        expect(await deleteLocalTitle(title), isFalse);
        expect(db.mangas.getSync(title.id!), isNotNull);
        series.deleteSync(recursive: true);
        expect(await deleteLocalTitle(title), isTrue);
        expect(db.mangas.getSync(title.id!), isNull);
      });
    },
    variant: onIPhone,
  );

  testWidgets(
    "a restored book of the app's own folder is on another device, not behind "
    'a lost folder',
    (tester) async {
      await tester.runAsync(() async {
        expect(await localFolderProblem('local/Dune'), isNull);
        final dune = await openLocalFile('local/Dune.epub', wasHere: false);
        expect(dune.problem, LocalFileProblem.elsewhere);
      });
    },
    variant: onIPhone,
  );
}
