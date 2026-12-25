import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';
import 'profile_service.dart';
import 'match_state_builder.dart';

String describeMatchmakingError(Object e) {
  try {
    final dynamic d = e;
    final boxed = d.error;
    if (boxed != null) return '$e  |  gerçek hata: $boxed';
  } catch (_) {}
  return e.toString();
}

bool isQueueEntryStale(
  DateTime? joinedAt, {
  required DateTime now,
  Duration staleAfter = MatchmakingService._staleAfter,
}) {
  if (joinedAt == null) return false;
  return now.difference(joinedAt) > staleAfter;
}

/// ELO tabanlı gerçek zamanlı eşleştirme + Arkadaşlarla 6 haneli özel oda (1v1).
class MatchmakingService {
  MatchmakingService._internal();
  static final MatchmakingService instance = MatchmakingService._internal();

  static const Duration _staleAfter = Duration(seconds: 90);

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _queueCol =>
      _firestore.collection('matchmaking_queue');
  CollectionReference<Map<String, dynamic>> get _usersCol =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get _matchesCol =>
      _firestore.collection('matches');
  CollectionReference<Map<String, dynamic>> get _roomsCol =>
      _firestore.collection('private_rooms');

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _queueSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _roomSub;
  Timer? _retryTimer;
  bool _searching = false;
  DateTime? _searchStartedAt;
  String? _activeRoomCode;

  /// ELO dereceli eşleştirme kuyruğuna girer.
  Future<void> findMatch({
    required void Function(String matchId) onMatched,
    required void Function(Object error) onError,
  }) async {
    final uid = AuthService.instance.uid;
    if (uid == null) {
      onError(StateError('Oturum açılmamış'));
      return;
    }

    _searching = true;
    _searchStartedAt = DateTime.now();
    try {
      await _queueCol.doc(uid).set({
        'uid': uid,
        'displayName': ProfileService.instance.name,
        'avatar': ProfileService.instance.avatar,
        'elo': ProfileService.instance.elo,
        'joinedAt': FieldValue.serverTimestamp(),
        'matchId': null,
      });

      await _queueSub?.cancel();
      _queueSub = _queueCol.doc(uid).snapshots().listen(
        (snap) {
          final matchId = snap.data()?['matchId'];
          if (matchId is String && _searching) {
            _searching = false;
            _retryTimer?.cancel();
            _queueSub?.cancel();
            _queueCol.doc(uid).delete().catchError((_) {});
            onMatched(matchId);
          }
        },
        onError: (Object e) {
          debugPrint('MatchmakingService hata: ${describeMatchmakingError(e)}');
          if (_searching) {
            _searching = false;
            _retryTimer?.cancel();
            onError(e);
          }
        },
      );

      await _tryPairWithWaitingOpponent(uid);

      _retryTimer?.cancel();
      _retryTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (!_searching) {
          _retryTimer?.cancel();
          return;
        }
        _tryPairWithWaitingOpponent(uid);
      });
    } catch (e) {
      _searching = false;
      debugPrint('MatchmakingService.findMatch hata: ${describeMatchmakingError(e)}');
      onError(e);
    }
  }

  /// Arkadaşla 1v1 için 6 haneli özel oda oluşturur ve rakip katıldığında [onMatched] çağırır.
  Future<String?> createPrivateRoom({
    required void Function(String matchId) onMatched,
    required void Function(Object error) onError,
  }) async {
    final uid = AuthService.instance.uid;
    if (uid == null) {
      onError(StateError('Oturum açılmamış'));
      return null;
    }

    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    final code = List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
    _activeRoomCode = code;

    try {
      await _roomsCol.doc(code).set({
        'hostUid': uid,
        'hostName': ProfileService.instance.name,
        'hostAvatar': ProfileService.instance.avatar,
        'hostElo': ProfileService.instance.elo,
        'matchId': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _roomSub?.cancel();
      _roomSub = _roomsCol.doc(code).snapshots().listen(
        (snap) {
          final matchId = snap.data()?['matchId'];
          if (matchId is String) {
            _roomSub?.cancel();
            _activeRoomCode = null;
            onMatched(matchId);
          }
        },
        onError: onError,
      );
      return code;
    } catch (e) {
      _activeRoomCode = null;
      onError(e);
      return null;
    }
  }

  /// 6 haneli özel oda koduna katılır ve iki arkadaş arasında maçı başlatır.
  Future<String?> joinPrivateRoom(String rawCode) async {
    final uid = AuthService.instance.uid;
    if (uid == null) return null;
    final code = rawCode.trim().toUpperCase();
    if (code.length < 4) return null;

    final roomRef = _roomsCol.doc(code);
    final matchRef = _matchesCol.doc();

    try {
      await _firestore.runTransaction((tx) async {
        final roomSnap = await tx.get(roomRef);
        if (!roomSnap.exists) throw StateError('Oda bulunamadı');
        final room = roomSnap.data()!;
        if (room['matchId'] != null) throw StateError('Oda dolu');
        final hostUid = room['hostUid'] as String;
        if (hostUid == uid) throw StateError('Kendi odana katılamazsın');

        final hostUser = await tx.get(_usersCol.doc(hostUid));
        final guestUser = await tx.get(_usersCol.doc(uid));

        final initialState = buildInitialMatchStateJson(
          whiteFormationJson: hostUser.data()?['formation'] as Map<String, dynamic>?,
          blackFormationJson: guestUser.data()?['formation'] as Map<String, dynamic>?,
        );

        tx.set(matchRef, {
          'whiteUid': hostUid,
          'blackUid': uid,
          'whiteName': room['hostName'] ?? '?',
          'blackName': ProfileService.instance.name,
          'whiteAvatar': room['hostAvatar'] ?? '🦁',
          'blackAvatar': ProfileService.instance.avatar,
          'whiteElo': room['hostElo'] ?? 1000,
          'blackElo': ProfileService.instance.elo,
          'isRated': false,
          'status': 'active',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'whiteLastSeen': FieldValue.serverTimestamp(),
          'blackLastSeen': FieldValue.serverTimestamp(),
          ...initialState,
        });

        tx.update(roomRef, {'matchId': matchRef.id});
      });
      return matchRef.id;
    } catch (e) {
      debugPrint('MatchmakingService.joinPrivateRoom hata: ${describeMatchmakingError(e)}');
      return null;
    }
  }

  Future<void> cancelPrivateRoom() async {
    await _roomSub?.cancel();
    _roomSub = null;
    final code = _activeRoomCode;
    _activeRoomCode = null;
    if (code != null) {
      try {
        await _roomsCol.doc(code).delete();
      } catch (_) {}
    }
  }

  bool _isStale(Map<String, dynamic>? data) {
    final joinedAt = data?['joinedAt'];
    if (joinedAt is! Timestamp) return false;
    return isQueueEntryStale(joinedAt.toDate(), now: DateTime.now());
  }

  int _eloTolerance() {
    final started = _searchStartedAt;
    if (started == null) return 200;
    final waitedSec = DateTime.now().difference(started).inSeconds;
    if (waitedSec < 10) return 150;
    if (waitedSec < 20) return 350;
    return 9999; // 20 sn sonra herhangi bir rakiple eşleş
  }

  Future<void> _tryPairWithWaitingOpponent(String myUid) async {
    final candidates = await _queueCol
        .where('matchId', isEqualTo: null)
        .limit(10)
        .get();

    final myElo = ProfileService.instance.elo;
    final tolerance = _eloTolerance();

    final validDocs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final doc in candidates.docs) {
      if (doc.id == myUid) continue;
      if (_isStale(doc.data())) {
        await _queueCol.doc(doc.id).delete().catchError((_) {});
        continue;
      }
      final candElo = (doc.data()['elo'] as num?)?.toInt() ?? 1000;
      if ((candElo - myElo).abs() <= tolerance) {
        validDocs.add(doc);
      }
    }

    // En yakın ELO'lu adayı önce dene.
    validDocs.sort((a, b) {
      final ea = (a.data()['elo'] as num?)?.toInt() ?? 1000;
      final eb = (b.data()['elo'] as num?)?.toInt() ?? 1000;
      return (ea - myElo).abs().compareTo((eb - myElo).abs());
    });

    for (final doc in validDocs) {
      if (!_searching) return;
      final success = await _tryTransactionalMatch(myUid, doc.id);
      if (success) return;
    }
  }

  Future<bool> _tryTransactionalMatch(String myUid, String candidateUid) async {
    final matchRef = _matchesCol.doc();
    try {
      await _firestore.runTransaction((tx) async {
        final myQueueRef = _queueCol.doc(myUid);
        final candidateQueueRef = _queueCol.doc(candidateUid);

        final myQueueSnap = await tx.get(myQueueRef);
        final candidateQueueSnap = await tx.get(candidateQueueRef);

        if (!myQueueSnap.exists || !candidateQueueSnap.exists) {
          throw StateError('Kuyruk kaydı bulunamadı');
        }
        if (myQueueSnap.data()?['matchId'] != null ||
            candidateQueueSnap.data()?['matchId'] != null) {
          throw StateError('Zaten eşleşmiş');
        }
        if (_isStale(candidateQueueSnap.data())) {
          tx.delete(candidateQueueRef);
          throw StateError('Hayalet kayıt');
        }

        final myUserSnap = await tx.get(_usersCol.doc(myUid));
        final candidateUserSnap = await tx.get(_usersCol.doc(candidateUid));

        // Rastgele renk ataması (50/50 Beyaz/Siyah adaleti).
        final iAmWhite = Random().nextBool();
        final whiteUid = iAmWhite ? myUid : candidateUid;
        final blackUid = iAmWhite ? candidateUid : myUid;
        final whiteQueue = iAmWhite ? myQueueSnap.data() : candidateQueueSnap.data();
        final blackQueue = iAmWhite ? candidateQueueSnap.data() : myQueueSnap.data();
        final whiteUser = iAmWhite ? myUserSnap.data() : candidateUserSnap.data();
        final blackUser = iAmWhite ? candidateUserSnap.data() : myUserSnap.data();

        final initialState = buildInitialMatchStateJson(
          whiteFormationJson: whiteUser?['formation'] as Map<String, dynamic>?,
          blackFormationJson: blackUser?['formation'] as Map<String, dynamic>?,
        );

        tx.set(matchRef, {
          'whiteUid': whiteUid,
          'blackUid': blackUid,
          'whiteName': whiteQueue?['displayName'] ?? '?',
          'blackName': blackQueue?['displayName'] ?? '?',
          'whiteAvatar': whiteQueue?['avatar'] ?? '🦁',
          'blackAvatar': blackQueue?['avatar'] ?? '🦁',
          'whiteElo': whiteQueue?['elo'] ?? 1000,
          'blackElo': blackQueue?['elo'] ?? 1000,
          'isRated': true,
          'status': 'active',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'whiteLastSeen': FieldValue.serverTimestamp(),
          'blackLastSeen': FieldValue.serverTimestamp(),
          ...initialState,
        });

        tx.update(myQueueRef, {'matchId': matchRef.id});
        tx.update(candidateQueueRef, {'matchId': matchRef.id});
      });
      return true;
    } catch (e) {
      debugPrint('MatchmakingService tx: ${describeMatchmakingError(e)}');
      return false;
    }
  }

  Future<void> cancel() async {
    _searching = false;
    _retryTimer?.cancel();
    _retryTimer = null;
    await _queueSub?.cancel();
    _queueSub = null;
    final uid = AuthService.instance.uid;
    if (uid != null) {
      try {
        await _queueCol.doc(uid).delete();
      } catch (_) {}
    }
  }
}
