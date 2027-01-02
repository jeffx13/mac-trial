// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_folder_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(LocalFoldersState)
final localFoldersStateProvider = LocalFoldersStateProvider._();

final class LocalFoldersStateProvider
    extends $NotifierProvider<LocalFoldersState, List<LocalFolder>> {
  LocalFoldersStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localFoldersStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localFoldersStateHash();

  @$internal
  @override
  LocalFoldersState create() => LocalFoldersState();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<LocalFolder> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<LocalFolder>>(value),
    );
  }
}

String _$localFoldersStateHash() => r'72585209f9d1dee4fb1eeaa83b207e5039e51a3e';

abstract class _$LocalFoldersState extends $Notifier<List<LocalFolder>> {
  List<LocalFolder> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<LocalFolder>, List<LocalFolder>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<LocalFolder>, List<LocalFolder>>,
              List<LocalFolder>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(BooksFolderNameState)
final booksFolderNameStateProvider = BooksFolderNameStateProvider._();

final class BooksFolderNameStateProvider
    extends $NotifierProvider<BooksFolderNameState, String> {
  BooksFolderNameStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'booksFolderNameStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$booksFolderNameStateHash();

  @$internal
  @override
  BooksFolderNameState create() => BooksFolderNameState();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$booksFolderNameStateHash() =>
    r'59730e4eeb8e278d3cd224117d3b064d3a1baf2b';

abstract class _$BooksFolderNameState extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
