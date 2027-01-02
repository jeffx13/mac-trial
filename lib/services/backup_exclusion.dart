import 'dart:io';

import 'package:flutter/services.dart';
import 'package:mangayomi/providers/storage_provider.dart';
import 'package:mangayomi/utils/error_toast.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:path/path.dart' as p;

const _channel = MethodChannel('com.kodjodevf.mangayomi.lookup');

Future<void> excludeFromBackup(String path) async {
  if (!isIOS) return;
  try {
    await _channel.invokeMethod<bool>('excludeFromBackup', path);
  } catch (e, stack) {
    recordError(e, stack: stack, source: 'backup exclusion');
  }
}

Future<void> excludeDownloadsFromBackup() async {
  if (!isIOS) return;
  final documents = await StorageProvider().getDefaultDirectory();
  if (documents == null) return;
  final downloads = Directory(p.join(documents.path, 'downloads'));
  try {
    await downloads.create(recursive: true);
  } on FileSystemException {
    return;
  }
  await excludeFromBackup(downloads.path);
}
