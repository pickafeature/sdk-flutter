import 'dart:typed_data';
import 'dart:ui' show Locale;

import 'support_translations.dart';

/// A paywall the app can present, reported to the dashboard so the team can
/// send it as an offer card. [id] is what `onPaywall` receives when the user
/// taps the card; [title] is only shown to the team.
class SupportPaywall {
  final String id;
  final String title;

  const SupportPaywall({required this.id, required this.title});

  Map<String, dynamic> toJson() => {'id': id, 'title': title};
}

/// Texts of the support chat. Without your own, the chat uses its built-in
/// texts in the app's language ([SupportStrings.forLocale], 33 languages,
/// English otherwise).
class SupportStrings {
  final String title;
  final String welcomeTitle;
  final String welcomeText;
  final String messageHint;
  final String sending;
  final String sent;
  final String notDelivered;
  final String retry;
  final String viewOffer;
  final String rateApp;
  final String openLink;
  final String offerUnavailable;
  final String blocked;
  final String loadFailed;
  final String photoFailed;
  final String team;

  const SupportStrings({
    this.title = 'Support',
    this.welcomeTitle = 'How can we help?',
    this.welcomeText = "Send us a message and we'll reply here.",
    this.messageHint = 'Message',
    this.sending = 'Sending',
    this.sent = 'Sent',
    this.notDelivered = 'Not delivered',
    this.retry = 'Retry',
    this.viewOffer = 'View offer',
    this.rateApp = 'Rate the app',
    this.openLink = 'Open',
    this.offerUnavailable = 'No longer available',
    this.blocked = 'You can no longer send messages here.',
    this.loadFailed = "Couldn't load messages. Check your connection.",
    this.photoFailed = 'Could not load this photo.',
    this.team = 'Support',
  });

  /// The built-in texts for [locale]; English when the language is not covered.
  factory SupportStrings.forLocale(Locale locale) {
    final traditional = locale.languageCode == 'zh' &&
        (locale.scriptCode == 'Hant' || const {'TW', 'HK', 'MO'}.contains(locale.countryCode));
    final language = locale.languageCode == 'no' ? 'nb' : locale.languageCode;
    final t = supportTranslations[traditional ? 'zh_Hant' : language];
    if (t == null || t.length != 16) return const SupportStrings();
    return SupportStrings(
      title: t[0],
      welcomeTitle: t[1],
      welcomeText: t[2],
      messageHint: t[3],
      sending: t[4],
      sent: t[5],
      notDelivered: t[6],
      retry: t[7],
      viewOffer: t[8],
      rateApp: t[9],
      openLink: t[10],
      offerUnavailable: t[11],
      blocked: t[12],
      loadFailed: t[13],
      photoFailed: t[14],
      team: t[15],
    );
  }
}

/// A photo inside a message.
class SupportAttachment {
  final String id;
  final int? width;
  final int? height;

  const SupportAttachment({required this.id, this.width, this.height});

  factory SupportAttachment.fromJson(Map<String, dynamic> json) => SupportAttachment(
    id: json['id'] as String,
    width: (json['width'] as num?)?.toInt(),
    height: (json['height'] as num?)?.toInt(),
  );
}

enum SupportMessageStatus { sending, sent, failed }

/// One message of the conversation. [kind] is "text", "paywall", "review" or
/// "link"; the last three are cards with a button.
class SupportMessage {
  final String id;
  final String? clientId;

  /// Position in the conversation. Null until the server has stored it.
  final int? seq;
  final bool fromUser;
  final String kind;
  final String text;
  final List<SupportAttachment> attachments;
  final String? paywallId;
  final String? buttonLabel;
  final String? url;
  final DateTime createdAt;

  /// Only for messages this device is sending.
  final SupportMessageStatus status;

  /// Photos picked for a message that is still being sent.
  final List<Uint8List> localPhotos;

  const SupportMessage({
    required this.id,
    this.clientId,
    this.seq,
    required this.fromUser,
    this.kind = 'text',
    required this.text,
    this.attachments = const [],
    this.paywallId,
    this.buttonLabel,
    this.url,
    required this.createdAt,
    this.status = SupportMessageStatus.sent,
    this.localPhotos = const [],
  });

  bool get isCard => kind != 'text';

  SupportMessage copyWith({SupportMessageStatus? status}) => SupportMessage(
    id: id,
    clientId: clientId,
    seq: seq,
    fromUser: fromUser,
    kind: kind,
    text: text,
    attachments: attachments,
    paywallId: paywallId,
    buttonLabel: buttonLabel,
    url: url,
    createdAt: createdAt,
    status: status ?? this.status,
    localPhotos: localPhotos,
  );

  factory SupportMessage.fromJson(Map<String, dynamic> json) => SupportMessage(
    id: json['id'] as String,
    clientId: json['clientId'] as String?,
    seq: (json['seq'] as num?)?.toInt(),
    fromUser: json['sender'] == 'user',
    kind: (json['kind'] as String?) ?? 'text',
    text: (json['text'] as String?) ?? '',
    attachments: ((json['attachments'] as List?) ?? const [])
        .map((a) => SupportAttachment.fromJson(a as Map<String, dynamic>))
        .toList(),
    paywallId: json['paywallId'] as String?,
    buttonLabel: json['buttonLabel'] as String?,
    url: json['url'] as String?,
    createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '')?.toLocal() ?? DateTime.now(),
  );
}

/// What one fetch of the conversation returned.
class SupportPage {
  final bool hasConversation;
  final List<SupportMessage> messages;
  final int unreadCount;
  final bool blocked;

  /// The team (or its assistant) is writing an answer right now.
  final bool typing;

  const SupportPage({
    required this.hasConversation,
    required this.messages,
    required this.unreadCount,
    required this.blocked,
    this.typing = false,
  });
}
