import 'dart:io';

import 'package:mangayomi/services/local_books/local_directory_access.dart';
import 'package:mangayomi/utils/log/logger.dart';
import 'package:mangayomi/utils/platform_utils.dart';

Future<List<FileSystemEntity>> listLocalDirectory(
  Directory directory, {
  void Function(Object error)? onError,
}) async {
  Object? lost;
  if (isIOS) {
    try {
      final entries = await LocalDirectoryAccess.listDirectory(directory.path);
      if (entries != null) {
        return entries.map((entry) {
          if (entry.isDirectory) return Directory(entry.path);
          if (entry.isFile) return File(entry.path);
          return FileSystemEntity.typeSync(entry.path) ==
                  FileSystemEntityType.directory
              ? Directory(entry.path)
              : File(entry.path);
        }).toList();
      }
    } catch (e) {
      if (LocalDirectoryAccess.isLost(e)) lost = e;
    }
  }

  try {
    return await directory.list(followLinks: true).toList();
  } catch (e) {
    AppLogger.log(
      '[local] cannot list ${directory.path}: ${lost ?? e}',
      logLevel: LogLevel.warning,
    );
    onError?.call(lost ?? e);
    return [];
  }
}

Future<List<Directory>> localDirectories(
  List<FileSystemEntity> entities,
) async {
  final dirs = <Directory>[];
  for (final entity in entities) {
    if (entity is Directory ||
        await _localEntityType(entity) == FileSystemEntityType.directory) {
      dirs.add(entity is Directory ? entity : Directory(entity.path));
    }
  }
  return dirs;
}

Future<List<File>> localFiles(List<FileSystemEntity> entities) async {
  final files = <File>[];
  for (final entity in entities) {
    if (entity is File ||
        await _localEntityType(entity) == FileSystemEntityType.file) {
      files.add(entity is File ? entity : File(entity.path));
    }
  }
  return files;
}

Future<FileSystemEntityType> _localEntityType(FileSystemEntity entity) async {
  try {
    return await FileSystemEntity.type(entity.path, followLinks: true);
  } on FileSystemException {
    return FileSystemEntityType.notFound;
  }
}
