import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/localization_service.dart';
import '../models/friend_service.dart';
import '../models/matchmaking_service.dart';
import '../models/profile_service.dart';
import '../models/elo_service.dart';
import '../theme/app_theme.dart';
import '../widgets/game_ui.dart';

/// Arkadaşlık & ELO Sıralama ekranı (mobil oyun arayüzü).
class FriendsScreen extends StatefulWidget {
  final void Function(String matchId)? onJoinMatch;
  final void Function(String roomCode)? onHostRoomCreated;

  const FriendsScreen({
    super.key,
    this.onJoinMatch,
    this.onHostRoomCreated,
  });

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final TextEditingController _codeCtrl = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    FriendService.instance.refreshAll();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendRequest() async {
    setState(() => _sending = true);
    final errKey = await FriendService.instance.sendFriendRequestByCode(_codeCtrl.text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (errKey == null) {
      _codeCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc('friends_request_sent'))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc(errKey))),
      );
    }
  }

  Future<void> _challengeFriend(FriendEntry friend) async {
    final code = await MatchmakingService.instance.createPrivateRoom(
      onMatched: (matchId) => widget.onJoinMatch?.call(matchId),
      onError: (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(loc('searching_error'))),
        );
      },
    );
    if (code == null || !mounted) return;
    await FriendService.instance.sendChallenge(toUid: friend.uid, roomCode: code);
    widget.onHostRoomCreated?.call(code);
  }

  Future<void> _acceptChallenge(ChallengeInvite invite) async {
    await FriendService.instance.dismissChallenge(invite.id);
    final matchId = await MatchmakingService.instance.joinPrivateRoom(invite.roomCode);
    if (!mounted) return;
    if (matchId != null) {
      widget.onJoinMatch?.call(matchId);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc('private_room_join_error'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        LocalizationService.instance,
        FriendService.instance,
        ProfileService.instance,
      ]),
      builder: (context, _) {
        final service = FriendService.instance;
        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GameTitleText(loc('friends_title'), fontSize: 24),
                          Text(
                            loc('friends_subtitle'),
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: AppColors.gold),
                      onPressed: service.loading ? null : service.refreshAll,
                    ),
                  ],
                ),
              ),
              GameSegmentedTabs(
                tabs: [loc('friends_tab_list'), loc('friends_tab_leaderboard')],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildFriendsTab(service),
                    _buildLeaderboardTab(service),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFriendsTab(FriendService service) {
    final myCode = ProfileService.instance.friendCode;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      children: [
        GamePanel(
          accentColor: AppColors.gold,
          child: Row(
            children: [
              const Icon(Icons.qr_code_2, color: AppColors.gold, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loc('profile_friend_code'),
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    Text(
                      myCode,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: AppColors.goldSoft,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy, color: AppColors.gold),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: myCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(loc('profile_code_copied')),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        GamePanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                loc('friends_add_title'),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        hintText: loc('friends_code_hint'),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Game3DButton(
                    label: loc('friends_send_request'),
                    variant: GameButtonVariant.gold,
                    height: 44,
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onPressed: _sending ? null : _sendRequest,
                  ),
                ],
              ),
            ],
          ),
        ),

        if (service.incomingChallenges.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            loc('friends_challenges').toUpperCase(),
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 11,
              color: AppColors.emerald,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          ...service.incomingChallenges.map((c) => GamePanel(
                margin: const EdgeInsets.only(bottom: 8),
                accentColor: AppColors.emerald,
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Text(c.fromAvatar, style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.fromName, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${loc('private_room_button')} · ${c.roomCode}',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Game3DButton(
                      label: loc('friends_accept'),
                      variant: GameButtonVariant.emerald,
                      height: 36,
                      fontSize: 11.5,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      onPressed: () => _acceptChallenge(c),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
                      onPressed: () => service.dismissChallenge(c.id),
                    ),
                  ],
                ),
              )),
        ],

        if (service.incomingRequests.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            loc('friends_incoming').toUpperCase(),
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 11,
              color: AppColors.goldSoft,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          ...service.incomingRequests.map((req) => GamePanel(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Text(req.fromAvatar, style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(req.fromName, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${req.fromElo} ${loc('elo')}',
                              style: const TextStyle(fontSize: 11, color: AppColors.goldSoft)),
                        ],
                      ),
                    ),
                    Game3DButton(
                      label: loc('friends_accept'),
                      variant: GameButtonVariant.emerald,
                      height: 34,
                      fontSize: 11,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      onPressed: () => service.acceptRequest(req),
                    ),
                    const SizedBox(width: 6),
                    Game3DButton(
                      label: loc('friends_reject'),
                      variant: GameButtonVariant.slate,
                      height: 34,
                      fontSize: 11,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      onPressed: () => service.rejectRequest(req),
                    ),
                  ],
                ),
              )),
        ],

        const SizedBox(height: 16),
        if (service.friends.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            child: Column(
              children: [
                const Icon(Icons.people_outline, size: 48, color: AppColors.textMuted),
                const SizedBox(height: 10),
                Text(
                  loc('friends_empty'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
          )
        else
          ...service.friends.map((f) => GamePanel(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.surfaceHigh,
                      child: Text(f.avatar, style: const TextStyle(fontSize: 20)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(f.name, style: const TextStyle(fontWeight: FontWeight.w900)),
                          Text(
                            '${f.elo} ${loc('elo')} · ${loc(EloService.rankTitleKey(f.elo))}',
                            style: const TextStyle(fontSize: 11, color: AppColors.goldSoft),
                          ),
                        ],
                      ),
                    ),
                    Game3DButton(
                      label: loc('friends_challenge_btn'),
                      variant: GameButtonVariant.arcane,
                      height: 34,
                      fontSize: 11,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      onPressed: () => _challengeFriend(f),
                    ),
                    IconButton(
                      icon: const Icon(Icons.person_remove_outlined, size: 18, color: AppColors.textMuted),
                      onPressed: () => service.removeFriend(f.uid),
                    ),
                  ],
                ),
              )),
      ],
    );
  }

  Widget _buildLeaderboardTab(FriendService service) {
    if (service.loading && service.leaderboard.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    }
    if (service.leaderboard.isEmpty) {
      return Center(
        child: Text(
          loc('friends_leaderboard_empty'),
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      itemCount: service.leaderboard.length,
      itemBuilder: (context, index) {
        final entry = service.leaderboard[index];
        final rank = index + 1;
        final medalColor = rank == 1
            ? AppColors.gold
            : (rank == 2
                ? const Color(0xFFCBD5E1)
                : (rank == 3 ? const Color(0xFFD97706) : AppColors.textMuted));

        return GamePanel(
          margin: const EdgeInsets.only(bottom: 8),
          accentColor: rank <= 3 ? medalColor : null,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  '#$rank',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: rank <= 3 ? 17 : 13,
                    color: medalColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(entry.avatar, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                    Text(
                      loc(EloService.rankTitleKey(entry.elo)),
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              GameHudPill(
                icon: Icons.emoji_events,
                accent: medalColor,
                value: '${entry.elo}',
              ),
            ],
          ),
        );
      },
    );
  }
}
