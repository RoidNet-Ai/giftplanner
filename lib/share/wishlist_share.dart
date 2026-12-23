import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';

/// A wishlist travels as text, because text is the one channel that works for
/// a person who has not installed anything: it fits in a WhatsApp message, a
/// text, an email, and it comes back the same way.
///
/// Two codes exist. The share code goes out and carries the list plus a key.
/// The reply code comes back signed with that key, so the owner's phone can
/// tell a reply built from its own share from one that was typed by hand or
/// edited on the way. Nothing here is a server: every check is arithmetic on
/// the phone that holds the list.
const String sharePrefix = 'GPW1';
const String replyPrefix = 'GPR1';

/// How long a share stays open. Two weeks covers "before the birthday" and is
/// short enough that a link forwarded months later is dead rather than a door.
const int shareDaysOpen = 14;

/// A shared list longer than this is not a wishlist any more, and a code that
/// long stops being something a person will paste.
const int maxSharedItems = 40;

class ShareItem {
  const ShareItem({required this.id, required this.title, this.amount});

  final String id;
  final String title;
  final num? amount;

  Map<String, dynamic> toMap() => {
        'i': id,
        't': title,
        if (amount != null) 'm': amount,
      };

  static ShareItem? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final id = '${raw['i'] ?? ''}'.trim();
    final title = '${raw['t'] ?? ''}'.trim();
    if (id.isEmpty || title.isEmpty) return null;
    final m = raw['m'];
    final amount = m is num ? m : num.tryParse('${m ?? ''}');
    return ShareItem(id: id, title: title, amount: amount);
  }
}

/// The owner's side of one share: who it is for, what it holds, the key that
/// signs replies, and the day it stops accepting them.
class ShareRecord {
  ShareRecord({
    required this.id,
    required this.person,
    required this.occasion,
    required this.date,
    required this.key,
    required this.createdAt,
    required this.expiresAt,
    required this.items,
  });

  final String id;
  final String person;
  final String occasion;
  final String date;
  final String key;
  final DateTime createdAt;
  final DateTime expiresAt;
  final List<ShareItem> items;

  bool get expired => clock.now().isAfter(expiresAt);

  Map<String, dynamic> toMap() => {
        'id': id,
        'person': person,
        'occasion': occasion,
        'date': date,
        'key': key,
        'createdAt': createdAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
        'items': [for (final item in items) item.toMap()],
      };

  static ShareRecord? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final id = '${raw['id'] ?? ''}'.trim();
    final key = '${raw['key'] ?? ''}'.trim();
    if (id.isEmpty || key.isEmpty) return null;
    final created = DateTime.tryParse('${raw['createdAt'] ?? ''}');
    final expires = DateTime.tryParse('${raw['expiresAt'] ?? ''}');
    if (created == null || expires == null) return null;
    final items = <ShareItem>[];
    final rawItems = raw['items'];
    if (rawItems is List) {
      for (final item in rawItems) {
        final parsed = ShareItem.fromMap(item);
        if (parsed != null) items.add(parsed);
      }
    }
    return ShareRecord(
      id: id,
      person: '${raw['person'] ?? ''}',
      occasion: '${raw['occasion'] ?? ''}',
      date: '${raw['date'] ?? ''}',
      key: key,
      createdAt: created,
      expiresAt: expires,
      items: items,
    );
  }
}

/// Why a code was refused, in words the screens can translate.
enum ShareCodeError { unreadable, tampered, expired, unknown, isShare, empty }

class ShareCodeResult {
  const ShareCodeResult._(this.share, this.error);
  const ShareCodeResult.ok(ShareRecord share) : this._(share, null);
  const ShareCodeResult.failed(ShareCodeError error) : this._(null, error);

  final ShareRecord? share;
  final ShareCodeError? error;
  bool get ok => share != null;
}

class ReplyCodeResult {
  const ReplyCodeResult._(this.items, this.error);
  const ReplyCodeResult.ok(List<ShareItem> items) : this._(items, null);
  const ReplyCodeResult.failed(ShareCodeError error) : this._(const [], error);

  final List<ShareItem> items;
  final ShareCodeError? error;
  bool get ok => error == null;
}

final RegExp _tokenPattern =
    RegExp(r'(GP[WR]1)\.([A-Za-z0-9_-]+)\.([A-Za-z0-9_-]+)');

String _b64(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

List<int>? _unb64(String text) {
  try {
    final padded = text.padRight((text.length + 3) & ~3, '=');
    return base64Url.decode(padded);
  } catch (_) {
    return null;
  }
}

/// Twelve base64 characters of an HMAC-SHA256: 72 bits. Short enough to keep a
/// code inside a text message, far past what a person could guess or a typo
/// could satisfy by accident.
String _signature(String prefix, String body, String key) {
  final mac = Hmac(sha256, utf8.encode(key)).convert(utf8.encode('$prefix.$body'));
  return _b64(mac.bytes).substring(0, 12);
}

String _code(String prefix, Map<String, dynamic> payload, String key) {
  final body = _b64(utf8.encode(jsonEncode(payload)));
  return '$prefix.$body.${_signature(prefix, body, key)}';
}

String newShareKey() {
  final now = clock.now().microsecondsSinceEpoch;
  final salt = '$now-${now * 31 % 1000003}';
  return _b64(sha256.convert(utf8.encode(salt)).bytes).substring(0, 16);
}

String newShareId() =>
    clock.now().microsecondsSinceEpoch.toRadixString(36);

/// The message the owner sends. It reads as a list first, because a person who
/// never opens the code should still see what they are being asked about.
String shareMessage(
  ShareRecord share, {
  required bool arabic,
  String? occasionLabel,
  String Function(num)? price,
}) {
  final lines = <String>[];
  lines.add(arabic
      ? 'قائمة هدايا من ${share.person}'
      : 'A gift list from ${share.person}');
  final occasion = occasionLabel ?? share.occasion;
  if (occasion.isNotEmpty) lines.add(occasion);
  for (final item in share.items.take(maxSharedItems)) {
    final amount = item.amount;
    final shown = amount == null ? '' : ' (${price?.call(amount) ?? _plain(amount)})';
    lines.add('- ${item.title}$shown');
  }
  lines.add(arabic
      ? 'أضف ما تحبه بإرسال سطر أو أكثر، أو افتح الرمز في التطبيق.'
      : 'Add anything you would like: reply with a line or two, or open the code in the app.');
  lines.add(arabic ? 'الرمز: ${shareCode(share)}' : 'Code: ${shareCode(share)}');
  return lines.join('\n');
}

String _plain(num value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

/// Short keys and arrays, not objects: this travels inside a chat message, and
/// a person still has to be able to see the list above it. A list of three
/// gifts lands around three hundred characters.
String shareCode(ShareRecord share) => _code(sharePrefix, {
      's': share.id,
      'p': share.person,
      'o': share.occasion,
      'd': share.date,
      'k': share.key,
      'e': share.expiresAt.millisecondsSinceEpoch ~/ 1000,
      'i': [
        for (final item in share.items.take(maxSharedItems))
          [item.title, if (item.amount != null) item.amount],
      ],
    }, share.key);

ShareCodeResult openShareCode(String text) {
  final match = _tokenPattern.firstMatch(text);
  if (match == null) return const ShareCodeResult.failed(ShareCodeError.unreadable);
  final prefix = match.group(1)!;
  final body = match.group(2)!;
  final sig = match.group(3)!;
  final bytes = _unb64(body);
  if (bytes == null) return const ShareCodeResult.failed(ShareCodeError.unreadable);
  Map<String, dynamic> payload;
  try {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) return const ShareCodeResult.failed(ShareCodeError.unreadable);
    payload = decoded.cast<String, dynamic>();
  } catch (_) {
    return const ShareCodeResult.failed(ShareCodeError.unreadable);
  }
  if (prefix == replyPrefix) return const ShareCodeResult.failed(ShareCodeError.isShare);
  final key = '${payload['k'] ?? ''}';
  if (key.isEmpty) return const ShareCodeResult.failed(ShareCodeError.unreadable);
  // The share carries its own key, so this check is about a code that was
  // mangled on the way (a chat client that wraps a long line, a copy that lost
  // a character), not about forgery: whoever holds the code holds the key.
  if (_signature(prefix, body, key) != sig) {
    return const ShareCodeResult.failed(ShareCodeError.tampered);
  }
  final expiry = payload['e'];
  final expires = expiry is num
      ? DateTime.fromMillisecondsSinceEpoch(expiry.toInt() * 1000)
      : null;
  final items = <ShareItem>[];
  final rawItems = payload['i'];
  if (rawItems is List) {
    for (var i = 0; i < rawItems.length; i++) {
      final raw = rawItems[i];
      if (raw is! List || raw.isEmpty) continue;
      final title = '${raw[0]}'.trim();
      if (title.isEmpty) continue;
      final amount = raw.length > 1 && raw[1] is num ? raw[1] as num : null;
      items.add(ShareItem(id: 'o$i', title: title, amount: amount));
    }
  }
  final share = ShareRecord(
    id: '${payload['s'] ?? ''}',
    person: '${payload['p'] ?? ''}',
    occasion: '${payload['o'] ?? ''}',
    date: '${payload['d'] ?? ''}',
    key: key,
    createdAt: clock.now(),
    expiresAt: expires ?? clock.now().subtract(const Duration(days: 1)),
    items: items,
  );
  if (share.id.isEmpty) return const ShareCodeResult.failed(ShareCodeError.unreadable);
  if (share.expired) return const ShareCodeResult.failed(ShareCodeError.expired);
  return ShareCodeResult.ok(share);
}

/// What the recipient sends back. Every item carries the id it was given when
/// it was written, so opening the same reply twice adds nothing twice.
String replyCode(ShareRecord share, List<ShareItem> items) =>
    _code(replyPrefix, {
      's': share.id,
      'a': [
        for (final item in items.take(maxSharedItems))
          [item.id, item.title, if (item.amount != null) item.amount],
      ],
    }, share.key);

ReplyCodeResult openReplyCode(String text, ShareRecord share) {
  final match = _tokenPattern.firstMatch(text);
  if (match == null) return const ReplyCodeResult.failed(ShareCodeError.unreadable);
  final prefix = match.group(1)!;
  final body = match.group(2)!;
  final sig = match.group(3)!;
  if (prefix != replyPrefix) return const ReplyCodeResult.failed(ShareCodeError.isShare);
  // The key is the owner's own, kept on this phone and never in the reply, so
  // this is checked before the payload is even decoded: a code that was edited
  // after it was written cannot be re-signed, and its contents are never read.
  if (_signature(prefix, body, share.key) != sig) {
    return const ReplyCodeResult.failed(ShareCodeError.tampered);
  }
  final bytes = _unb64(body);
  if (bytes == null) return const ReplyCodeResult.failed(ShareCodeError.unreadable);
  Map<String, dynamic> payload;
  try {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) return const ReplyCodeResult.failed(ShareCodeError.unreadable);
    payload = decoded.cast<String, dynamic>();
  } catch (_) {
    return const ReplyCodeResult.failed(ShareCodeError.unreadable);
  }
  if ('${payload['s'] ?? ''}' != share.id) {
    return const ReplyCodeResult.failed(ShareCodeError.unknown);
  }
  if (share.expired) return const ReplyCodeResult.failed(ShareCodeError.expired);
  final items = <ShareItem>[];
  final rawItems = payload['a'];
  if (rawItems is List) {
    for (final raw in rawItems) {
      if (raw is! List || raw.length < 2) continue;
      final id = '${raw[0]}'.trim();
      final title = '${raw[1]}'.trim();
      if (id.isEmpty || title.isEmpty) continue;
      final amount = raw.length > 2 && raw[2] is num ? raw[2] as num : null;
      items.add(ShareItem(id: id, title: title, amount: amount));
    }
  }
  if (items.isEmpty) return const ReplyCodeResult.failed(ShareCodeError.empty);
  return ReplyCodeResult.ok(items);
}

/// The other half of the promise: a person who never installs anything answers
/// in words. Their lines become candidate items, and nothing about them is
/// trusted: they carry no signature, and the owner's review is the only gate.
List<ShareItem> parsePlainReply(String text, {required String shareId}) {
  final items = <ShareItem>[];
  final seen = <String>{};
  for (final raw in text.split('\n')) {
    var line = raw.trim();
    if (line.isEmpty) continue;
    if (_tokenPattern.hasMatch(line)) continue;
    if (line.toLowerCase().startsWith('a gift list from')) continue;
    if (line.startsWith('قائمة هدايا')) continue;
    if (line.toLowerCase().startsWith('add anything you would like')) continue;
    if (line.startsWith('أضف ما تحبه')) continue;
    line = line.replaceFirst(RegExp(r'^(?:[-*•+–]|\d+[.)])\s*'), '').trim();
    if (line.length < 2) continue;
    var title = line;
    num? amount;
    final money = RegExp(
      r'^(.*?)[\s:–-]*([$€£₺]|SAR|AED|USD|EUR|GBP|TRY)?\s*(\d+(?:[.,]\d{1,2})?)\s*([$€£₺]|SAR|AED|USD|EUR|GBP|TRY|dollars?|euros?|pounds?)?$',
      caseSensitive: false,
    ).firstMatch(line);
    if (money != null) {
      final rest = money.group(1)?.trim() ?? '';
      // A line that is only a number is not an item, and a number inside a
      // name ("Formula 1 tickets") is not a price: the amount only counts when
      // something is left to be the title.
      if (rest.length >= 2 && RegExp(r'[A-Za-z\u0600-\u06FF]').hasMatch(rest)) {
        title = rest;
        amount = num.tryParse((money.group(3) ?? '').replaceAll(',', '.'));
      }
    }
    title = title.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (title.isEmpty || title.length > 120) continue;
    final id = _b64(sha256
            .convert(utf8.encode('$shareId|${title.toLowerCase()}|${amount ?? ''}'))
            .bytes)
        .substring(0, 12);
    if (!seen.add(id)) continue;
    items.add(ShareItem(id: id, title: title, amount: amount));
    if (items.length >= maxSharedItems) break;
  }
  return items;
}

/// A new item written in the recipient's own app, with an id that survives the
/// trip so a reply opened twice is the same reply.
ShareItem newReplyItem(String title, num? amount) {
  final stamp = clock.now().microsecondsSinceEpoch.toRadixString(36);
  final hash = _b64(sha256
          .convert(utf8.encode('$stamp|$title|${amount ?? ''}'))
          .bytes)
      .substring(0, 8);
  return ShareItem(id: 'r$hash', title: title.trim(), amount: amount);
}

/// The share a reply belongs to, read before anything is verified: the id is
/// what lets the phone find the key to check the rest against.
String? replyShareId(String text) {
  final match = _tokenPattern.firstMatch(text);
  if (match == null) return null;
  if (match.group(1) != replyPrefix) return null;
  final bytes = _unb64(match.group(2)!);
  if (bytes == null) return null;
  try {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map) return null;
    final id = '${decoded['s'] ?? ''}'.trim();
    return id.isEmpty ? null : id;
  } catch (_) {
    return null;
  }
}
