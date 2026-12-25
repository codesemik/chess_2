import 'package:flutter/material.dart';
import '../l10n/localization_service.dart';
import '../models/settings_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([LocalizationService.instance, SettingsService.instance]),
      builder: (context, _) {
        final settings = SettingsService.instance;
        return Scaffold(
          appBar: AppBar(title: Text(loc('settings_title'))),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SectionHeader(title: loc('settings_language')),
              Card(
                child: RadioGroup<AppLanguage>(
                  groupValue: LocalizationService.instance.language,
                  onChanged: (value) {
                    if (value != null) LocalizationService.instance.setLanguage(value);
                  },
                  child: Column(
                    children: AppLanguage.values.map((lang) {
                      return RadioListTile<AppLanguage>(
                        value: lang,
                        title: Row(
                          children: [
                            Text(lang.flag, style: const TextStyle(fontSize: 18)),
                            const SizedBox(width: 10),
                            Text(lang.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _SectionHeader(title: loc('settings_sound')),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.music_note, color: AppColors.gold),
                      title: Text(loc('settings_music')),
                      value: settings.musicEnabled,
                      onChanged: settings.toggleMusic,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          const Icon(Icons.volume_down, size: 18),
                          Expanded(
                            child: Slider(
                              value: settings.musicVolume,
                              onChanged: settings.musicEnabled ? settings.setMusicVolume : null,
                            ),
                          ),
                          const Icon(Icons.volume_up, size: 18),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.graphic_eq, color: AppColors.gold),
                      title: Text(loc('settings_sfx')),
                      value: settings.sfxEnabled,
                      onChanged: settings.toggleSfx,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.volume_down, size: 18),
                          Expanded(
                            child: Slider(
                              value: settings.sfxVolume,
                              onChanged: settings.sfxEnabled ? settings.setSfxVolume : null,
                            ),
                          ),
                          const Icon(Icons.volume_up, size: 18),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppColors.gold,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}
