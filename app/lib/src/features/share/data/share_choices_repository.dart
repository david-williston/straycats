import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'share_choices_repository.g.dart';

/// What may be written on the share card, apart from the name and the
/// person's own words.
enum ShareDetail { description, knownSince, neighbourhood, health }

/// What is on the card until the person says otherwise: nothing about where
/// the cat is or how it is doing.
const defaultShareDetails = {ShareDetail.description, ShareDetail.knownSince};

/// Remembers which details were ticked on the share screen, on this phone.
/// Only that: the message typed there is never kept. Tests override
/// [shareChoicesRepository] with an in-memory one.
abstract class ShareChoicesRepository {
  Future<Set<ShareDetail>> load();

  Future<void> save(Set<ShareDetail> details);
}

class DeviceShareChoicesRepository implements ShareChoicesRepository {
  DeviceShareChoicesRepository(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const _key = 'shareCardDetails';

  @override
  Future<Set<ShareDetail>> load() async {
    final names = await _prefs.getStringList(_key);
    if (names == null) return {...defaultShareDetails};
    return {
      for (final d in ShareDetail.values)
        if (names.contains(d.name)) d,
    };
  }

  @override
  Future<void> save(Set<ShareDetail> details) =>
      _prefs.setStringList(_key, [for (final d in details) d.name]);
}

class FakeShareChoicesRepository implements ShareChoicesRepository {
  FakeShareChoicesRepository([Set<ShareDetail> ticked = defaultShareDetails])
    : ticked = {...ticked};

  Set<ShareDetail> ticked;

  @override
  Future<Set<ShareDetail>> load() async => {...ticked};

  @override
  Future<void> save(Set<ShareDetail> details) async => ticked = {...details};
}

@Riverpod(keepAlive: true)
ShareChoicesRepository shareChoicesRepository(Ref ref) =>
    DeviceShareChoicesRepository(SharedPreferencesAsync());
