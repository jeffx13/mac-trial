// Android picker paths may not work in dart:io, try other mounts too
import 'dart:io';

import 'package:external_path/external_path.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:mangayomi/models/settings.dart' show LocalFolder;
import 'package:mangayomi/providers/storage_provider.dart';
import 'package:mangayomi/services/local_books/folder_rules.dart';
import 'package:mangayomi/services/local_books/local_directory_access.dart';
import 'package:mangayomi/services/local_books/scan_report.dart';
import 'package:mangayomi/utils/log/logger.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:path/path.dart' as p;

String normalizePath(String path) {
  return path.replaceAll('\\', '/').replaceAll(RegExp('/+'), '/');
}

typedef ResolvedLocalFolder = ({
  String path,
  bool exists,
  FolderReach reach,
  bool followed,
});

/// On Android asking opens settings, only do it on a user action
Future<ResolvedLocalFolder> resolveLocalFolder(
  LocalFolder folder, {
  bool ask = false,
}) async {
  final dirPath = folder.path!.trim();
  final own = isOwnFolder(folder);
  Future<bool> reachable(String path) async {
    try {
      return await Directory(path).exists();
    } on FileSystemException {
      return false;
    }
  }

  final followed = await LocalDirectoryAccess.resolvedPath(dirPath);
  if (followed != null &&
      comparablePath(followed, ignoreCase: false) !=
          comparablePath(dirPath, ignoreCase: false) &&
      await reachable(followed)) {
    return (
      path: followed,
      exists: true,
      reach: FolderReach.reachable,
      followed: true,
    );
  }
  ResolvedLocalFolder at(String path) =>
      (path: path, exists: true, reach: FolderReach.reachable, followed: false);
  final here = at(dirPath);
  var lost = false;
  if (await reachable(dirPath)) return here;
  // iOS: after restart list via the bookmark before using dart:io
  if (isIOS && !own) {
    try {
      await LocalDirectoryAccess.listDirectory(dirPath);
    } on PlatformException catch (e) {
      lost = LocalDirectoryAccess.isLost(e);
    }
    if (await reachable(dirPath)) return here;
  }
  if (isAndroid) {
    if (ask &&
        await StorageProvider().requestPermission() &&
        await reachable(dirPath)) {
      return here;
    }
    for (final candidate in [
      ..._directAndroidDirectoryCandidates(dirPath),
      ...await _externalPathDirectoryCandidates(dirPath),
    ]) {
      if (await reachable(candidate)) return at(candidate);
    }
  }
  if (!own) {
    AppLogger.log('[local] no folder at $dirPath', logLevel: LogLevel.warning);
  }
  return (
    path: dirPath,
    exists: false,
    reach: own
        ? FolderReach.reachable
        : lost
        ? FolderReach.accessLost
        : FolderReach.cantReach,
    followed: false,
  );
}

Future<List<String>> _externalPathDirectoryCandidates(String dirPath) async {
  final roots = await _externalPathRoots();
  final normalizedOriginal = normalizePath(dirPath);
  final suffixes = storageRelativeSuffixes(dirPath);
  final candidates = <String>{};
  for (final root in roots) {
    final normalizedRoot = normalizePath(root);
    if (normalizedOriginal == normalizedRoot) {
      candidates.add(root);
    }
    for (final suffix in suffixes) {
      candidates.add(p.join(root, suffix));
    }
  }
  return candidates
      .where((candidate) => normalizePath(candidate) != normalizedOriginal)
      .toList();
}

List<String> _directAndroidDirectoryCandidates(String dirPath) {
  final normalizedOriginal = normalizePath(dirPath);
  final parts = normalizedOriginal
      .split('/')
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length < 3 || parts.first != 'storage') return [];

  final volume = parts[1];
  if (volume == 'emulated' || volume == 'self') return [];

  final suffix = p.joinAll(parts.skip(2));
  return [
        p.join('/mnt/media_rw', volume, suffix),
        p.join('/mnt/runtime/default', volume, suffix),
        p.join('/mnt/runtime/read', volume, suffix),
        p.join('/mnt/runtime/write', volume, suffix),
      ]
      .where((candidate) => normalizePath(candidate) != normalizedOriginal)
      .toList();
}

Future<Set<String>> _externalPathRoots() async {
  final roots = <String>{};
  Future<void> ask(Future<List<String>?> Function() of) async {
    try {
      for (final path in await of() ?? const <String>[]) {
        if (path.trim().isNotEmpty) roots.add(path.trim());
      }
    } catch (e) {
      AppLogger.log('[local] a storage could not be asked for: $e');
    }
  }

  await ask(ExternalPath.getExternalStorageDirectories);
  for (final type in [
    ExternalPath.DIRECTORY_DOCUMENTS,
    ExternalPath.DIRECTORY_DOWNLOAD,
  ]) {
    await ask(
      () async => [await ExternalPath.getExternalStoragePublicDirectory(type)],
    );
  }
  return roots;
}
