import 'package:flutter/services.dart';
import 'settings_service.dart';

/// Hamle, yeme, şah ve özel yeteneklerde ses/titreşim geri bildirimi verir.
/// [SettingsService.sfxEnabled] ayarına saygı duyar; platform bağımsızdır.
class SoundService {
  SoundService._internal();
  static final SoundService instance = SoundService._internal();

  void playMove() {
    if (!SettingsService.instance.sfxEnabled) return;
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.selectionClick();
  }

  void playCapture() {
    if (!SettingsService.instance.sfxEnabled) return;
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.mediumImpact();
  }

  void playCheck() {
    if (!SettingsService.instance.sfxEnabled) return;
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
  }

  void playVictory() {
    if (!SettingsService.instance.sfxEnabled) return;
    HapticFeedback.heavyImpact();
  }
}
