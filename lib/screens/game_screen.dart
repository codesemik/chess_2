import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../l10n/localization_service.dart';
import '../models/piece_library.dart';
import '../models/profile_service.dart';
import '../models/formation_service.dart';
import '../models/collection_service.dart';
import '../models/cosmetic_service.dart';
import '../models/elo_service.dart';
import '../models/sound_service.dart';
import '../models/auth_service.dart';
import '../models/cloud_sync_service.dart';
import '../models/matchmaking_service.dart';
import '../models/online_match_controller.dart';
import '../controllers/board_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/board_grid.dart';
import '../widgets/piece_emblem.dart';
import '../widgets/game_ui.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

enum _PlayState { lobby, searching, waitingRoom, playing }

/// Clash Royale tarzı ana lobi + ELO eşleştirme + Özel Oda + 8x8 Canlı Arena.
class GameScreen extends StatefulWidget {
  final ValueNotifier<String?>? externalMatchNotifier;
  final ValueNotifier<String?>? externalRoomCodeNotifier;
  final ValueChanged<int>? onSwitchTab;

  const GameScreen({
    super.key,
    this.externalMatchNotifier,
    this.externalRoomCodeNotifier,
    this.onSwitchTab,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  _PlayState playState = _PlayState.lobby;
  OnlineMatchController? _match;
  bool _resultHandled = false;
  bool _showWaitingHint = false;
  String? _resumableMatchId;
  String? _waitingRoomCode;
  Timer? _uiTickTimer;

  int? selectedRow;
  int? selectedCol;
  Point? inspectedSquare;
  List<Point> highlightedMoves = [];
  Set<Point> specialMoves = {};

  @override
  void initState() {
    super.initState();
    _checkForActiveMatch();
    widget.externalMatchNotifier?.addListener(_onExternalMatch);
    widget.externalRoomCodeNotifier?.addListener(_onExternalRoomCode);
  }

  @override
  void dispose() {
    widget.externalMatchNotifier?.removeListener(_onExternalMatch);
    widget.externalRoomCodeNotifier?.removeListener(_onExternalRoomCode);
    _uiTickTimer?.cancel();
    _match?.dispose();
    if (playState == _PlayState.searching) {
      MatchmakingService.instance.cancel();
    }
    if (playState == _PlayState.waitingRoom) {
      MatchmakingService.instance.cancelPrivateRoom();
    }
    super.dispose();
  }

  void _onExternalMatch() {
    final id = widget.externalMatchNotifier?.value;
    if (id != null && mounted) {
      widget.externalMatchNotifier?.value = null;
      _onMatched(id);
    }
  }

  void _onExternalRoomCode() {
    final code = widget.externalRoomCodeNotifier?.value;
    if (code != null && mounted) {
      widget.externalRoomCodeNotifier?.value = null;
      setState(() {
        _waitingRoomCode = code;
        playState = _PlayState.waitingRoom;
      });
    }
  }

  Future<void> _checkForActiveMatch() async {
    if (Firebase.apps.isEmpty) return;
    final uid = AuthService.instance.uid;
    if (uid == null) return;
    try {
      final matchesCol = FirebaseFirestore.instance.collection('matches');
      final asWhite = await matchesCol
          .where('whiteUid', isEqualTo: uid)
          .where('status', isEqualTo: 'active')
          .limit(1)
          .get();
      final asBlack = await matchesCol
          .where('blackUid', isEqualTo: uid)
          .where('status', isEqualTo: 'active')
          .limit(1)
          .get();
      final found = asWhite.docs.isNotEmpty
          ? asWhite.docs.first.id
          : (asBlack.docs.isNotEmpty ? asBlack.docs.first.id : null);
      if (found != null && mounted) {
        setState(() => _resumableMatchId = found);
      }
    } catch (e) {
      debugPrint('GameScreen: devam eden maç kontrolü başarısız: $e');
    }
  }

  void _resumeMatch(String matchId) {
    setState(() => _resumableMatchId = null);
    _onMatched(matchId);
  }

  void _startSearching() {
    setState(() {
      playState = _PlayState.searching;
      _showWaitingHint = false;
    });
    Future.delayed(const Duration(seconds: 8), () {
      if (mounted && playState == _PlayState.searching) {
        setState(() => _showWaitingHint = true);
      }
    });
    MatchmakingService.instance.findMatch(
      onMatched: _onMatched,
      onError: (_) {
        if (!mounted) return;
        setState(() => playState = _PlayState.lobby);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(loc('searching_error'))),
        );
      },
    );
  }

  void _openPrivateRoomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PrivateRoomSheet(
        onCreateRoom: _createPrivateRoom,
        onJoinRoom: _joinPrivateRoom,
      ),
    );
  }

  Future<void> _createPrivateRoom() async {
    final code = await MatchmakingService.instance.createPrivateRoom(
      onMatched: _onMatched,
      onError: (_) {
        if (!mounted) return;
        setState(() => playState = _PlayState.lobby);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(loc('searching_error'))),
        );
      },
    );
    if (code != null && mounted) {
      setState(() {
        _waitingRoomCode = code;
        playState = _PlayState.waitingRoom;
      });
    }
  }

  Future<void> _joinPrivateRoom(String code) async {
    final matchId = await MatchmakingService.instance.joinPrivateRoom(code);
    if (!mounted) return;
    if (matchId != null) {
      _onMatched(matchId);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc('private_room_join_error'))),
      );
    }
  }

  void _cancelPrivateRoom() {
    MatchmakingService.instance.cancelPrivateRoom();
    setState(() {
      _waitingRoomCode = null;
      playState = _PlayState.lobby;
    });
  }

  void _onMatched(String matchId) {
    if (!mounted) return;
    _match?.dispose();
    final match = OnlineMatchController(matchId);
    match.listen(() {
      if (!mounted) return;
      setState(() {
        if (match.controller.isGameOver && !_resultHandled) {
          _resultHandled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) => _showGameOverDialog());
        }
      });
    });
    _uiTickTimer?.cancel();
    _uiTickTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && playState == _PlayState.playing) setState(() {});
    });
    setState(() {
      _match = match;
      _waitingRoomCode = null;
      playState = _PlayState.playing;
      selectedRow = null;
      selectedCol = null;
      highlightedMoves = [];
      _resultHandled = false;
    });
  }

  void _cancelSearching() {
    MatchmakingService.instance.cancel();
    setState(() => playState = _PlayState.lobby);
  }

  void _returnToLobby() {
    _uiTickTimer?.cancel();
    _match?.dispose();
    setState(() {
      _match = null;
      playState = _PlayState.lobby;
    });
  }

  Future<void> _confirmLeaveMatch() async {
    final match = _match;
    if (match == null || match.controller.isGameOver) {
      _returnToLobby();
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc('leave_match_title')),
        content: Text(loc('leave_match_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc('close')),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.crimson),
            child: Text(loc('resign_button')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (!_resultHandled && match.isRated) {
        _resultHandled = true;
        ProfileService.instance.applyMatchResult(
          opponentElo: match.opponentElo,
          won: false,
          isDraw: false,
        );
        unawaited(CloudSyncService.instance.saveNow());
      }
      await match.resign();
      _returnToLobby();
    }
  }

  Future<void> _onSquareTap(int row, int col) async {
    final match = _match;
    if (match == null) return;
    final controller = match.controller;
    final tapped = controller.grid[row][col];

    if (selectedRow == null && selectedCol == null) {
      if (tapped != null && tapped.team == controller.currentTurn && match.isMyTurn) {
        setState(() {
          selectedRow = row;
          selectedCol = col;
          inspectedSquare = null;
          highlightedMoves = controller.legalMovesFor(row, col);
          specialMoves = controller.specialMovesFor(row, col);
        });
      } else {
        setState(() {
          inspectedSquare = tapped != null ? Point(row, col) : null;
        });
      }
      return;
    }

    final isLegal = highlightedMoves.contains(Point(row, col));
    final fromRow = selectedRow!;
    final fromCol = selectedCol!;
    final prevSelected = controller.grid[fromRow][fromCol];

    if (!isLegal &&
        tapped != null &&
        prevSelected != null &&
        tapped.team == prevSelected.team &&
        match.isMyTurn) {
      setState(() {
        selectedRow = row;
        selectedCol = col;
        inspectedSquare = null;
        highlightedMoves = controller.legalMovesFor(row, col);
        specialMoves = controller.specialMovesFor(row, col);
      });
      return;
    }

    if (!isLegal) {
      setState(() {
        selectedRow = null;
        selectedCol = null;
        highlightedMoves = [];
        specialMoves = {};
        inspectedSquare = tapped != null ? Point(row, col) : null;
      });
      return;
    }

    setState(() {
      selectedRow = null;
      selectedCol = null;
      inspectedSquare = null;
      highlightedMoves = [];
      specialMoves = {};
    });

    final hadEnemy = controller.grid[row][col] != null;
    Piece? promoteTo;
    if (controller.needsPromotion(fromRow, fromCol, row, col)) {
      promoteTo = await showPromotionDialog(context, match.myColor!);
    }
    final ok = await match.tryMove(fromRow, fromCol, row, col, promoteTo: promoteTo);
    if (ok) {
      if (controller.lastMoveWasCheck) {
        SoundService.instance.playCheck();
      } else if (hadEnemy) {
        SoundService.instance.playCapture();
      } else {
        SoundService.instance.playMove();
      }
    } else if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc('searching_error'))),
      );
    }
  }

  Future<void> _resign() async {
    final match = _match;
    if (match == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc('resign_confirm_title')),
        content: Text(loc('resign_confirm_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc('close')),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.crimson),
            child: Text(loc('resign_button')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await match.resign();
    }
  }

  void _showGameOverDialog() {
    final match = _match;
    if (match == null || !match.controller.isGameOver) return;

    final isDraw = match.controller.isDraw;
    final iWon = !isDraw && match.controller.winner == match.myColor;

    int? eloDelta;
    if (match.isRated) {
      eloDelta = ProfileService.instance.applyMatchResult(
        opponentElo: match.opponentElo,
        won: iWon,
        isDraw: isDraw,
      );
    }

    final goldEarned = EloService.goldRewardFor(won: iWon, isDraw: isDraw);
    CollectionService.instance.addGold(goldEarned);
    unawaited(CloudSyncService.instance.saveNow());
    if (iWon) SoundService.instance.playVictory();

    final String message;
    if (isDraw) {
      switch (match.controller.endReason) {
        case GameEndReason.stalemate:
          message = loc('match_draw_stalemate');
          break;
        case GameEndReason.insufficientMaterial:
          message = loc('match_draw_insufficient');
          break;
        case GameEndReason.fiftyMoveRule:
          message = loc('match_draw_fifty');
          break;
        case GameEndReason.threefoldRepetition:
          message = loc('match_draw_repetition');
          break;
        default:
          message = loc('match_draw');
      }
    } else {
      switch (match.endReason) {
        case 'resigned':
          message = iWon ? loc('match_opponent_resigned') : loc('match_you_resigned');
          break;
        case 'opponentDisconnected':
        case 'opponent_disconnected':
          message = iWon ? loc('match_won_by_disconnect') : loc('match_lost_by_disconnect');
          break;
        default:
          message = iWon ? loc('match_you_won') : loc('match_you_lost');
      }
    }

    final eloStr = eloDelta == null
        ? null
        : '${eloDelta >= 0 ? '+' : ''}$eloDelta ${loc('elo')} (${ProfileService.instance.elo})';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Center(child: GameTitleText(loc('game_over'), fontSize: 22)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            if (eloStr != null)
              GameHudPill(
                icon: Icons.emoji_events,
                accent: (eloDelta ?? 0) >= 0 ? AppColors.emerald : AppColors.crimson,
                value: eloStr,
              ),
            const SizedBox(height: 8),
            GameHudPill(
              icon: Icons.monetization_on,
              accent: AppColors.gold,
              value: '+$goldEarned ${loc('gold')}',
            ),
          ],
        ),
        actions: [
          Game3DButton(
            label: loc('return_to_lobby'),
            variant: GameButtonVariant.gold,
            height: 46,
            expand: true,
            onPressed: () {
              Navigator.of(context).pop();
              _returnToLobby();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocalizationService.instance,
      builder: (context, _) {
        switch (playState) {
          case _PlayState.lobby:
            return _buildClashRoyaleLobby();
          case _PlayState.searching:
            return _buildSearching();
          case _PlayState.waitingRoom:
            return _buildWaitingRoom();
          case _PlayState.playing:
            return _buildBoard();
        }
      },
    );
  }

  // ---------------------------------------------------------------------
  // TEMİZ, OLGUN İMPARATORLUK YEŞİMİ LOBİSİ
  // ---------------------------------------------------------------------

  Widget _buildClashRoyaleLobby() {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ProfileService.instance,
        CollectionService.instance,
        FormationService.instance,
        CosmeticService.instance,
      ]),
      builder: (context, _) {
        final profile = ProfileService.instance;
        final collection = CollectionService.instance;
        final formation = FormationService.instance;
        final frame = CosmeticService.instance.activeFrame;

        return Column(
          children: [
            // 1) ÜST KAYNAK ÇUBUĞU
            Container(
              color: AppColors.topBar,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF39B5AC), Color(0xFF196E6A)],
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.skyBlue.withValues(alpha: 0.6),
                              width: 1.2,
                            ),
                          ),
                          child: const Icon(Icons.workspace_premium, color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${profile.elo} ${loc('elo')}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            Container(
                              width: 76,
                              height: 6,
                              margin: const EdgeInsets.only(top: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A2426),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: ((profile.elo % 200) / 200).clamp(0.15, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.skyBlue,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => widget.onSwitchTab?.call(1),
                    child: GameHudPill(
                      icon: Icons.monetization_on,
                      accent: AppColors.gold,
                      value: '${collection.gold}',
                      showPlus: true,
                    ),
                  ),
                  const SizedBox(width: 6),
                  GameHudPill(
                    icon: Icons.emoji_events,
                    accent: AppColors.emerald,
                    value: '${profile.wins}',
                  ),
                ],
              ),
            ),

            // 2) OYUNCU BANNER + SAĞ ÜST BUTONLAR & 8x8 ARENA ETİKETİ
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 12,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ProfileScreen()),
                      ),
                      child: Container(
                        height: 82,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF1A5255), Color(0xFF0E2F32)],
                          ),
                          border: Border.all(color: AppColors.border, width: 1.3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(colors: frame.gradientColors),
                                      ),
                                      child: CircleAvatar(
                                        radius: 19,
                                        backgroundColor: const Color(0xFF092224),
                                        child: Text(profile.avatar, style: const TextStyle(fontSize: 19)),
                                      ),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            profile.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                          Text(
                                            profile.friendCode,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.goldSoft,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Container(
                              height: 24,
                              color: const Color(0xFF071C1E),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Row(
                                children: [
                                  const Icon(Icons.emoji_events, size: 13.5, color: AppColors.gold),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${profile.elo}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.goldSoft,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    profile.eloRankTitle,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  Expanded(
                    flex: 9,
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _SquareHudBtn(
                              icon: Icons.people_outline,
                              onTap: () => widget.onSwitchTab?.call(4),
                            ),
                            _SquareHudBtn(
                              icon: Icons.leaderboard_outlined,
                              onTap: () => widget.onSwitchTab?.call(4),
                            ),
                            _SquareHudBtn(
                              icon: Icons.menu,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const SettingsScreen()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: () => widget.onSwitchTab?.call(4),
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(11),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFFF0C76B), Color(0xFFC58A29)],
                              ),
                              border: Border.all(
                                color: const Color(0xFFFBE5A6).withValues(alpha: 0.65),
                                width: 1.1,
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.shield, color: Color(0xFF1A1104), size: 19),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '8×8 ARENA',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.6,
                                      color: Color(0xFF1A1104),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (_resumableMatchId != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: GamePanel(
                  accentColor: AppColors.emerald,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.history, color: AppColors.emerald, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          loc('resume_match_title'),
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Game3DButton(
                        label: loc('resume_match_button'),
                        variant: GameButtonVariant.emerald,
                        height: 36,
                        fontSize: 11.5,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        onPressed: () => _resumeMatch(_resumableMatchId!),
                      ),
                    ],
                  ),
                ),
              ),

            // 3) ORTA MERKEZ — OLGUN, SADE VE PRESTİJLİ GRANDMASTER SAHNESİ
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Zarif altın halkalı Şah/Arena amblemi
                      Container(
                        width: 146,
                        height: 146,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.gold.withValues(alpha: 0.22),
                              const Color(0xFF0E3436).withValues(alpha: 0.0),
                            ],
                          ),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.55),
                            width: 1.6,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withValues(alpha: 0.16),
                              blurRadius: 28,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(6),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/lobby_crest.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Center(
                              child: PieceEmblem(
                                piece: formation.king,
                                size: 96,
                                showStatusBadges: false,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      GameTitleText(
                        loc('app_title'),
                        fontSize: 32,
                        letterSpacing: 4.5,
                        gradientColors: const [
                          Color(0xFFFFF4D2),
                          Color(0xFFE5B552),
                          Color(0xFFC58A29),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // ELO Unvan Rozeti (Kullanıcının koruduğu alan)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xCC071C1E),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.7),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.emoji_events, size: 15, color: AppColors.gold),
                            const SizedBox(width: 6),
                            Text(
                              '${profile.eloRankTitle.toUpperCase()}  •  ${profile.elo}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                                color: AppColors.goldSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Seçili 8x8 Ordu Önizleme (sade, tıklayınca Kartlarım'a gider)
                      GestureDetector(
                        onTap: () => widget.onSwitchTab?.call(3),
                        child: GamePanel(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: formation.backRank
                                .map((p) => PieceEmblem(
                                      piece: p,
                                      size: 32,
                                      showStatusBadges: false,
                                    ))
                                .toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 4) SADE VE GÜÇLÜ ANA SAVAŞ ALANI
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
              child: Column(
                children: [
                  Game3DButton(
                    label: loc('battle_button'),
                    icon: Icons.flash_on,
                    variant: GameButtonVariant.gold,
                    height: 58,
                    fontSize: 18,
                    expand: true,
                    onPressed: _startSearching,
                  ),
                  const SizedBox(height: 10),
                  Game3DButton(
                    label: loc('private_room_button'),
                    icon: Icons.meeting_room_outlined,
                    variant: GameButtonVariant.slate,
                    height: 44,
                    fontSize: 13.5,
                    expand: true,
                    onPressed: _openPrivateRoomSheet,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  // ARAMA & ÖZEL ODA BEKLEME
  // ---------------------------------------------------------------------

  Widget _buildSearching() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GamePanel(
          accentColor: AppColors.gold,
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 58,
                height: 58,
                child: CircularProgressIndicator(strokeWidth: 5, color: AppColors.gold),
              ),
              const SizedBox(height: 20),
              GameTitleText(loc('searching_opponent'), fontSize: 19),
              if (_showWaitingHint) ...[
                const SizedBox(height: 10),
                Text(
                  loc('searching_waiting_hint'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 22),
              Game3DButton(
                label: loc('cancel_search'),
                variant: GameButtonVariant.crimson,
                height: 46,
                onPressed: _cancelSearching,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWaitingRoom() {
    final code = _waitingRoomCode ?? '------';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GamePanel(
          accentColor: AppColors.gold,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.gold),
              const SizedBox(height: 18),
              GameTitleText(loc('private_room_waiting'), fontSize: 18),
              const SizedBox(height: 8),
              Text(loc('private_room_share_hint'),
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: code));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(loc('private_room_copied'))),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.topBar,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.gold, width: 2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GameTitleText(
                        code,
                        fontSize: 28,
                        letterSpacing: 4,
                        gradientColors: const [Color(0xFFFFF3B0), Color(0xFFFFCA28)],
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.copy, color: AppColors.gold),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Game3DButton(
                label: loc('cancel'),
                variant: GameButtonVariant.crimson,
                height: 46,
                onPressed: _cancelPrivateRoom,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // 8x8 CANLI MAÇ ARENASI
  // ---------------------------------------------------------------------

  Widget _buildBoard() {
    final match = _match;
    if (match == null || match.myColor == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    }
    final controller = match.controller;
    final selectedPiece = (selectedRow != null && selectedCol != null)
        ? controller.grid[selectedRow!][selectedCol!]
        : null;
    final inspectedPiece = (selectedPiece == null && inspectedSquare != null)
        ? controller.grid[inspectedSquare!.row][inspectedSquare!.col]
        : null;
    final activePiece = selectedPiece ?? inspectedPiece;

    return Column(
      children: [
        Container(
          color: AppColors.topBar,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: Colors.white),
                onPressed: _confirmLeaveMatch,
              ),
              Expanded(child: _buildStatusBar(match)),
              IconButton(
                icon: const Icon(Icons.flag_rounded, color: AppColors.crimson),
                tooltip: loc('resign_button'),
                onPressed: !controller.isGameOver ? _resign : null,
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
          child: GamePanel(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            borderRadius: 12,
            accentColor: !match.isMyTurn && !controller.isGameOver ? AppColors.gold : null,
            child: Row(
              children: [
                Text(match.opponentAvatar, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                GameTitleText(match.opponentName, fontSize: 13),
                const SizedBox(width: 6),
                Text('${match.opponentElo} ${loc('elo')}',
                    style: const TextStyle(fontSize: 11, color: AppColors.goldSoft, fontWeight: FontWeight.w800)),
                const Spacer(),
                _CapturedRow(
                  pieces: match.myColor == Team.white
                      ? controller.capturedWhite
                      : controller.capturedBlack,
                ),
              ],
            ),
          ),
        ),

        if (!controller.isGameOver && match.opponentSeemsAway)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: GamePanel(
              accentColor: AppColors.ember,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.wifi_off, size: 16, color: AppColors.ember),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(loc('opponent_away_hint'), style: const TextStyle(fontSize: 11)),
                  ),
                  if (match.canClaimVictory)
                    Game3DButton(
                      label: loc('claim_victory_button'),
                      variant: GameButtonVariant.gold,
                      height: 34,
                      fontSize: 11,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      onPressed: () => match.claimVictoryByDisconnect(),
                    ),
                ],
              ),
            ),
          ),

        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: BoardGrid(
                controller: controller,
                selectedRow: selectedRow,
                selectedCol: selectedCol,
                inspectedSquare: inspectedSquare,
                highlightedMoves: highlightedMoves,
                specialMoves: specialMoves,
                onSquareTap: _onSquareTap,
                onPieceLongPress: (piece) => showPieceInfoDialog(context, piece),
                flipped: match.myColor == Team.black,
              ),
            ),
          ),
        ),

        MatchPieceInspectorBar(
          controller: controller,
          activePiece: activePiece,
          hasSpecialMoveAvailable: specialMoves.isNotEmpty,
        ),

        if (controller.moveHistory.isNotEmpty)
          SizedBox(
            height: 28,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: controller.moveHistory.length,
              itemBuilder: (context, i) => Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.topBar,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '${i + 1}. ${controller.moveHistory[i]}',
                  style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),

        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: GamePanel(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            borderRadius: 12,
            accentColor: match.isMyTurn && !controller.isGameOver ? AppColors.emerald : null,
            child: Row(
              children: [
                Text(ProfileService.instance.avatar, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                GameTitleText(ProfileService.instance.name, fontSize: 13),
                const SizedBox(width: 6),
                Text('${ProfileService.instance.elo} ${loc('elo')}',
                    style: const TextStyle(fontSize: 11, color: AppColors.goldSoft, fontWeight: FontWeight.w800)),
                const Spacer(),
                _CapturedRow(
                  pieces: match.myColor == Team.white
                      ? controller.capturedBlack
                      : controller.capturedWhite,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBar(OnlineMatchController match) {
    final controller = match.controller;
    final isCheck = controller.lastMoveWasCheck && !controller.isGameOver;
    final turnLabel = controller.isGameOver
        ? loc('game_over')
        : (match.isMyTurn ? loc('your_turn') : loc('opponent_turn'));
    final turnColor = controller.currentTurn == Team.white ? Colors.white : const Color(0xFF1E1B2E);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: turnColor,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.gold, width: 1.5),
          ),
        ),
        const SizedBox(width: 8),
        GameTitleText(turnLabel, fontSize: 15),
        if (isCheck) ...[
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.crimson,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.black, width: 1.4),
            ),
            child: GameTitleText(loc('check'), fontSize: 11),
          ),
        ],
      ],
    );
  }
}

class _SquareHudBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _SquareHudBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1F5D61), Color(0xFF10373A)],
          ),
          border: Border.all(color: AppColors.border, width: 1.2),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 19),
      ),
    );
  }
}

class _CapturedRow extends StatelessWidget {
  final List<Piece> pieces;
  const _CapturedRow({required this.pieces});

  @override
  Widget build(BuildContext context) {
    if (pieces.isEmpty) return const SizedBox.shrink();
    final visible = pieces.length > 6 ? pieces.sublist(pieces.length - 6) : pieces;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...visible.map((p) => Padding(
              padding: const EdgeInsets.only(left: 2),
              child: PieceEmblem(piece: p, size: 18, showStatusBadges: false, showRarityRim: false),
            )),
      ],
    );
  }
}

class _PrivateRoomSheet extends StatefulWidget {
  final Future<void> Function() onCreateRoom;
  final Future<void> Function(String code) onJoinRoom;

  const _PrivateRoomSheet({
    required this.onCreateRoom,
    required this.onJoinRoom,
  });

  @override
  State<_PrivateRoomSheet> createState() => _PrivateRoomSheetState();
}

class _PrivateRoomSheetState extends State<_PrivateRoomSheet> {
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: GameTitleText(loc('private_room_button'), fontSize: 20)),
            const SizedBox(height: 18),
            Game3DButton(
              label: loc('private_room_create'),
              icon: Icons.add_circle_outline,
              variant: GameButtonVariant.gold,
              expand: true,
              onPressed: () {
                Navigator.of(context).pop();
                widget.onCreateRoom();
              },
            ),
            const Divider(height: 28),
            TextField(
              controller: _codeCtrl,
              maxLength: 6,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(labelText: loc('private_room_code_label')),
            ),
            const SizedBox(height: 10),
            Game3DButton(
              label: loc('private_room_join'),
              icon: Icons.login,
              variant: GameButtonVariant.emerald,
              expand: true,
              onPressed: () {
                final code = _codeCtrl.text.trim();
                Navigator.of(context).pop();
                widget.onJoinRoom(code);
              },
            ),
          ],
        ),
      ),
    );
  }
}
