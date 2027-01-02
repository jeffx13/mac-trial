import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:mangayomi/utils/platform_utils.dart';
import 'package:package_info_plus/package_info_plus.dart';

Future<String> deviceDescription() async {
  try {
    final info = DeviceInfoPlugin();
    if (isAndroid) {
      final android = await info.androidInfo;
      return '${android.manufacturer} ${android.model}, '
          'Android ${android.version.release} (SDK ${android.version.sdkInt})';
    }
    if (isIOS) {
      final ios = await info.iosInfo;
      return '${ios.model}, iOS ${ios.systemVersion}';
    }
    if (isMacOS) {
      final mac = await info.macOsInfo;
      return 'Mac ${mac.model}, macOS ${mac.osRelease}';
    }
    if (isWindows) {
      final windows = await info.windowsInfo;
      return 'Windows ${windows.displayVersion} '
          '(build ${windows.buildNumber})';
    }
    if (isLinux) {
      final linux = await info.linuxInfo;
      return linux.prettyName;
    }
  } catch (_) {}
  return Platform.operatingSystem;
}

const _releaseTag = String.fromEnvironment('RELEASE_TAG');

String appVersion(PackageInfo info) => _releaseTag.startsWith(RegExp(r'v\d'))
    ? _releaseTag.substring(1)
    : info.version;

Future<String>? _version;

Future<String> appVersionNumber() => _version ??= PackageInfo.fromPlatform()
    .then(appVersion, onError: (Object _) => '0');

Future<String> appVersionDescription() async {
  try {
    final info = await PackageInfo.fromPlatform();
    return '${appVersion(info)} (${info.buildNumber})';
  } catch (_) {
    return 'unknown';
  }
}
