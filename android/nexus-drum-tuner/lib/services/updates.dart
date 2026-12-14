import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'store.dart';

/// Endereço do feed (site da Nexus Works Digital): novidades do sino e
/// notas da versão mais recente.
const feedUrl = 'https://nexusworksdigital.github.io/nexus-drum-tuner/feed.json';

/// Item do sino de notificações.
class NxNotification {
  final String id;
  final String type; // update · news · notice
  final String title;
  final String body;
  final DateTime date;
  final String? link;
  const NxNotification(this.id, this.type, this.title, this.body, this.date, this.link);

  factory NxNotification.fromJson(Map<String, dynamic> j) => NxNotification(
        j['id'] as String,
        j['type'] as String? ?? 'news',
        j['title'] as String? ?? '',
        j['body'] as String? ?? '',
        DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
        j['link'] as String?,
      );
}

/// Versão mais recente e suas novidades.
class Release {
  final String versionName;
  final DateTime date;
  final List<String> notes;
  const Release({required this.versionName, required this.date, required this.notes});

  factory Release.fromJson(Map<String, dynamic> j) => Release(
        versionName: j['versionName'] as String,
        date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
        notes: ((j['notes'] as List?) ?? const []).map((e) => '$e').toList(),
      );
}

/// Compara versões "1.4.0" > "1.3.2" (número a número).
int compareVersions(String a, String b) {
  List<int> parse(String v) =>
      v.split('+').first.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
  final x = parse(a), y = parse(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d.sign;
  }
  return 0;
}

enum UpdatePhase { idle, checking }

/// Central de notificações + aviso de versão nova. A atualização em si é
/// sempre feita pela loja (Google Play ou App Store).
class UpdateService extends ChangeNotifier {
  String currentName = '';
  Release? latest;
  List<NxNotification> news = [];
  Set<String> _read = {};
  DateTime? lastCheck;
  bool offline = false;
  UpdatePhase phase = UpdatePhase.idle;
  SharedPreferences? _prefs;

  /// Versão publicada na App Store (consultada na própria Apple, então só
  /// aparece depois que a revisão aprovou) e o endereço da página do app.
  String? _appStoreVersion;
  String? _appStoreUrl;

  /// Versão disponível na loja deste aparelho.
  /// - iPhone: a que a App Store informa (já aprovada e publicada).
  /// - Android: a do feed, que o workflow atualiza quando envia a versão
  ///   para a Google Play (a Play costuma liberar em algumas horas).
  String? get storeVersion => kIsWeb ? null : (isIOS ? _appStoreVersion : latest?.versionName);

  bool get hasUpdate {
    final v = storeVersion;
    return v != null && currentName.isNotEmpty && compareVersions(v, currentName) > 0;
  }

  /// Notificações (a atualização disponível vem primeiro).
  List<NxNotification> get notifications {
    final l = <NxNotification>[];
    final v = storeVersion;
    if (hasUpdate && v != null) {
      final r = latest;
      final notes = r != null && r.versionName == v ? r.notes : const <String>[];
      l.add(NxNotification(
        'update-$v',
        'update',
        'Nova versão $v disponível',
        notes.isEmpty ? 'Toque para atualizar pela $storeName.' : notes.first,
        r?.date ?? DateTime.now(),
        null,
      ));
    }
    l.addAll(news);
    return l;
  }

  int get unread => notifications.where((n) => !_read.contains(n.id)).length;

  bool isRead(NxNotification n) => _read.contains(n.id);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _read = (_prefs!.getStringList('readNotifs') ?? const []).toSet();
    try {
      final info = await PackageInfo.fromPlatform();
      currentName = info.version;
    } catch (_) {}
    // mostra o último feed salvo enquanto busca o novo
    final cached = _prefs!.getString('feedCache');
    if (cached != null) _parse(cached);
    notifyListeners();
    await check();
  }

  Future<void> check() async {
    if (phase == UpdatePhase.checking) return;
    phase = UpdatePhase.checking;
    notifyListeners();
    try {
      final res = await http
          .get(Uri.parse('$feedUrl?t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final body = utf8.decode(res.bodyBytes);
        _parse(body);
        await _prefs?.setString('feedCache', body);
        offline = false;
      }
    } catch (_) {
      offline = true;
    }
    if (isIOS) await _checkAppStore();
    lastCheck = DateTime.now();
    phase = UpdatePhase.idle;
    notifyListeners();
  }

  /// Pergunta à Apple qual versão está publicada na App Store.
  Future<void> _checkAppStore() async {
    try {
      final res = await http
          .get(Uri.parse('https://itunes.apple.com/lookup?bundleId=$iosBundleId&country=br'
              '&t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return;
      final results = (jsonDecode(utf8.decode(res.bodyBytes))['results'] as List?) ?? const [];
      if (results.isEmpty) return; // ainda não publicado
      final app = results.first as Map<String, dynamic>;
      _appStoreVersion = app['version'] as String?;
      _appStoreUrl = app['trackViewUrl'] as String?;
    } catch (_) {}
  }

  void _parse(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      final l = j['latest'];
      latest = l is Map<String, dynamic> ? Release.fromJson(l) : null;
      news = ((j['news'] as List?) ?? const [])
          .map((e) => NxNotification.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
    } catch (_) {}
  }

  void markRead(NxNotification n) {
    _read.add(n.id);
    _prefs?.setStringList('readNotifs', _read.toList());
    notifyListeners();
  }

  void markAllRead() {
    _read.addAll(notifications.map((n) => n.id));
    _prefs?.setStringList('readNotifs', _read.toList());
    notifyListeners();
  }

  /// Abre a página do app na loja (Google Play ou App Store).
  Future<void> openStore() => openLink(storeUrl(appStoreLookupUrl: _appStoreUrl));

  Future<void> openLink(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }
}
