import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/source.dart';

class ExtensionStoreFetchResult {
  final String name;
  final String? website;
  final String indexUrl;
  final List<Source> sources;

  ExtensionStoreFetchResult({
    required this.name,
    this.website,
    required this.indexUrl,
    required this.sources,
  });
}

List<String>? githubRepository(Uri? address) =>
    address?.host == 'raw.githubusercontent.com' &&
        address!.pathSegments.length >= 2
    ? address.pathSegments.sublist(0, 2)
    : null;

String repositoryName(String? given, String address) {
  const folders = {'.dist', 'dist', '.build', 'build'};
  if (given != null &&
      given.isNotEmpty &&
      !given.endsWith('.json') &&
      given != '.dist' &&
      given != 'dist') {
    return given;
  }
  final uri = Uri.tryParse(address);
  if (uri == null) return 'Extension Repo';
  return githubRepository(uri)?.last ??
      uri.pathSegments
          .where(
            (s) => s.isNotEmpty && !s.endsWith('.json') && !folders.contains(s),
          )
          .lastOrNull ??
      uri.host;
}

Source extensionListing(
  SourceCodeLanguage language,
  ItemType itemType, {
  required String? name,
  required String? lang,
  required String version,
  required String sourceCodeUrl,
  String? baseUrl = '',
  String iconUrl = '',
  bool isNsfw = false,
  String appMinVerReq = '',
  String? notes,
}) => Source(
  itemType: itemType,
  name: name,
  lang: lang,
  version: version,
  versionLast: version,
  baseUrl: baseUrl,
  sourceCodeUrl: sourceCodeUrl,
  iconUrl: iconUrl,
  isNsfw: isNsfw,
  appMinVerReq: appMinVerReq,
  notes: notes,
)..sourceCodeLanguage = language;

String mihonSourceName(String name) {
  if (name.startsWith('Aniyomi: ')) {
    return name.substring(9);
  }
  if (name.startsWith('Tachiyomi: ')) {
    return name.substring(11);
  }
  return name;
}

String mihonPackageLang(String pkgName) {
  final parts = pkgName.split('.');
  final extIndex = parts.indexWhere(
    (p) => p == 'animeextension' || p == 'extension',
  );
  if (extIndex != -1 && extIndex + 1 < parts.length) {
    return parts[extIndex + 1];
  }
  if (parts.length >= 5 && parts[0] == 'eu' && parts[1] == 'kanade') {
    return parts[4];
  }
  return 'all';
}
