import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../pickafeature_config.dart';
import '../services/api_service.dart' show ApiException;
import 'pickafeature_support.dart';
import 'support_api.dart';
import 'support_models.dart';

const _maxText = 4000;
const _maxPhotos = 5;
const _draftKey = 'pickafeature_support_draft';

class _PickedPhoto {
  final Uint8List bytes;
  final int width;
  final int height;
  const _PickedPhoto(this.bytes, this.width, this.height);
}

/// The support conversation. Open it with `PickAFeatureSupport.openChat`.
class SupportChatScreen extends StatefulWidget {
  final PickAFeatureConfig config;
  final SupportStrings strings;

  const SupportChatScreen({super.key, required this.config, required this.strings});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> with WidgetsBindingObserver {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();

  // Stored messages by seq, plus the ones this device is still sending.
  final List<SupportMessage> _messages = [];
  final List<SupportMessage> _pending = [];
  final Map<String, List<_PickedPhoto>> _pendingPhotos = {};
  final List<_PickedPhoto> _picked = [];

  Timer? _poll;
  // An answer is being written: three dots are shown and new messages are
  // looked for more often. Given up after a while in case no answer comes.
  bool _typing = false;
  Timer? _typingPoll;
  Timer? _typingGiveUp;
  bool _loading = true;
  bool _loadFailed = false;
  bool _fetching = false;
  bool _blocked = false;
  bool _picking = false;
  int _maxSeq = 0;

  SupportApi get _api => PickAFeatureSupport.api!;
  SupportStrings get _s => widget.strings;
  PickAFeatureConfig get _c => widget.config;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _input.addListener(_saveDraft);
    SharedPreferences.getInstance().then((prefs) {
      final draft = prefs.getString(_draftKey);
      if (mounted && draft != null && _input.text.isEmpty) _input.text = draft;
    });
    _fetch(initial: true);
    _startPolling();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _typingPoll?.cancel();
    _typingGiveUp?.cancel();
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _fetch();
      _startPolling();
    } else if (state == AppLifecycleState.paused) {
      _poll?.cancel();
    }
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _fetch());
  }

  void _setTyping(bool typing) {
    if (typing == _typing) return;
    _typingPoll?.cancel();
    _typingGiveUp?.cancel();
    if (typing) {
      _typingPoll = Timer.periodic(const Duration(milliseconds: 1500), (_) => _fetch());
      _typingGiveUp = Timer(const Duration(seconds: 75), () => _setTyping(false));
    }
    if (mounted) setState(() => _typing = typing);
  }

  void _saveDraft() {
    SharedPreferences.getInstance().then((prefs) => prefs.setString(_draftKey, _input.text));
    setState(() {});
  }

  /// Loads the latest page the first time, afterwards only what is new, and
  /// tells the server the user has seen it.
  Future<void> _fetch({bool initial = false}) async {
    if (_fetching) return;
    _fetching = true;
    try {
      final page = await _api.messages(after: initial || _maxSeq == 0 ? null : _maxSeq);
      if (!mounted) return;
      final hadNew = _merge(page.messages);
      _setTyping(page.typing);
      setState(() {
        _loading = false;
        _loadFailed = false;
        _blocked = page.blocked;
      });
      if (page.hasConversation) PickAFeatureSupport.noteConversation();
      if (hadNew || page.unreadCount > 0) {
        if (_maxSeq > 0) {
          final unread = await _api.markRead(_maxSeq);
          PickAFeatureSupport.setUnread(unread);
        }
      } else {
        PickAFeatureSupport.setUnread(0);
      }
    } on ApiException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = _messages.isEmpty && _pending.isEmpty;
      });
    } finally {
      _fetching = false;
    }
  }

  /// Adds stored messages, replacing the local copy of any this device sent.
  bool _merge(List<SupportMessage> incoming) {
    var added = false;
    for (final message in incoming) {
      if (_messages.any((m) => m.id == message.id)) continue;
      if (message.clientId != null) {
        _pending.removeWhere((p) => p.id == message.clientId);
        _pendingPhotos.remove(message.clientId);
      }
      _messages.add(message);
      added = true;
    }
    if (added) {
      _messages.sort((a, b) => (a.seq ?? 0).compareTo(b.seq ?? 0));
      _maxSeq = _messages.last.seq ?? _maxSeq;
    }
    return added;
  }

  /// Photos from the library, or with [camera] one taken right now.
  Future<void> _pickPhotos({bool camera = false}) async {
    if (_picking || _picked.length >= _maxPhotos) return;
    setState(() => _picking = true);
    try {
      final List<XFile> files;
      if (camera) {
        final shot = await _picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 75,
        );
        files = [if (shot != null) shot];
      } else {
        files = await _picker.pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 75);
      }
      for (final file in files.take(_maxPhotos - _picked.length)) {
        final bytes = await file.readAsBytes();
        // Anything the picker could not shrink enough is skipped rather than failing the whole send later.
        if (bytes.length > 850 * 1024) {
          _toast(_s.photoFailed);
          continue;
        }
        try {
          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          _picked.add(_PickedPhoto(bytes, frame.image.width, frame.image.height));
          frame.image.dispose();
        } catch (_) {
          _toast(_s.photoFailed);
        }
      }
    } catch (_) {
      _toast(_s.photoFailed);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  bool get _canSend {
    final text = _input.text.trim();
    return !_blocked && !_picking && (text.isNotEmpty || _picked.isNotEmpty) && text.length <= _maxText;
  }

  void _send() {
    if (!_canSend) return;
    final id = const Uuid().v4();
    final photos = List<_PickedPhoto>.from(_picked);
    final message = SupportMessage(
      id: id,
      fromUser: true,
      text: _input.text.trim(),
      createdAt: DateTime.now(),
      status: SupportMessageStatus.sending,
      localPhotos: photos.map((p) => p.bytes).toList(),
    );
    setState(() {
      _pending.add(message);
      _pendingPhotos[id] = photos;
      _picked.clear();
      _input.clear();
    });
    _deliver(message);
  }

  /// Uploads the photos, then posts the message. The message's local ID is its
  /// clientId, so a retry after a lost answer never creates a second copy.
  Future<void> _deliver(SupportMessage message) async {
    _setStatus(message.id, SupportMessageStatus.sending);
    try {
      await PickAFeatureSupport.ensureRegistered();
      final ids = <String>[];
      for (final photo in _pendingPhotos[message.id] ?? const <_PickedPhoto>[]) {
        ids.add(await _api.upload(photo.bytes, width: photo.width, height: photo.height));
      }
      final sent = await _api.sendMessage(clientId: message.id, text: message.text, attachmentIds: ids);
      if (!mounted) return;
      PickAFeatureSupport.noteConversation();
      setState(() => _merge([sent.message]));
      _setTyping(sent.typing);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 403) setState(() => _blocked = true);
      _setStatus(message.id, SupportMessageStatus.failed);
    } catch (_) {
      _setStatus(message.id, SupportMessageStatus.failed);
    }
  }

  void _setStatus(String id, SupportMessageStatus status) {
    if (!mounted) return;
    final index = _pending.indexWhere((m) => m.id == id);
    if (index < 0) return;
    setState(() => _pending[index] = _pending[index].copyWith(status: status));
  }

  Future<void> _tapCard(SupportMessage message) async {
    unawaited(_api.reportTap(message.id).catchError((_) {}));
    switch (message.kind) {
      case 'paywall':
        final id = message.paywallId;
        if (id != null && mounted && PickAFeatureSupport.canPresent(id)) await PickAFeatureSupport.onPaywall!(context, id);
      case 'review':
        final review = PickAFeatureSupport.onReview;
        if (review != null) {
          await review();
        } else {
          await _open(message.url);
        }
      default:
        await _open(message.url);
    }
  }

  Future<void> _open(String? url) async {
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null || !const {'https', 'http', 'mailto', 'tel'}.contains(uri.scheme)) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Nothing on the device can open it.
    }
  }

  void _viewPhoto(ImageProvider image) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (context, _, __) => GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Scaffold(
            backgroundColor: Colors.black,
            body: SafeArea(
              child: Stack(
                children: [
                  Center(child: InteractiveViewer(maxScale: 5, child: Image(image: image))),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = [..._messages, ..._pending];
    final dark = ThemeData.estimateBrightnessForColor(_c.backgroundColor) == Brightness.dark;
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: _c.backgroundColor,
        colorScheme: Theme.of(context).colorScheme.copyWith(primary: _c.primaryColor),
      ),
      child: Scaffold(
        backgroundColor: _c.backgroundColor,
        appBar: AppBar(
          backgroundColor: _c.backgroundColor,
          surfaceTintColor: Colors.transparent,
          foregroundColor: _c.textColor,
          elevation: 0,
          centerTitle: true,
          automaticallyImplyLeading: false,
          title: Text(_s.title, style: TextStyle(color: _c.textColor, fontSize: 17, fontWeight: FontWeight.w600)),
          actions: [
            IconButton(
              icon: Icon(Icons.close, color: _c.textColor),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: _loading
                    ? Center(child: CircularProgressIndicator(color: _c.primaryColor, strokeWidth: 2.5))
                    : all.isEmpty
                        ? _empty()
                        : ListView.builder(
                            controller: _scroll,
                            reverse: true,
                            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                            itemCount: all.length + (_typing ? 1 : 0),
                            itemBuilder: (context, i) {
                              // The list is reversed: the dots sit below the newest message.
                              if (_typing && i == 0) return _typingBubble(dark);
                              final index = all.length - 1 - (_typing ? i - 1 : i);
                              final message = all[index];
                              final previous = index > 0 ? all[index - 1] : null;
                              final lastSent = index == _messages.length - 1 && message.fromUser && _pending.isEmpty;
                              return _bubble(message, previous, dark, showSent: lastSent);
                            },
                          ),
              ),
              _blocked ? _notice(_s.blocked) : _composer(dark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typingBubble(bool dark) {
    final radius = Radius.circular(_c.borderRadius.clamp(8, 22).toDouble() + 2);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: _c.textColor.withValues(alpha: dark ? 0.14 : 0.07),
          borderRadius: BorderRadius.only(
            topLeft: radius,
            topRight: radius,
            bottomLeft: const Radius.circular(4),
            bottomRight: radius,
          ),
        ),
        child: _TypingDots(color: _c.textColor.withValues(alpha: 0.55)),
      ),
    );
  }

  Widget _empty() {
    final title = PickAFeatureSupport.remoteWelcomeTitle ?? _s.welcomeTitle;
    final text = _loadFailed ? _s.loadFailed : (PickAFeatureSupport.remoteWelcomeText ?? _s.welcomeText);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: _c.primaryColor.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(Icons.chat_bubble_outline_rounded, color: _c.primaryColor, size: 30),
            ),
            const SizedBox(height: 16),
            if (!_loadFailed)
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(color: _c.textColor, fontSize: 20, fontWeight: FontWeight.w700),
              ),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: _c.textColor.withValues(alpha: 0.65), fontSize: 15, height: 1.4),
            ),
            if (_loadFailed) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  setState(() => _loading = true);
                  _fetch(initial: true);
                },
                child: Text(_s.retry, style: TextStyle(color: _c.primaryColor)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _notice(String text) => Padding(
    padding: const EdgeInsets.all(16),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: _c.textColor.withValues(alpha: 0.6), fontSize: 14),
    ),
  );

  Widget _bubble(SupportMessage message, SupportMessage? previous, bool dark, {required bool showSent}) {
    final mine = message.fromUser;
    final bubbleColor = mine ? _c.primaryColor : _c.textColor.withValues(alpha: dark ? 0.14 : 0.07);
    final onBubble = mine
        ? _onPrimary
        : _c.textColor;
    final radius = Radius.circular(_c.borderRadius.clamp(8, 22).toDouble() + 2);
    final grouped = previous != null &&
        previous.fromUser == mine &&
        message.createdAt.difference(previous.createdAt).inMinutes.abs() < 3;
    final failed = message.status == SupportMessageStatus.failed;

    final photos = <Widget>[
      for (final a in message.attachments)
        _photo(NetworkImage(_api.attachmentUrl(a.id), headers: _api.headers), a.width, a.height),
      for (final bytes in message.localPhotos) _photo(MemoryImage(bytes), null, null, dimmed: !failed),
    ];

    String? status;
    if (mine && message.status == SupportMessageStatus.sending) status = _s.sending;
    if (failed) status = '${_s.notDelivered} · ${_s.retry}';
    if (showSent) status = _s.sent;

    final content = Column(
      crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (photos.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: message.text.isNotEmpty || message.isCard ? 4 : 0),
            child: Wrap(spacing: 4, runSpacing: 4, alignment: mine ? WrapAlignment.end : WrapAlignment.start, children: photos),
          ),
        if (message.text.isNotEmpty || message.isCard)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.only(
                topLeft: radius,
                topRight: radius,
                bottomLeft: mine ? radius : const Radius.circular(4),
                bottomRight: mine ? const Radius.circular(4) : radius,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.text.isNotEmpty)
                  SelectableText(message.text, style: TextStyle(color: onBubble, fontSize: 16, height: 1.35)),
                if (message.isCard) ...[
                  if (message.text.isNotEmpty) const SizedBox(height: 10),
                  _cardButton(message),
                ],
              ],
            ),
          ),
        if (status != null)
          Padding(
            padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 12,
                color: failed ? Colors.red.shade400 : _c.textColor.withValues(alpha: 0.5),
                fontWeight: failed ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
      ],
    );

    return Padding(
      padding: EdgeInsets.only(top: grouped ? 3 : 12),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
          child: failed ? GestureDetector(onTap: () => _deliver(message), child: content) : content,
        ),
      ),
    );
  }

  Widget _photo(ImageProvider image, int? width, int? height, {bool dimmed = false}) {
    final ratio = (width != null && height != null && height > 0) ? (width / height).clamp(0.6, 1.8) : 1.0;
    const side = 150.0;
    return GestureDetector(
      onTap: () => _viewPhoto(image),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Opacity(
          opacity: dimmed ? 0.6 : 1,
          child: Image(
            image: image,
            width: ratio >= 1 ? side : side * ratio,
            height: ratio >= 1 ? side / ratio : side,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: side,
              height: side,
              color: _c.textColor.withValues(alpha: 0.08),
              child: Icon(Icons.broken_image_outlined, color: _c.textColor.withValues(alpha: 0.4)),
            ),
          ),
        ),
      ),
    );
  }

  /// Text and icons on the primary color: the app's choice, or white or black
  /// by contrast.
  Color get _onPrimary =>
      _c.onPrimaryColor ??
      (ThemeData.estimateBrightnessForColor(_c.primaryColor) == Brightness.dark ? Colors.white : Colors.black);

  Widget _cardButton(SupportMessage message) {
    final String fallback;
    var available = true;
    switch (message.kind) {
      case 'paywall':
        fallback = _s.viewOffer;
        available = message.paywallId != null && PickAFeatureSupport.canPresent(message.paywallId!);
      case 'review':
        fallback = _s.rateApp;
        available = PickAFeatureSupport.onReview != null || message.url != null;
      default:
        fallback = _s.openLink;
        available = message.url != null;
    }
    final label = available ? (message.buttonLabel ?? fallback) : _s.offerUnavailable;
    final onPrimary = _onPrimary;
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: available ? () => _tapCard(message) : null,
        style: FilledButton.styleFrom(
          backgroundColor: _c.primaryColor,
          foregroundColor: onPrimary,
          disabledBackgroundColor: _c.textColor.withValues(alpha: 0.12),
          disabledForegroundColor: _c.textColor.withValues(alpha: 0.45),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_c.borderRadius.clamp(8, 16).toDouble())),
        ),
        child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600).merge(_c.buttonTextStyle)),
      ),
    );
  }

  Widget _composer(bool dark) {
    final tooLong = _input.text.trim().length > _maxText;
    final fieldColor = _c.textColor.withValues(alpha: dark ? 0.12 : 0.06);
    return Container(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: _c.textColor.withValues(alpha: 0.08)))),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_picked.isNotEmpty)
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                itemCount: _picked.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(_picked[i].bytes, width: 64, height: 64, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: -6,
                      right: -6,
                      child: GestureDetector(
                        onTap: () => setState(() => _picked.removeAt(i)),
                        child: Container(
                          decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                          padding: const EdgeInsets.all(3),
                          child: const Icon(Icons.close, size: 13, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (tooLong)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${_input.text.trim().length} / $_maxText',
                style: TextStyle(color: Colors.red.shade400, fontSize: 12),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (PickAFeatureSupport.cameraEnabled)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: _picking || _picked.length >= _maxPhotos ? null : () => _pickPhotos(camera: true),
                  icon: Icon(Icons.photo_camera_outlined, color: _c.textColor.withValues(alpha: 0.6)),
                ),
              IconButton(
                visualDensity: PickAFeatureSupport.cameraEnabled ? VisualDensity.compact : null,
                onPressed: _picked.length >= _maxPhotos ? null : _pickPhotos,
                icon: _picking
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: _c.primaryColor),
                      )
                    : Icon(Icons.image_outlined, color: _c.textColor.withValues(alpha: 0.6)),
              ),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(color: fieldColor, borderRadius: BorderRadius.circular(22)),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(color: _c.textColor, fontSize: 16),
                    cursorColor: _c.primaryColor,
                    decoration: InputDecoration(
                      hintText: _s.messageHint,
                      hintStyle: TextStyle(color: _c.textColor.withValues(alpha: 0.4)),
                      // The pill around the field is the background. Without
                      // this, an app theme with `filled: true` paints its own
                      // box inside it (Psalmo dark mode: dark text on a dark
                      // box, unreadable).
                      filled: false,
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: _canSend ? _send : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.only(bottom: 2),
                  decoration: BoxDecoration(
                    color: _canSend ? _c.primaryColor : _c.textColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_upward_rounded,
                    size: 22,
                    color: _canSend
                        ? _onPrimary
                        : _c.textColor.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Three dots that rise and fall one after another.
class _TypingDots extends StatefulWidget {
  final Color color;
  const _TypingDots({required this.color});

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          // Each dot runs the same short rise, a fifth of the cycle after the one before.
          final t = (_controller.value - i * 0.2) % 1.0;
          final lift = t < 0.4 ? Curves.easeInOut.transform(t < 0.2 ? t / 0.2 : (0.4 - t) / 0.2) : 0.0;
          return Padding(
            padding: EdgeInsets.only(right: i == 2 ? 0 : 5),
            child: Transform.translate(
              offset: Offset(0, -4 * lift),
              child: Opacity(
                opacity: 0.45 + 0.55 * lift,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
