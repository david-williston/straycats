// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'share_choices_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(shareChoicesRepository)
final shareChoicesRepositoryProvider = ShareChoicesRepositoryProvider._();

final class ShareChoicesRepositoryProvider
    extends
        $FunctionalProvider<
          ShareChoicesRepository,
          ShareChoicesRepository,
          ShareChoicesRepository
        >
    with $Provider<ShareChoicesRepository> {
  ShareChoicesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shareChoicesRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shareChoicesRepositoryHash();

  @$internal
  @override
  $ProviderElement<ShareChoicesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ShareChoicesRepository create(Ref ref) {
    return shareChoicesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShareChoicesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShareChoicesRepository>(value),
    );
  }
}

String _$shareChoicesRepositoryHash() =>
    r'1a425a808fb591a7ef73ed5d3d0821fb60a931ac';
