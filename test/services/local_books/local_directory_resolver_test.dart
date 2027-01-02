import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi/models/settings.dart';
import 'package:mangayomi/services/local_books/folder_listing.dart';
import 'package:mangayomi/services/local_books/local_directory_resolver.dart';
import 'package:mangayomi/services/local_books/scan_report.dart';
import 'package:path/path.dart' as p;

import '../../support/test_paths.dart';

void main() {
  late Directory temp;

  setUp(() async {
    temp = testFolder();
  });

  test('normalizePath uses single forward slashes', () {
    expect(normalizePath(r'a\b//c\\d'), 'a/b/c/d');
  });

  test(
    'a folder that exists resolves to itself, non-ASCII names included',
    () async {
      final dir = await Directory(p.join(temp.path, '漫画 ライブラリ')).create();
      final resolved = await resolveLocalFolder(
        LocalFolder(name: 'Shelf', path: dir.path),
      );
      expect(resolved.path, dir.path);
      expect(resolved.exists, isTrue);
    },
  );

  test('a missing folder is reported missing', () async {
    final missing = p.join(temp.path, 'moved');
    final resolved = await resolveLocalFolder(
      LocalFolder(name: 'Shelf', path: missing),
    );
    expect(resolved.exists, isFalse);
    expect(resolved.reach, FolderReach.cantReach);
  });

  test(
    'a listing that throws is reported, and an empty folder is not',
    () async {
      final errors = <Object>[];
      final empty = await listLocalDirectory(temp, onError: errors.add);
      expect(empty, isEmpty);
      expect(errors, isEmpty);

      final gone = await listLocalDirectory(
        Directory(p.join(temp.path, 'gone')),
        onError: errors.add,
      );
      expect(gone, isEmpty);
      expect(errors, hasLength(1));
    },
  );
}
