import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../pickafeature_config.dart';
import 'support_api.dart';
import 'support_chat_screen.dart';
import 'support_models.dart';

/// In-app support chat.
///
/// Call [configure] once at startup. Open the chat from your own button with
/// [openChat] and show [unreadCount] as a badge on it. Everything else is
/// optional: [identify] and [setMetadata] tell your team who is writing,
/// [setPushToken] and [handlePush] deliver replies while the app is closed,
/// and [paywalls] with [onPaywall] let your team send offer cards that open
/// your own paywall.
class PickAFeatureSupport {
  PickAFeatureSupport._();

  static const _deviceIdKey = 'pickafeature_support_device_id';
  static const _secretKey = 'pickafeature_support_secret';
  static const _identityKey = 'pickafeature_support_identity';
  static const _stateKey = 'pickafeature_support_state';

  /// The key the SDK's push notifications carry in their data.
  static const pushDataKey = 'pickafeature_conversation';

  static SupportApi? _api;
  static String? _appVersion;
  static SharedPreferences? _prefs;
  static _Lifecycle? _lifecycle;
  static Timer? _unreadTimer;
  static bool _registered = false;
  static bool _chatOpen = false;
  static bool _hasConversation = false;
  static bool _conversationOpen = false;
  static DateTime? _lastMessageAt;
  static List<SupportPaywall> _paywalls = const [];

  // What the app has told us about the user; resent in full with every sync so
  // a device that registers late still carries it.
  static Map<String, dynamic> _identity = {};

  static final ValueNotifier<int> _unread = ValueNotifier<int>(0);

  /// Welcome texts set in the dashboard; they win over [SupportStrings].
  static String? remoteWelcomeTitle;
  static String? remoteWelcomeText;

  /// Called when the user taps an offer card. Present the paywall with this
  /// ID on top of the chat, using the chat's [BuildContext]; the chat is
  /// there again when the paywall closes.
  static Future<void> Function(BuildContext context, String paywallId)? onPaywall;

  /// Shows a camera button next to the photo button in the chat, so a photo
  /// can be taken without leaving it. Off by default because the app must
  /// declare camera use first: on iOS, `NSCameraUsageDescription` in
  /// Info.plist (without it iOS closes the app when the camera opens).
  static bool cameraEnabled = false;

  /// Called when the user taps a review card. Show your rating prompt here
  /// (for example with the in_app_review package). When null, the card opens
  /// the app's store page instead.
  static Future<void> Function()? onReview;

  /// Number of team messages the user has not seen. Use it for a badge on
  /// your Support button.
  static ValueListenable<int> get unreadCount => _unread;

  static bool get isConfigured => _api != null;

  /// The connection the chat screen uses. Null before [configure].
  static SupportApi? get api => _api;

  /// Sets the SDK up and registers this install in the background, so your
  /// team can also write first. [appVersion] is shown to your team next to
  /// each conversation.
  static Future<void> configure({
    required String apiKey,
    String apiBaseUrl = 'https://pickafeature.com/api/v1/sdk',
    String? appVersion,
  }) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    var deviceId = prefs.getString(_deviceIdKey);
    var secret = prefs.getString(_secretKey);
    if (deviceId == null || secret == null) {
      deviceId = const Uuid().v4();
      secret = '${const Uuid().v4()}${const Uuid().v4()}';
      await prefs.setString(_deviceIdKey, deviceId);
      await prefs.setString(_secretKey, secret);
    }
    _appVersion = appVersion;
    _identity = _decode(prefs.getString(_identityKey));
    final state = _decode(prefs.getString(_stateKey));
    _hasConversation = state['hasConversation'] == true;
    _unread.value = (state['unread'] as num?)?.toInt() ?? 0;
    _api = SupportApi(baseUrl: apiBaseUrl, apiKey: apiKey, deviceId: deviceId, deviceSecret: secret);
    _registered = false;

    if (_lifecycle == null) {
      _lifecycle = _Lifecycle();
      WidgetsBinding.instance.addObserver(_lifecycle!);
    }
    unawaited(_sync());
  }

  /// Tells your team who this is. Call after sign-in. The values are labels
  /// for the dashboard; passing null for one leaves it as it was.
  static Future<void> identify({String? userId, String? name, String? email}) async {
    if (userId != null) _identity['userId'] = userId;
    if (name != null) _identity['name'] = name;
    if (email != null) _identity['email'] = email;
    await _saveIdentity();
    await _sync();
  }

  /// Extra details shown next to each conversation, such as the plan. Up to
  /// 20 entries. Each call replaces the previous map.
  static Future<void> setMetadata(Map<String, String> metadata) async {
    _identity['metadata'] = Map<String, String>.from(metadata);
    await _saveIdentity();
    await _sync();
  }

  /// The device's Firebase Cloud Messaging token, so replies can arrive as a
  /// notification. Pass it again whenever Firebase refreshes it.
  static Future<void> setPushToken(String? token) async {
    _identity['pushToken'] = token;
    await _saveIdentity();
    await _sync();
  }

  /// The paywalls this user can open right now. Your team can only send
  /// offers from this list, so leave out anything the user already owns.
  static set paywalls(List<SupportPaywall> value) {
    _paywalls = List.unmodifiable(value);
    if (isConfigured) unawaited(_sync());
  }

  static List<SupportPaywall> get paywalls => _paywalls;

  /// Whether [paywallId] can still be opened; offer cards for anything else
  /// are shown greyed out.
  static bool canPresent(String paywallId) => onPaywall != null && _paywalls.any((p) => p.id == paywallId);

  /// Pass the data of a received or tapped notification. Returns true when it
  /// belongs to the support chat, in which case the unread count is refreshed.
  /// With [context], the chat is also opened (use it for a tapped notification).
  static bool handlePush(Map<String, dynamic> data, {BuildContext? context, PickAFeatureConfig? config, SupportStrings? strings}) {
    final conversation = data[pushDataKey];
    if (conversation is! String || conversation.isEmpty) return false;
    if (!isConfigured) return true;
    _hasConversation = true;
    if (context != null && !_chatOpen) {
      unawaited(openChat(context, config: config, strings: strings));
    } else {
      unawaited(refreshUnread());
    }
    return true;
  }

  /// Opens the chat as a full-screen page. Colors and corner radius come from
  /// [config]; texts from [strings], or the built-in ones in the app's
  /// language when [strings] is null.
  static Future<void> openChat(
    BuildContext context, {
    PickAFeatureConfig? config,
    SupportStrings? strings,
  }) async {
    if (!isConfigured) {
      throw StateError('PickAFeatureSupport is not configured. Call PickAFeatureSupport.configure() first.');
    }
    if (_chatOpen) return;
    _chatOpen = true;
    _unreadTimer?.cancel();
    try {
      await Navigator.of(context, rootNavigator: true).push(
        PageRouteBuilder<void>(
          fullscreenDialog: true,
          pageBuilder: (_, __, ___) => SupportChatScreen(
            config: config ?? const PickAFeatureConfig(),
            strings: strings ?? SupportStrings.forLocale(Localizations.localeOf(context)),
          ),
          transitionsBuilder: (_, animation, __, child) => SlideTransition(
            position: Tween(begin: const Offset(0, 1), end: Offset.zero)
                .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      );
    } finally {
      _chatOpen = false;
      unawaited(refreshUnread());
    }
  }

  /// Asks the server how many replies are unread. The SDK already does this
  /// when the app comes to the foreground and while a conversation is open.
  static Future<void> refreshUnread() async {
    final api = _api;
    if (api == null) return;
    if (!_registered) await _sync();
    if (!_registered || !identical(api, _api)) return;
    try {
      final json = await api.unread();
      _hasConversation = json['hasConversation'] == true;
      _conversationOpen = json['status'] == 'open';
      _lastMessageAt = DateTime.tryParse((json['lastMessageAt'] as String?) ?? '');
      setUnread((json['unreadCount'] as num?)?.toInt() ?? 0);
    } catch (_) {
      // A failed check keeps the last known count; the next one corrects it.
    }
    _scheduleUnreadCheck();
  }

  /// Ends this install's conversation locally and starts a new empty one.
  /// Call on sign-out, so the next person on this device does not see the
  /// previous chat. The old conversation stays in your dashboard.
  static Future<void> logout() async {
    final api = _api;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.remove(_deviceIdKey);
    await prefs.remove(_secretKey);
    await prefs.remove(_identityKey);
    await prefs.remove(_stateKey);
    _identity = {};
    _hasConversation = false;
    _unreadTimer?.cancel();
    _unread.value = 0;
    if (api != null) {
      await configure(apiKey: api.apiKey, apiBaseUrl: api.baseUrl, appVersion: _appVersion);
    }
  }

  // ── Used by the chat screen ──

  /// Registers the device if that has not happened yet. Throws when it fails,
  /// so a send can show "Not delivered".
  static Future<void> ensureRegistered() async {
    if (_registered) return;
    await _sync(rethrowErrors: true);
  }

  static void noteConversation() {
    _hasConversation = true;
    _conversationOpen = true;
    _lastMessageAt = DateTime.now();
    _saveState();
  }

  static void setUnread(int count) {
    if (_unread.value != count) _unread.value = count;
    _saveState();
  }

  // ── Internals ──

  static Future<void> _sync({bool rethrowErrors = false}) async {
    final api = _api;
    if (api == null) return;
    try {
      final json = await api.syncDevice({
        ..._identity,
        'paywalls': _paywalls.map((p) => p.toJson()).toList(),
      }, appVersion: _appVersion);
      // A newer configure() (or logout) replaced the connection meanwhile.
      if (!identical(api, _api)) return;
      _registered = true;
      _hasConversation = json['hasConversation'] == true;
      remoteWelcomeTitle = json['welcomeTitle'] as String?;
      remoteWelcomeText = json['welcomeText'] as String?;
      if (!_chatOpen) setUnread((json['unreadCount'] as num?)?.toInt() ?? 0);
      if (_hasConversation && !_chatOpen) unawaited(refreshUnread());
    } catch (e) {
      if (rethrowErrors) rethrow;
      // Registration is retried on the next foreground or send.
    }
  }

  // Without push, an open conversation is checked more often right after its
  // last message and less often as it goes quiet: every 15 s for a minute,
  // every minute for ten, every ten minutes for a day, then not at all.
  static void _scheduleUnreadCheck() {
    _unreadTimer?.cancel();
    final last = _lastMessageAt;
    if (_chatOpen || !_hasConversation || !_conversationOpen || last == null) return;
    if (_identity['pushToken'] != null) return;
    if (WidgetsBinding.instance.lifecycleState != null &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final age = DateTime.now().toUtc().difference(last.toUtc());
    final Duration every;
    if (age < const Duration(minutes: 1)) {
      every = const Duration(seconds: 15);
    } else if (age < const Duration(minutes: 10)) {
      every = const Duration(minutes: 1);
    } else if (age < const Duration(hours: 24)) {
      every = const Duration(minutes: 10);
    } else {
      return;
    }
    _unreadTimer = Timer(every, refreshUnread);
  }

  static void _onResumed() {
    if (!isConfigured) return;
    if (!_registered) {
      unawaited(_sync());
    } else if (!_chatOpen) {
      unawaited(refreshUnread());
    }
  }

  static void _onPaused() => _unreadTimer?.cancel();

  static Future<void> _saveIdentity() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(_identityKey, jsonEncode(_identity));
  }

  static void _saveState() {
    _prefs?.setString(_stateKey, jsonEncode({'hasConversation': _hasConversation, 'unread': _unread.value}));
  }

  static Map<String, dynamic> _decode(String? raw) {
    if (raw == null) return {};
    try {
      final value = jsonDecode(raw);
      return value is Map<String, dynamic> ? value : {};
    } catch (_) {
      return {};
    }
  }
}

class _Lifecycle with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      PickAFeatureSupport._onResumed();
    } else if (state == AppLifecycleState.paused) {
      PickAFeatureSupport._onPaused();
    }
  }
}
