import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/localization_service.dart';
import '../models/auth_service.dart';
import '../models/cloud_sync_service.dart';
import '../models/cosmetic_service.dart';
import '../models/profile_service.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameController;
  late String _selectedAvatar;

  @override
  void initState() {
    super.initState();
    final profile = ProfileService.instance;
    _nameController = TextEditingController(text: profile.name);
    _selectedAvatar = profile.avatar;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    ProfileService.instance.setName(_nameController.text);
    ProfileService.instance.setAvatar(_selectedAvatar);
    CloudSyncService.instance.saveNow();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(loc('saved')), duration: const Duration(seconds: 1)),
    );
    Navigator.of(context).pop();
  }

  void _openAuthDialog({required bool isLink}) {
    showDialog(
      context: context,
      builder: (_) => _EmailAuthDialog(isLink: isLink),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        LocalizationService.instance,
        ProfileService.instance,
        CosmeticService.instance,
        AuthService.instance,
      ]),
      builder: (context, _) {
        final profile = ProfileService.instance;
        final frame = CosmeticService.instance.activeFrame;
        final isAnon = AuthService.instance.isAnonymous;

        return Scaffold(
          appBar: AppBar(title: Text(loc('profile_title'))),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: frame.gradientColors),
                  ),
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.surface,
                    child: Text(_selectedAvatar, style: const TextStyle(fontSize: 44)),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.emoji_events, size: 18, color: AppColors.gold),
                    const SizedBox(width: 6),
                    Text(
                      '${profile.elo} ${loc('elo')} · ${profile.eloRankTitle}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.goldSoft,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatItem(label: loc('profile_wins'), value: '${profile.wins}', color: AppColors.emerald),
                        _StatItem(label: loc('profile_draws'), value: '${profile.draws}', color: AppColors.cyan),
                        _StatItem(label: loc('profile_losses'), value: '${profile.losses}', color: AppColors.crimson),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    title: Text(loc('profile_friend_code'), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    subtitle: Text(
                      profile.friendCode,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: AppColors.gold,
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy, color: AppColors.gold),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: profile.friendCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(loc('profile_code_copied')),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _nameController,
                  maxLength: 16,
                  decoration: InputDecoration(labelText: loc('profile_name')),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    loc('profile_change_avatar'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: kAvailableAvatars.map((emoji) {
                    final isSel = emoji == _selectedAvatar;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedAvatar = emoji),
                      child: Container(
                        width: 50,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSel
                              ? AppColors.gold.withValues(alpha: 0.22)
                              : AppColors.surface,
                          border: Border.all(
                            color: isSel ? AppColors.gold : AppColors.border,
                            width: isSel ? 2 : 1,
                          ),
                        ),
                        child: Text(emoji, style: const TextStyle(fontSize: 22)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(onPressed: _save, child: Text(loc('save'))),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc('account_section'),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isAnon ? loc('account_anonymous_hint') : loc('account_linked_hint'),
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (isAnon) ...[
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => _openAuthDialog(isLink: true),
                                  child: Text(loc('account_link_button')),
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _openAuthDialog(isLink: false),
                                child: Text(loc('account_login_button')),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatItem({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _EmailAuthDialog extends StatefulWidget {
  final bool isLink;
  const _EmailAuthDialog({required this.isLink});

  @override
  State<_EmailAuthDialog> createState() => _EmailAuthDialogState();
}

class _EmailAuthDialogState extends State<_EmailAuthDialog> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final err = widget.isLink
        ? await AuthService.instance.linkEmailPassword(email, pass)
        : await AuthService.instance.signInWithEmailPassword(email, pass);

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }

    if (!widget.isLink) {
      await CloudSyncService.instance.reloadForCurrentUser();
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(loc('account_success'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isLink ? loc('account_link_button') : loc('account_login_button')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(labelText: loc('account_email')),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _passCtrl,
            obscureText: true,
            decoration: InputDecoration(labelText: loc('account_password')),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: AppColors.crimson, fontSize: 12)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(loc('close')),
        ),
        ElevatedButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(loc('save')),
        ),
      ],
    );
  }
}
