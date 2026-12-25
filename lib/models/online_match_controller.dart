import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../controllers/board_controller.dart';
import 'piece_library.dart';
import 'auth_service.dart';
import 'matchmaking_service.dart' show describeMatchmakingError;

const Duration kOpponentWarnThreshold = Duration(seconds: 30);
const Duration kOpponentClaimThreshold = Duration(seconds: 60);

/// `matches/{matchId}` dokümanını dinleyip yazan 8x8 canlı maç denetleyicisi.
class OnlineMatchController {
  OnlineMatchController(this.matchId);

  final String matchId;
  final BoardController controller = BoardController();

  String? _myUid;
  Team? myColor;
  String opponentName = '?';
  String opponentAvatar = '🦁';
  int opponentElo = 1000;
  bool isRated = true;
  String status = 'active';
  String? endReason;
  DateTime? opponentLastSeen;
  bool _disposed = false;
  bool _initialHeartbeatSent = false;

  DocumentReference<Map<String, dynamic>> get _matchRef =>
      FirebaseFirestore.instance.collection('matches').doc(matchId);

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  Timer? _heartbeatTimer;

  void listen(void Function() onUpdate) {
    _myUid = AuthService.instance.uid;
    _sub = _matchRef.snapshots().listen(
      (snap) {
        if (_disposed) return;
        final data = snap.data();
        if (data == null) return;

        final whiteUid = data['whiteUid'] as String?;
        myColor = (_myUid != null && _myUid == whiteUid) ? Team.white : Team.black;
        final amWhite = myColor == Team.white;
        opponentName = (amWhite ? data['blackName'] : data['whiteName']) as String? ?? '?';
        opponentAvatar = (amWhite ? data['blackAvatar'] : data['whiteAvatar']) as String? ?? '🦁';
        opponentElo = ((amWhite ? data['blackElo'] : data['whiteElo']) as num?)?.toInt() ?? 1000;
        isRated = data['isRated'] as bool? ?? true;
        status = data['status'] as String? ?? 'active';
        endReason = data['endReason'] as String?;

        final rawSeen = amWhite ? data['blackLastSeen'] : data['whiteLastSeen'];
        if (rawSeen is Timestamp) opponentLastSeen = rawSeen.toDate();

        controller.loadFromMatchStateJson(data);
        if (!_initialHeartbeatSent) {
          _initialHeartbeatSent = true;
          _sendHeartbeat();
        }
        onUpdate();
      },
      onError: (Object e) {
        debugPrint('OnlineMatchController dinleme hatası: ${describeMatchmakingError(e)}');
      },
    );

    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 12), (_) => _sendHeartbeat());
  }

  void _sendHeartbeat() {
    if (_disposed || myColor == null || status != 'active') return;
    final field = myColor == Team.white ? 'whiteLastSeen' : 'blackLastSeen';
    _matchRef.set({field: FieldValue.serverTimestamp()}, SetOptions(merge: true)).catchError((e) {
      debugPrint('OnlineMatchController heartbeat hatası: ${describeMatchmakingError(e)}');
    });
  }

  bool get opponentSeemsAway {
    final seen = opponentLastSeen;
    if (seen == null) return false;
    return DateTime.now().difference(seen) > kOpponentWarnThreshold;
  }

  bool get canClaimVictory {
    if (controller.isGameOver) return false;
    final seen = opponentLastSeen;
    if (seen == null) return false;
    return DateTime.now().difference(seen) > kOpponentClaimThreshold;
  }

  void dispose() {
    _disposed = true;
    _heartbeatTimer?.cancel();
    _sub?.cancel();
  }

  bool get isMyTurn =>
      myColor != null &&
      status == 'active' &&
      !controller.isGameOver &&
      controller.currentTurn == myColor;

  Future<bool> tryMove(
    int fromRow,
    int fromCol,
    int toRow,
    int toCol, {
    Piece? promoteTo,
  }) async {
    if (!isMyTurn) return false;
    final moved = controller.movePiece(
      fromRow,
      fromCol,
      toRow,
      toCol,
      promoteTo: promoteTo,
    );
    if (!moved) return false;
    final pushed = await _push();
    if (!pushed) {
      controller.rollbackLastMove();
      return false;
    }
    return true;
  }

  Future<bool> _push() async {
    final json = controller.toMatchStateJson();
    json['updatedAt'] = FieldValue.serverTimestamp();
    if (controller.isGameOver) {
      json['status'] = 'finished';
      json['endReason'] = controller.endReason?.name ?? 'checkmate';
    }
    try {
      await _matchRef.set(json, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('OnlineMatchController._push hata: ${describeMatchmakingError(e)}');
      return false;
    }
  }

  Future<void> resign() async {
    if (myColor == null || status != 'active') return;
    final winnerTeam = myColor == Team.white ? Team.black : Team.white;
    try {
      await _matchRef.set({
        'winner': winnerTeam.name,
        'isDraw': false,
        'status': 'finished',
        'endReason': 'resigned',
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('OnlineMatchController.resign hata: ${describeMatchmakingError(e)}');
    }
  }

  Future<void> claimVictoryByDisconnect() async {
    if (myColor == null || status != 'active') return;
    try {
      await _matchRef.set({
        'winner': myColor!.name,
        'isDraw': false,
        'status': 'finished',
        'endReason': 'opponentDisconnected',
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('OnlineMatchController.claimVictory hata: ${describeMatchmakingError(e)}');
    }
  }
}
