import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keep local edits until the user decides whether to reload the other version.
class CertyCloudConflict implements Exception {
  const CertyCloudConflict();

  @override
  String toString() => '다른 기기에서 지갑이 변경되어 저장하지 못했어요.';
}

/// One instance per app. The account and the revision travel together so a
/// queued save cannot migrate data to another account after sign-out.
class CertyCloud {
  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _key = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const _table = 'certy_wallets';
  static const _timeout = Duration(seconds: 15);
  static const _methods = {
    'google': OAuthProvider.google,
    'kakao': OAuthProvider.kakao,
    'apple': OAuthProvider.apple,
  };
  static final List<String> providers = List.unmodifiable(
    const String.fromEnvironment(
          'CERTY_OAUTH_PROVIDERS',
          defaultValue: 'google,kakao',
        )
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .where(_methods.containsKey)
        .toSet(),
  );
  static bool get configured =>
      _url.isNotEmpty && _key.isNotEmpty && providers.isNotEmpty;

  SupabaseClient? _client;
  ({String owner, String? revision})? _loaded;

  String? get userId => _client?.auth.currentUser?.id;
  String? get email => _client?.auth.currentUser?.email;
  bool get signedIn => userId != null;

  static Uri get _redirect => kIsWeb
      ? Uri(
          scheme: Uri.base.scheme,
          host: Uri.base.host,
          port: Uri.base.hasPort ? Uri.base.port : null,
          path: Uri.base.path,
        )
      : Uri.parse('app.certy.wallet://login-callback/');

  Future<void> initialize() async {
    if (!configured || _client != null) return;
    final endpoint = Uri.parse(_url);
    if (endpoint.scheme != 'https' &&
        !(endpoint.scheme == 'http' &&
            const {'127.0.0.1', 'localhost', '::1'}.contains(endpoint.host))) {
      throw StateError('Supabase HTTPS 주소를 확인해 주세요.');
    }
    final callback = _redirect;
    final supabase = await Supabase.initialize(
      url: _url,
      publishableKey: _key,
      debug: false,
      authOptions: FlutterAuthClientOptions(
        // Shared PCs should not retain the session after a reload.
        localStorage: kIsWeb
            ? const EmptyLocalStorage()
            : _MobileSession('certy.session.${endpoint.host}'),
        detectSessionInUriPredicate: (uri) =>
            uri.scheme == callback.scheme &&
            uri.authority == callback.authority &&
            uri.path == callback.path &&
            (uri.queryParameters.containsKey('code') ||
                uri.queryParameters.containsKey('error')),
      ),
    );
    _client = supabase.client;
  }

  /// Token refreshes do not require reloading a wallet in the middle of an edit.
  Stream<void> get changes {
    final client = _client;
    if (client == null) return const Stream<void>.empty();
    return client.auth.onAuthStateChange
        .where(
          (state) =>
              state.event == AuthChangeEvent.signedIn ||
              state.event == AuthChangeEvent.signedOut,
        )
        .map((state) => state.session?.user.id)
        .distinct()
        .map<void>((id) {
          if (_loaded?.owner != id) _loaded = null;
        })
        .handleError((Object error) {
          // Offline session refreshes can fail while the wallet remains open.
          // Never log callback URLs, tokens or account details.
          if (kDebugMode) debugPrint('Certy auth: ${error.runtimeType}');
        });
  }

  /// This opens the browser. Only [changes] confirms a completed sign-in.
  Future<void> signIn(String provider) async {
    final client = _client;
    if (client == null) throw StateError('클라우드 연결 설정이 필요해요.');
    final name = provider.toLowerCase();
    if (!providers.contains(name)) {
      throw ArgumentError.value(provider, 'provider');
    }
    final opened = await client.auth.signInWithOAuth(
      _methods[name]!,
      redirectTo: _redirect.toString(),
      authScreenLaunchMode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
    );
    if (!opened) throw StateError('로그인 페이지를 열 수 없어요.');
  }

  Future<void> signOut() async {
    _loaded = null;
    await _client?.auth.signOut(scope: SignOutScope.local);
  }

  /// A null result means there is no saved wallet. Network failures throw.
  Future<Map<String, dynamic>?> read() async {
    final owner = userId;
    if (owner == null) throw StateError('로그인이 필요해요.');
    final row = await _client!
        .from(_table)
        .select('data, revision')
        .eq('user_id', owner)
        .maybeSingle()
        .timeout(_timeout);
    if (owner != userId) throw StateError('로그인 계정이 바뀌었어요.');
    _loaded = (owner: owner, revision: row?['revision'] as String?);
    return row?['data'] as Map<String, dynamic>?;
  }

  /// Call [read] first for every new account. Never perform a blind upsert.
  Future<void> write(Map<String, dynamic> data) async {
    final loaded = _loaded;
    if (loaded == null || loaded.owner != userId) {
      throw StateError('현재 계정의 지갑을 먼저 불러와 주세요.');
    }
    final table = _client!.from(_table);
    final expected = loaded.revision;
    try {
      final query = expected == null
          ? table.insert({'user_id': loaded.owner, 'data': data})
          : table
                .update({'data': data})
                .eq('user_id', loaded.owner)
                .eq('revision', expected);
      final saved = await query
          .select('revision')
          .maybeSingle()
          .timeout(_timeout);
      if (saved == null || loaded != _loaded || loaded.owner != userId) {
        throw const CertyCloudConflict();
      }
      _loaded = (owner: loaded.owner, revision: saved['revision'] as String);
    } on PostgrestException catch (e) {
      // Both devices may be creating the very first row for this account.
      if (e.code == '23505') throw const CertyCloudConflict();
      rethrow;
    }
  }

  /// Call only after explicit confirmation. The RPC also checks auth.uid().
  Future<void> deleteAccount() async {
    final owner = userId;
    if (owner == null) throw StateError('로그인이 필요해요.');
    await _client!
        .rpc('certy_delete_account', params: {'expected_user': owner})
        .timeout(_timeout);
    if (owner == userId) await signOut();
  }
}

class _MobileSession extends LocalStorage {
  const _MobileSession(this.key);

  final String key;
  static const _store = FlutterSecureStorage();

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> accessToken() => _store.read(key: key);

  @override
  Future<bool> hasAccessToken() => _store.containsKey(key: key);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _store.write(key: key, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => _store.delete(key: key);
}
