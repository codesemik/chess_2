import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'auth_service.dart';
import 'collection_service.dart';
import 'formation_service.dart';
import 'cosmetic_service.dart';
import 'profile_service.dart';
import 'settings_service.dart';
import '../l10n/localization_service.dart';

/// Oyuncu verisini (altın, kartlar, 8x8 diziliş, kozmetikler, ELO/profil,
/// ayarlar, dil) Firestore'daki `users/{uid}` dokümanıyla senkronize eder.
class CloudSyncService {
  CloudSyncService._internal();
  static final CloudSyncService instance = CloudSyncService._internal();

  Timer? _saveTimer;
  bool _loading = false;
  bool _attached = false;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      FirebaseFirestore.instance.collection('users').doc(AuthService.instance.uid);

  Future<void> loadAndAttach() async {
    if (Firebase.apps.isEmpty || AuthService.instance.uid == null) return;
    _loading = true;
    try {
      final snap = await _userDoc.get();
      if (snap.exists) {
        final data = snap.data();
        if (data != null) {
          _applyRemoteData(data);
        }
      } else {
        await _saveNow();
      }
    } catch (_) {
      // Çevrimdışıysa yerel varsayılanlarla devam edilir.
    }
    _loading = false;

    if (!_attached) {
      _attached = true;
      CollectionService.instance.addListener(_scheduleSave);
      FormationService.instance.addListener(_scheduleSave);
      CosmeticService.instance.addListener(_scheduleSave);
      ProfileService.instance.addListener(_scheduleSave);
      SettingsService.instance.addListener(_scheduleSave);
      LocalizationService.instance.addListener(_scheduleSave);
    }
  }

  /// Hesap değiştirildiğinde (giriş / çıkış) önceki kullanıcının verisini
  /// yeni hesabın üstüne yazmamak için bekleyen kaydı iptal edip buluttan
  /// taze yükler.
  Future<void> reloadForCurrentUser() async {
    _saveTimer?.cancel();
    if (Firebase.apps.isEmpty || AuthService.instance.uid == null) return;
    _loading = true;
    try {
      final snap = await _userDoc.get();
      if (snap.exists && snap.data() != null) {
        _applyRemoteData(snap.data()!);
      } else {
        await _saveNow();
      }
    } catch (_) {}
    _loading = false;
  }

  void _applyRemoteData(Map<String, dynamic> data) {
    final collection = data['collection'];
    if (collection is Map) {
      CollectionService.instance.restoreFromJson(Map<String, dynamic>.from(collection));
    }
    final formation = data['formation'];
    if (formation is Map) {
      FormationService.instance.restoreFromJson(Map<String, dynamic>.from(formation));
    }
    final cosmetics = data['cosmetics'];
    if (cosmetics is Map) {
      CosmeticService.instance.restoreFromJson(Map<String, dynamic>.from(cosmetics));
    }
    final profile = data['profile'];
    if (profile is Map) {
      ProfileService.instance.restoreFromJson(Map<String, dynamic>.from(profile));
    }
    final settings = data['settings'];
    if (settings is Map) {
      SettingsService.instance.restoreFromJson(Map<String, dynamic>.from(settings));
    }
    final lang = data['language'];
    if (lang is String) {
      LocalizationService.instance.restoreLanguageCode(lang);
    }
  }

  void _scheduleSave() {
    if (_loading) return;
    if (Firebase.apps.isEmpty || AuthService.instance.uid == null) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 800), _saveNow);
  }

  Future<void> saveNow() => _saveNow();

  Future<void> _saveNow() async {
    if (Firebase.apps.isEmpty || AuthService.instance.uid == null) return;
    try {
      await _userDoc.set({
        'collection': CollectionService.instance.toJson(),
        'formation': FormationService.instance.toJson(),
        'cosmetics': CosmeticService.instance.toJson(),
        'profile': ProfileService.instance.toJson(),
        'settings': SettingsService.instance.toJson(),
        'language': LocalizationService.instance.language.name,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }
}
