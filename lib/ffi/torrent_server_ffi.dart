import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:mangayomi/utils/platform_utils.dart';

final class _Started extends Struct {
  @Int64()
  external int port;

  external Pointer<Utf8> error;
}

final _start = _library
    .lookupFunction<
      _Started Function(Pointer<Utf8>),
      _Started Function(Pointer<Utf8>)
    >('Start');

final DynamicLibrary _library = DynamicLibrary.open(
  isMacOS
      ? 'libmtorrentserver.dylib'
      : isWindows
      ? 'libmtorrentserver.dll'
      : 'libmtorrentserver.so',
);

Future<int> start(String config) async {
  final started = using(
    (arena) => _start(config.toNativeUtf8(allocator: arena)),
  );
  if (started.error != nullptr) throw Exception(started.error.toDartString());
  return started.port;
}
