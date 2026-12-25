import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'auth_service.dart';
import 'profile_service.dart';

class FriendEntry {
  final String uid;
  final String name;
  final String avatar;
  final int elo;
  final String friendCode;

  const FriendEntry({
    required this.uid,
    required this.name,
    required this.avatar,
    required this.elo,
    required this.friendCode,
  });
}

class FriendRequestItem {
  final String id;
  final String fromUid;
  final String fromName;
  final String fromAvatar;
  final int fromElo;
  final String fromCode;

  const FriendRequestItem({
    required this.id,
    required this.fromUid,
    required this.fromName,
    required this.fromAvatar,
    required this.fromElo,
    required this.fromCode,
  });
}

class ChallengeInvite {
  final String id;
  final String fromUid;
  final String fromName;
  final String fromAvatar;
  final String roomCode;

  const ChallengeInvite({
    required this.id,
    required this.fromUid,
    required this.fromName,
    required this.fromAvatar,
    required this.roomCode,
  });
}

/// Klan sisteminin yerini alan Arkadaşlık & ELO Liderlik Tablosu servisi.
/// Firestore `friend_requests` ve `users/{uid}.friends` alanlarıyla çalışır.
class FriendService extends ChangeNotifier {
  FriendService._internal();
  static final FriendService instance = FriendService._internal();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  List<FriendEntry> friends = [];
  List<FriendRequestItem> incomingRequests = [];
  List<ChallengeInvite> incomingChallenges = [];
  List<FriendEntry> leaderboard = [];
  bool loading = false;

  bool get _canUseCloud =>
      Firebase.apps.isNotEmpty && AuthService.instance.uid != null;

  /// Arkadaş listesi, gelen istekler, maç davetleri ve ELO liderliğini yeniler.
  Future<void> refreshAll() async {
    if (!_canUseCloud) return;
    loading = true;
    notifyListeners();
    try {
      await Future.wait([
        _loadFriends(),
        _loadIncomingRequests(),
        _loadIncomingChallenges(),
        _loadLeaderboard(),
      ]);
    } catch (e) {
      debugPrint('FriendService.refreshAll hata: $e');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadFriends() async {
    final uid = AuthService.instance.uid;
    if (uid == null) return;
    final myDoc = await _db.collection('users').doc(uid).get();
    final rawIds = myDoc.data()?['friends'];
    final friendUids = (rawIds is List)
        ? rawIds.map((e) => e.toString()).toSet().toList()
        : <String>[];

    final loaded = <FriendEntry>[];
    for (final fid in friendUids) {
      final snap = await _db.collection('users').doc(fid).get();
      final profile = snap.data()?['profile'];
      if (profile is Map) {
        loaded.add(_parseEntry(fid, Map<String, dynamic>.from(profile)));
      }
    }
    loaded.sort((a, b) => b.elo.compareTo(a.elo));
    friends = loaded;
  }

  Future<void> _loadIncomingRequests() async {
    final uid = AuthService.instance.uid;
    if (uid == null) return;
    final snap = await _db
        .collection('friend_requests')
        .where('toUid', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .limit(20)
        .get();

    incomingRequests = snap.docs.map((doc) {
      final d = doc.data();
      return FriendRequestItem(
        id: doc.id,
        fromUid: d['fromUid'] as String? ?? '',
        fromName: d['fromName'] as String? ?? '?',
        fromAvatar: d['fromAvatar'] as String? ?? '🦁',
        fromElo: (d['fromElo'] as num?)?.toInt() ?? 1000,
        fromCode: d['fromCode'] as String? ?? '',
      );
    }).toList();
  }

  Future<void> _loadIncomingChallenges() async {
    final uid = AuthService.instance.uid;
    if (uid == null) return;
    final snap = await _db
        .collection('friend_challenges')
        .where('toUid', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .limit(10)
        .get();

    incomingChallenges = snap.docs.map((doc) {
      final d = doc.data();
      return ChallengeInvite(
        id: doc.id,
        fromUid: d['fromUid'] as String? ?? '',
        fromName: d['fromName'] as String? ?? '?',
        fromAvatar: d['fromAvatar'] as String? ?? '🦁',
        roomCode: d['roomCode'] as String? ?? '',
      );
    }).toList();
  }

  Future<void> _loadLeaderboard() async {
    final snap = await _db
        .collection('users')
        .orderBy('profile.elo', descending: true)
        .limit(30)
        .get();
    final list = <FriendEntry>[];
    for (final doc in snap.docs) {
      final profile = doc.data()['profile'];
      if (profile is Map) {
        list.add(_parseEntry(doc.id, Map<String, dynamic>.from(profile)));
      }
    }
    leaderboard = list;
  }

  FriendEntry _parseEntry(String uid, Map<String, dynamic> profile) {
    final name = (profile['displayName'] as String?) ??
        (profile['name'] as String?) ??
        'Player';
    return FriendEntry(
      uid: uid,
      name: name,
      avatar: profile['avatar'] as String? ?? '🦁',
      elo: (profile['elo'] as num?)?.toInt() ?? 1000,
      friendCode: profile['friendCode'] as String? ?? '',
    );
  }

  /// Oyuncu koduyla (`C2-XXXXXX`) arkadaşlık isteği gönderir.
  /// Hata yoksa null, varsa lokalizasyon anahtarı döner.
  Future<String?> sendFriendRequestByCode(String rawCode) async {
    if (!_canUseCloud) return 'friends_offline_error';
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return 'friends_invalid_code';
    if (code == ProfileService.instance.friendCode.toUpperCase()) {
      return 'friends_cant_add_self';
    }

    final myUid = AuthService.instance.uid!;
    final query = await _db
        .collection('users')
        .where('profile.friendCode', isEqualTo: code)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return 'friends_not_found';
    final targetDoc = query.docs.first;
    final targetUid = targetDoc.id;

    if (friends.any((f) => f.uid == targetUid)) {
      return 'friends_already';
    }

    await _db.collection('friend_requests').add({
      'fromUid': myUid,
      'toUid': targetUid,
      'fromName': ProfileService.instance.name,
      'fromAvatar': ProfileService.instance.avatar,
      'fromElo': ProfileService.instance.elo,
      'fromCode': ProfileService.instance.friendCode,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return null;
  }

  Future<void> acceptRequest(FriendRequestItem req) async {
    if (!_canUseCloud) return;
    final myUid = AuthService.instance.uid!;
    await _db.collection('friend_requests').doc(req.id).update({'status': 'accepted'});
    await _db.collection('users').doc(myUid).set({
      'friends': FieldValue.arrayUnion([req.fromUid]),
    }, SetOptions(merge: true));
    // Karşı taraf kendi listesini bir sonraki açılışta kabul edilen isteklerden
    // veya doğrudan izin verilen arkadaş alanından senkronize eder.
    await refreshAll();
  }

  Future<void> rejectRequest(FriendRequestItem req) async {
    if (!_canUseCloud) return;
    await _db.collection('friend_requests').doc(req.id).update({'status': 'rejected'});
    incomingRequests.removeWhere((r) => r.id == req.id);
    notifyListeners();
  }

  Future<void> removeFriend(String friendUid) async {
    if (!_canUseCloud) return;
    final myUid = AuthService.instance.uid!;
    await _db.collection('users').doc(myUid).set({
      'friends': FieldValue.arrayRemove([friendUid]),
    }, SetOptions(merge: true));
    friends.removeWhere((f) => f.uid == friendUid);
    notifyListeners();
  }

  /// Arkadaşa özel oda koduyla 1v1 meydan okuma daveti gönderir.
  Future<void> sendChallenge({
    required String toUid,
    required String roomCode,
  }) async {
    if (!_canUseCloud) return;
    final myUid = AuthService.instance.uid!;
    await _db.collection('friend_challenges').add({
      'fromUid': myUid,
      'toUid': toUid,
      'fromName': ProfileService.instance.name,
      'fromAvatar': ProfileService.instance.avatar,
      'roomCode': roomCode,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> dismissChallenge(String challengeId) async {
    if (!_canUseCloud) return;
    await _db.collection('friend_challenges').doc(challengeId).update({'status': 'handled'});
    incomingChallenges.removeWhere((c) => c.id == challengeId);
    notifyListeners();
  }
}
