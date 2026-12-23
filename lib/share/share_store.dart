import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'wishlist_share.dart';

/// One item waiting for the owner's yes. It is not a record yet: it is text
/// that arrived, with where it came from attached so the owner can judge it.
class PendingAddition {
  const PendingAddition({
    required this.id,
    required this.shareId,
    required this.title,
    required this.signed,
    required this.source,
    required this.receivedAt,
    this.amount,
  });

  final String id;
  final String shareId;
  final String title;
  final num? amount;

  /// True when the item came back inside a reply code signed with this phone's
  /// own share key. A plain reply is the person typing, and says so.
  final bool signed;

  /// 'code' for a reply code, 'text' for words.
  final String source;
  final DateTime receivedAt;

  Map<String, dynamic> toMap() => {
        'id': id,
        'shareId': shareId,
        'title': title,
        if (amount != null) 'amount': amount,
        'signed': signed,
        'source': source,
        'receivedAt': receivedAt.toIso8601String(),
      };

  static PendingAddition? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final id = '${raw['id'] ?? ''}'.trim();
    final title = '${raw['title'] ?? ''}'.trim();
    if (id.isEmpty || title.isEmpty) return null;
    final m = raw['amount'];
    return PendingAddition(
      id: id,
      shareId: '${raw['shareId'] ?? ''}',
      title: title,
      amount: m is num ? m : num.tryParse('${m ?? ''}'),
      signed: raw['signed'] == true,
      source: '${raw['source'] ?? 'text'}',
      receivedAt: DateTime.tryParse('${raw['receivedAt'] ?? ''}') ?? clock.now(),
    );
  }
}

/// What happened when a reply was pasted. Every branch is something the person
/// can read: a silent no-op is how a share feature loses trust.
enum ShareImport {
  added,
  duplicate,
  tampered,
  expired,
  unknown,
  empty,
  unreadable,
  isShare,
  nothing,
}

class ShareImportResult {
  const ShareImportResult(this.status, this.count);
  final ShareImport status;
  final int count;
}

/// The shares this phone has issued and the items waiting on it, in the app's
/// own preferences. Nothing here leaves the phone; the codes are the only thing
/// that travels, and they travel through whatever chat the person already uses.
class WishlistShareStore {
  WishlistShareStore(this._prefs) {
    _load();
  }

  static const String sharesKey = 'share_out';
  static const String pendingKey = 'share_pending';
  static const String seenKey = 'share_seen';

  final SharedPreferences _prefs;
  final List<ShareRecord> shares = [];
  final List<PendingAddition> pending = [];
  final Set<String> seen = {};

  void _load() {
    shares.clear();
    final rawShares = _prefs.getString(sharesKey);
    if (rawShares != null && rawShares.isNotEmpty) {
      try {
        final data = jsonDecode(rawShares);
        if (data is List) {
          for (final raw in data) {
            final share = ShareRecord.fromMap(raw);
            if (share != null) shares.add(share);
          }
        }
      } catch (_) {
        // A corrupt share list is an empty one; the app still opens.
      }
    }
    pending.clear();
    final rawPending = _prefs.getString(pendingKey);
    if (rawPending != null && rawPending.isNotEmpty) {
      try {
        final data = jsonDecode(rawPending);
        if (data is List) {
          for (final raw in data) {
            final item = PendingAddition.fromMap(raw);
            if (item != null) pending.add(item);
          }
        }
      } catch (_) {}
    }
    seen.clear();
    final rawSeen = _prefs.getString(seenKey);
    if (rawSeen != null && rawSeen.isNotEmpty) {
      try {
        final data = jsonDecode(rawSeen);
        if (data is List) {
          for (final id in data) {
            seen.add('$id');
          }
        }
      } catch (_) {}
    }
  }

  Future<void> _persist() async {
    await _prefs.setString(
        sharesKey, jsonEncode([for (final s in shares) s.toMap()]));
    await _prefs.setString(
        pendingKey, jsonEncode([for (final p in pending) p.toMap()]));
    await _prefs.setString(seenKey, jsonEncode(seen.toList()));
  }

  ShareRecord? shareById(String id) {
    for (final share in shares) {
      if (share.id == id) return share;
    }
    return null;
  }

  /// The share this person and occasion already have, if one is still open.
  ShareRecord? openShareFor(String person, String occasion) {
    for (final share in shares) {
      if (share.person == person &&
          share.occasion == occasion &&
          !share.expired) {
        return share;
      }
    }
    return null;
  }

  /// A list the person can send right now. Sharing the same person and
  /// occasion again re-issues the same code with today's items, so the owner
  /// does not end up with two half-lists for one birthday.
  Future<ShareRecord> issue({
    required String person,
    required String occasion,
    required String date,
    required List<ShareItem> items,
  }) async {
    final existing = openShareFor(person, occasion);
    final now = clock.now();
    if (existing != null) {
      final refreshed = ShareRecord(
        id: existing.id,
        person: person,
        occasion: occasion,
        date: date,
        key: existing.key,
        createdAt: existing.createdAt,
        expiresAt: now.add(const Duration(days: shareDaysOpen)),
        items: items,
      );
      shares[shares.indexWhere((s) => s.id == existing.id)] = refreshed;
      await _persist();
      return refreshed;
    }
    final share = ShareRecord(
      id: newShareId(),
      person: person,
      occasion: occasion,
      date: date,
      key: newShareKey(),
      createdAt: now,
      expiresAt: now.add(const Duration(days: shareDaysOpen)),
      items: items,
    );
    shares.add(share);
    await _persist();
    return share;
  }

  /// A pasted reply becomes pending items, never records. The three failures
  /// that matter - edited, expired, already here - each come back as their own
  /// answer so the screen can say what happened instead of doing nothing.
  Future<ShareImportResult> importReply(String text, {ShareRecord? share}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const ShareImportResult(ShareImport.nothing, 0);
    if (trimmed.contains('$replyPrefix.') == false &&
        trimmed.contains('$sharePrefix.')) {
      return const ShareImportResult(ShareImport.isShare, 0);
    }
    List<ShareItem> items;
    ShareRecord? target;
    var signed = false;
    var source = 'text';
    if (trimmed.contains('$replyPrefix.')) {
      final id = replyShareId(trimmed);
      target = id == null ? null : shareById(id);
      if (target == null) return const ShareImportResult(ShareImport.unknown, 0);
      final opened = openReplyCode(trimmed, target);
      if (!opened.ok) {
        return ShareImportResult(_statusOf(opened.error!), 0);
      }
      items = opened.items;
      signed = true;
      source = 'code';
    } else {
      target = share ?? (shares.isEmpty ? null : shares.last);
      if (target == null) return const ShareImportResult(ShareImport.unknown, 0);
      items = parsePlainReply(trimmed, shareId: target.id);
      if (items.isEmpty) return const ShareImportResult(ShareImport.empty, 0);
    }
    if (target.expired) return const ShareImportResult(ShareImport.expired, 0);
    var added = 0;
    var duplicate = 0;
    for (final item in items) {
      final id = '${target.id}-${item.id}';
      if (seen.contains(id) || pending.any((p) => p.id == id)) {
        duplicate++;
        continue;
      }
      pending.add(PendingAddition(
        id: id,
        shareId: target.id,
        title: item.title,
        amount: item.amount,
        signed: signed,
        source: source,
        receivedAt: clock.now(),
      ));
      added++;
    }
    if (added > 0) {
      await _persist();
      return ShareImportResult(ShareImport.added, added);
    }
    // The same reply pasted twice, or a line that was already accepted: the
    // honest answer is that nothing new arrived.
    return ShareImportResult(
        duplicate > 0 ? ShareImport.duplicate : ShareImport.empty, 0);
  }

  /// An item the owner said no to is remembered as seen, so the same reply
  /// pasted again does not resurrect it.
  Future<void> discard(PendingAddition addition) async {
    pending.removeWhere((p) => p.id == addition.id);
    seen.add(addition.id);
    await _persist();
  }

  /// The owner accepted it: it leaves the waiting list and can never be
  /// imported a second time.
  Future<void> markAccepted(PendingAddition addition) async {
    pending.removeWhere((p) => p.id == addition.id);
    seen.add(addition.id);
    await _persist();
  }

  static ShareImport _statusOf(ShareCodeError error) {
    switch (error) {
      case ShareCodeError.tampered:
        return ShareImport.tampered;
      case ShareCodeError.expired:
        return ShareImport.expired;
      case ShareCodeError.unknown:
        return ShareImport.unknown;
      case ShareCodeError.isShare:
        return ShareImport.isShare;
      case ShareCodeError.empty:
        return ShareImport.empty;
      case ShareCodeError.unreadable:
        return ShareImport.unreadable;
    }
  }
}
