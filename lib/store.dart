import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'services/cloud.dart';
import 'services/reminders.dart';
import 'wallet.dart';

class WalletStore extends ChangeNotifier {
  WalletStore({
    CertyCloud? account,
    FlutterSecureStorage? storage,
    ReminderService? service,
  }) : cloud = account ?? CertyCloud(),
       _storage = storage ?? const FlutterSecureStorage(),
       reminders = service ?? ReminderService();
  static const _guestKey = 'certy.wallet.v1';
  final CertyCloud cloud;
  final ReminderService reminders;
  final FlutterSecureStorage _storage;
  StreamSubscription<void>? _subscription;
  String? _identity;
  int _generation = 0;
  bool loading = true,
      saving = false,
      unavailable = false,
      alerts = false,
      alertError = false;
  Wallet _wallet = const Wallet();
  Wallet? _preview;
  Wallet get wallet => _preview ?? _wallet;
  bool get demo => _preview != null;
  String get _alertsKey => 'certy.alerts.${_identity ?? "local"}';
  int get generation => _generation;

  Future<void> start({bool sample = false}) async {
    try {
      await cloud.initialize();
      _subscription ??= cloud.changes.listen((_) {
        if (cloud.userId != _identity) unawaited(reload());
      });
      await reload();
      if (sample && !unavailable) preview(true);
    } catch (_) {
      loading = false;
      unavailable = true;
      notifyListeners();
    }
  }

  Future<void> reload() async {
    final gen = ++_generation;
    final user = cloud.userId;
    final switching = _identity != user;
    _identity = user;
    loading = true;
    unavailable = false;
    saving = false;
    alerts = false;
    _preview = null;
    _wallet = const Wallet();
    notifyListeners();
    try {
      if (switching && reminders.supported) {
        try {
          await reminders.replace([]);
        } catch (_) {
          alertError = true;
        }
      }
      final data = user != null ? await cloud.read() : await readLocal();
      final enabled =
          reminders.supported && await _storage.read(key: _alertsKey) == '1';
      if (gen != _generation || user != cloud.userId) return;
      _wallet = data == null ? const Wallet() : Wallet.fromJson(data);
      alerts = enabled;
      if (enabled) await _schedule();
    } catch (_) {
      if (gen == _generation) unavailable = true;
    } finally {
      if (gen == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<Json?> readLocal() async {
    final str = await _storage.read(key: _guestKey);
    return str == null ? null : jsonDecode(str) as Json;
  }

  void preview(bool active) {
    _generation++;
    _preview = active ? Wallet.sample(today()) : null;
    notifyListeners();
  }

  Future<void> save(Wallet next, int gen) async {
    if (gen != _generation ||
        cloud.userId != _identity ||
        loading ||
        saving ||
        unavailable) {
      throw StateError('지갑 변경');
    }
    if (demo) {
      _preview = next;
      notifyListeners();
      return;
    }
    saving = true;
    notifyListeners();
    try {
      final json = next.toJson();
      if (cloud.signedIn) {
        await cloud.write(json);
      } else {
        await _storage.write(key: _guestKey, value: jsonEncode(json));
      }
      if (gen != _generation || _identity != cloud.userId) {
        throw StateError('다른 계정');
      }
      _wallet = next;
      if (alerts) await _schedule();
    } finally {
      if (gen == _generation) {
        saving = false;
        notifyListeners();
      }
    }
  }

  Future<void> _schedule() async {
    try {
      await reminders.replace(alerts ? _wallet.events : []);
      alertError = false;
    } catch (_) {
      alertError = true;
    }
  }

  Future<bool> setAlerts(bool enabled) async {
    final gen = _generation;
    if (demo || !reminders.supported) return false;
    if (enabled && !await reminders.enable()) return false;
    if (gen != _generation) return false;
    await _storage.write(key: _alertsKey, value: enabled ? '1' : '0');
    if (gen != _generation) return false;
    alerts = enabled;
    await _schedule();
    notifyListeners();
    return !alertError;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
