import 'package:flutter/foundation.dart';

enum AppLanguage { tr, en }

extension AppLanguageMeta on AppLanguage {
  String get flag {
    switch (this) {
      case AppLanguage.tr:
        return '🇹🇷';
      case AppLanguage.en:
        return '🇬🇧';
    }
  }

  String get label {
    switch (this) {
      case AppLanguage.tr:
        return 'Türkçe';
      case AppLanguage.en:
        return 'English';
    }
  }
}

class LocalizationService extends ChangeNotifier {
  LocalizationService._internal();
  static final LocalizationService instance = LocalizationService._internal();

  AppLanguage _language = AppLanguage.tr;
  AppLanguage get language => _language;

  void setLanguage(AppLanguage lang) {
    if (_language == lang) return;
    _language = lang;
    notifyListeners();
  }

  void restoreLanguageCode(String code) {
    for (final lang in AppLanguage.values) {
      if (lang.name == code) {
        _language = lang;
        return;
      }
    }
  }

  String t(String key) {
    return _strings[_language]?[key] ?? _strings[AppLanguage.en]?[key] ?? key;
  }

  static final Map<AppLanguage, Map<String, String>> _strings = {
    AppLanguage.tr: {
      // Genel
      'app_title': 'CHESS 2',
      'close': 'Kapat',
      'save': 'Kaydet',
      'saved': 'Kaydedildi!',
      'cancel': 'İptal',
      'gold': 'Altın',
      'elo': 'ELO',

      // Alt navigasyon (5 sekme — en solda PvE Eğlence)
      'nav_pve': 'Eğlence',
      'nav_store': 'Mağaza',
      'nav_play': 'Oyun',
      'nav_cards': 'Kartlarım',
      'nav_friends': 'Arkadaşlar',

      // Roller
      'role_pawn': 'Piyon',
      'role_rook': 'Kale',
      'role_knight': 'At',
      'role_bishop': 'Fil',
      'role_queen': 'Vezir',
      'role_king': 'Şah',

      // ELO unvanları
      'elo_rank_novice': 'Acemi',
      'elo_rank_strategist': 'Stratejist',
      'elo_rank_master': 'Usta',
      'elo_rank_grandmaster': 'Büyükusta',
      'elo_rank_legend': 'Efsane',

      // Lobi & Maç
      'lobby_subtitle': '8×8 Gerçek Satranç • Özel Yetenekler • ELO Arena',
      'battle_button': 'ELO MAÇI',
      'private_room_button': 'Özel Oda (1v1)',
      'private_room_create': 'Oda Oluştur',
      'private_room_join': 'Odaya Katıl',
      'private_room_code_label': 'Oda Kodu (6 hane)',
      'private_room_waiting': 'Arkadaşın bekleniyor...',
      'private_room_share_hint': 'Bu kodu arkadaşına gönder:',
      'private_room_copied': 'Oda kodu kopyalandı!',
      'private_room_join_error': 'Oda bulunamadı veya dolu',
      'searching_opponent': 'ELO Rakip Aranıyor...',
      'searching_waiting_hint': 'Yakın ELO\'lu rakip bekleniyor; süre uzadıkça aralık genişler.',
      'searching_error': 'Bağlantı veya eşleşme hatası oluştu, tekrar dene',
      'cancel_search': 'Aramayı İptal Et',
      'return_to_lobby': 'Lobiye Dön',
      'opponent_label': 'Rakip',
      'your_turn': 'Senin Sıran',
      'opponent_turn': 'Rakibin Sırası',
      'turn_white': 'Sıra: Beyaz',
      'turn_black': 'Sıra: Siyah',
      'check': 'ŞAH!',
      'game_over': 'Oyun Bitti',
      'match_you_won': 'Şah Mat — Kazandın!',
      'match_you_lost': 'Şah Mat — Kaybettin',
      'match_draw': 'Beraberlik!',
      'match_draw_stalemate': 'Pat — Beraberlik!',
      'match_draw_insufficient': 'Yetersiz Materyal — Beraberlik',
      'match_draw_fifty': '50 Hamle Kuralı — Beraberlik',
      'match_draw_repetition': '3 Kez Tekrar — Beraberlik',
      'match_opponent_resigned': 'Rakip pes etti, kazandın!',
      'match_you_resigned': 'Pes ettin',
      'match_won_by_disconnect': 'Rakibin bağlantısı koptu, kazandın!',
      'match_lost_by_disconnect': 'Bağlantı koptuğu için kaybettin',
      'resign_button': 'Pes Et',
      'resign_confirm_title': 'Pes etmek istiyor musun?',
      'resign_confirm_body': 'Pes edersen rakip kazanır ve dereceli maçta ELO kaybedersin.',
      'leave_match_title': 'Maçtan Çıkmak İstiyor musun?',
      'leave_match_body': 'Maç devam ediyor. Çıkarsan pes etmiş sayılırsın.',
      'opponent_away_hint': 'Rakibin bir süredir yanıt vermiyor.',
      'claim_victory_button': 'Zaferi İlan Et',
      'resume_match_title': 'Devam eden bir maçın var',
      'resume_match_button': 'Maça Dön',
      'promotion_title': 'Terfi Taşı Seç',
      'moves_label': 'Hamleler',
      'rewind_button': 'Geri Sar',
      'ability_used': 'Kullanıldı',
      'piece_info_close': 'Kapat',

      // Profil & Hesap
      'profile_title': 'Profilim',
      'profile_name': 'Oyuncu Adı',
      'profile_change_avatar': 'Avatar Seç',
      'profile_default_name': 'Oyuncu',
      'profile_stats': 'Maç İstatistikleri',
      'profile_wins': 'Galibiyet',
      'profile_draws': 'Beraberlik',
      'profile_losses': 'Mağlubiyet',
      'profile_friend_code': 'Arkadaşlık Kodun',
      'profile_code_copied': 'Oyuncu kodu kopyalandı!',
      'account_section': 'Hesap Güvenliği',
      'account_anonymous_hint': 'Şu an misafir hesaptasın. İlerlemeni korumak için e-posta bağlayabilirsin.',
      'account_linked_hint': 'Hesabın e-posta ile korunuyor.',
      'account_link_button': 'E-posta Bağla',
      'account_login_button': 'Başka Hesaba Gir',
      'account_email': 'E-posta',
      'account_password': 'Şifre',
      'account_success': 'Hesap işlemi başarılı!',

      // Ayarlar
      'settings_title': 'Ayarlar',
      'settings_sound': 'Ses & Titreşim',
      'settings_music': 'Müzik',
      'settings_sfx': 'Efekt Sesleri & Titreşim',
      'settings_language': 'Dil',

      // Mağaza (Kartlar + Kozmetik)
      'store_title': 'Mağaza',
      'store_subtitle': 'Yeni varyasyon kartları ve arena kozmetikleri',
      'store_tab_cards': 'Kartlar',
      'store_tab_cosmetics': 'Kozmetik',
      'owned': 'Sahipsin',
      'equipped': 'Seçili',
      'equip': 'Kullan',
      'not_enough_gold': 'Yeterli altının yok!',
      'purchased': 'satın alındı!',
      'cosmetic_boards_title': 'Arena Tahta Temaları',
      'cosmetic_frames_title': 'Profil Çerçeveleri',
      'theme_obsidian': 'Obsidyen Tapınak',
      'theme_walnut': 'Kraliyet Cevizi',
      'theme_frost': 'Buz Kalesi',
      'theme_lava': 'Lav Arenası',
      'frame_steel': 'Çelik Çerçeve',
      'frame_arcane': 'Gizemli Aura',
      'frame_royal_gold': 'Kraliyet Altını',
      'frame_mythic_flame': 'Mitik Alev',

      // Kartlarım & 8x8 Diziliş
      'cards_title': 'Kartlarım',
      'cards_subtitle': 'Adil 1-HP satranç kartların ve 8×8 ordun',
      'tab_collection': 'Koleksiyon',
      'tab_formation': '8×8 Diziliş',
      'test_lab_entry': 'Test Odası',
      'formation_title': '8×8 Ordunu Kur',
      'formation_subtitle': 'Her kareye o role uygun açılmış varyasyon kartını yerleştirebilirsin',
      'formation_back_rank': 'Arka Sıra (1. Yatay)',
      'formation_pawns': 'Piyon Hattı (2. Yatay)',
      'formation_reset_classic': 'Klasiğe Sıfırla',
      'formation_special_cap_title': 'Özel Kart Limiti',
      'formation_special_cap_hint': 'Dengeli ve anlaşılır satranç için orduda en fazla 3 özel kart bulunabilir.',
      'formation_special_cap_reached': 'En fazla 3 özel kart seçebilirsin! Önce başka bir özel kartı klasiğe çevir.',
      'formation_locked_hint': 'Tüm taşlar tek candır (seviye farkı yoktur) ve orduda en fazla 3 özel kart yer alabilir.',
      'tag_classic': 'KLASİK',
      'tag_special_ready': 'ÖZEL HAZIR',
      'tag_special_spent': '1x KULLANILDI',
      'tag_special_short': 'ÖZEL',
      'ability_spent_hint': 'Özel hak kullanıldı — normal taş gibi oynar',
      'inspect_piece_hint': 'Herhangi bir taşa (rakip dahil) dokunarak özelliğini gör',
      'active_specials_chip': 'Özel Kartlar',
      'active_specials_title': 'Bu Maçtaki Özel Kartlar',
      'team_white_specials': 'Beyaz Özel Kartları',
      'team_black_specials': 'Siyah Özel Kartları',
      'test_lab_title': '8×8 Kart Test Odası',
      'test_reset': 'Senaryoyu Sıfırla',
      'test_lab_hint': 'Her kartın 8×8 tahtadaki yeteneğini sıra kısıtı olmadan dene. Bilgi için taşa uzun bas.',

      // Arkadaşlar & ELO Liderlik
      'friends_title': 'Arkadaşlar',
      'friends_subtitle': 'Oyuncu koduyla arkadaş ekle, 1v1 davet et ve ELO sıralamasına bak',
      'friends_tab_list': 'Arkadaşlarım',
      'friends_tab_leaderboard': 'ELO Sıralama',
      'friends_add_title': 'Arkadaş Ekle',
      'friends_code_hint': 'Oyuncu kodu (ör. C2-7K4M9P)',
      'friends_send_request': 'İstek Gönder',
      'friends_request_sent': 'Arkadaşlık isteği gönderildi!',
      'friends_incoming': 'Gelen İstekler',
      'friends_challenges': 'Maç Davetleri',
      'friends_challenge_btn': '1v1 Davet',
      'friends_accept': 'Kabul',
      'friends_reject': 'Reddet',
      'friends_empty': 'Henüz arkadaşın yok. Yukarıdan oyuncu koduyla ekle veya kendi kodunu paylaş!',
      'friends_leaderboard_empty': 'Sıralama yükleniyor veya çevrimdışısın.',
      'friends_offline_error': 'Çevrimdışı modda arkadaş işlemi yapılamaz',
      'friends_invalid_code': 'Geçerli bir oyuncu kodu gir',
      'friends_cant_add_self': 'Kendini arkadaş olarak ekleyemezsin',
      'friends_not_found': 'Bu koda sahip oyuncu bulunamadı',
      'friends_already': 'Bu oyuncu zaten arkadaş listende',

      // PvE Eğlence Modları & Mini Oyunlar
      'pve_title': 'Eğlence & PvE',
      'pve_subtitle': 'Yapay zekaya karşı oyna, bulmaca çöz ve mini oyunları dene',
      'pve_ai_title': 'Yapay Zeka Arenası',
      'pve_ai_desc': '8×8 diziliminle 3 farklı zorluktaki satranç botuna karşı maç yap (+Altın)',
      'pve_diff_easy': 'Kolay',
      'pve_diff_medium': 'Orta',
      'pve_diff_hard': 'Zor',
      'pve_puzzle_title': 'Taktik Bulmacalar',
      'pve_puzzle_desc': 'Tek hamlede mat ve özel yetenek bulmacalarını çöz (+40 Altın)',
      'pve_pawn_race_title': 'Piyon Yarışı (Mini Oyun)',
      'pve_pawn_race_desc': '8 Piyon + Şah vs AI! İlk terfi eden veya mat yapan anında kazanır',
      'pve_chaos_title': 'Kaos Satrancı (Mini Oyun)',
      'pve_chaos_desc': 'Her iki tarafın 16 taşına da rastgele özel yetenekli kartlar dağıtılır!',
      'pve_play': 'Oyna',
      'pve_puzzle_solved': 'Doğru Hamle! +40 Altın',
      'pve_puzzle_wrong': 'Yanlış hamle, tekrar dene!',
      'pve_puzzle_next': 'Sonraki Bulmaca',
      'pve_ai_thinking': 'Bot düşünüyor...',
      'pve_pawn_race_win': 'Piyon terfi etti — Piyon Yarışını Kazandın! (+45 Altın)',
      'pve_pawn_race_lose': 'Bot önce terfi etti — Kaybettin!',

      // Nadirlikler
      'rarity_common': 'Sıradan',
      'rarity_rare': 'Nadir',
      'rarity_epic': 'Destansı',
      'rarity_legendary': 'Efsanevi',
      'rarity_mythic': 'Mitik',

      // Hareket stilleri
      'move_king_style': 'Her yöne 1 kare hareket eder (Rok yapabilir)',
      'move_queen_style': 'Düz ve çapraz sınırsız hareket eder',
      'move_pawn_style': 'İleri gider, çapraz yer (Geçerken alma & Terfi)',
      'move_knight_style': 'L şeklinde sıçrar, taşların üzerinden atlar',
      'move_bishop_style': 'Çapraz sınırsız hareket eder',
      'move_rook_style': 'Düz sınırsız hareket eder (Rok yapabilir)',

      // Kategori başlıkları
      'tier_pawn': 'Piyon Varyasyonları',
      'tier_knight': 'At Varyasyonları',
      'tier_bishop': 'Fil Varyasyonları',
      'tier_rook': 'Kale Varyasyonları',
      'tier_queen': 'Vezir Varyasyonları',
      'tier_king': 'Şah Varyasyonları',

      // 24 Taş ismi
      'piece_pawn': 'Piyon',
      'piece_knight_basic': 'At',
      'piece_bishop_basic': 'Fil',
      'piece_rook_basic': 'Kale',
      'piece_queen': 'Vezir',
      'piece_king': 'Şah',
      'piece_goblin': 'Goblin',
      'piece_sipahi': 'Sipahi',
      'piece_maden_muhafizi': 'Maden Muhafızı',
      'piece_golge_piyonu': 'Gölge Piyonu',
      'piece_pegasus': 'Pegasus',
      'piece_kabus': 'Kabus',
      'piece_skele_archer': 'Okçu İskelet',
      'piece_buyucu': 'Büyücü',
      'piece_saman': 'Şaman',
      'piece_golem': 'Kaya Golem',
      'piece_mancinik': 'Mancınık Kulesi',
      'piece_barikat': 'Barikat Kalesi',
      'piece_dark_enchantress': 'Kara Büyücü',
      'piece_ejderha_kralice': 'Ejderha Kraliçe',
      'piece_zaman_lordu': 'Zaman Lordu',
      'piece_armored_king': 'Zırhlı Şah',
      'piece_savasci_kral': 'Savaşçı Kral',
      'piece_necromancer_sah': 'Ölüçağıran Şah',

      // 18 Dengeli Özel Yetenek Açıklaması (çoğu maçta 1 kez, tek cümle)
      'ability_goblin_leap': 'Sinsice Sıçrama (1x): Maçta 1 kez At gibi (L) sıçrayabilir (Şah hariç)',
      'ability_cavalry_rush': 'Süvari Hücumu (1x): İlk hamlesinde 3 kare ileri atlayabilir',
      'ability_stone_skin': 'Taş Deri (1x): Maçta 1 kez ilk yenilme girişimini engeller',
      'ability_blind_spot': 'Kör Nokta (1x): Maçta 1 kez 2 kare çapraz ileri atlayıp taş yer (Şah hariç)',
      'ability_wind_glide': 'Rüzgar Kalkanı (1x): Taş yediğinde komşu dost piyonlara 1 tur kalkan verir',
      'ability_fear_aura': 'Korku Halesi (1x): Taş yediğinde komşu rakip piyon/at/fili 1 tur dondurur',
      'ability_crossbow_snipe': 'Çapraz Atış (1x): Yerinden kalkmadan 2 kare çaprazdaki düşmanı vurur (Şah hariç)',
      'ability_mirror_reflection': 'Ayna Yansıması (1x): Maçta 1 kez dik/yatay 1 kare boş kareye kayarak renk değiştirir',
      'ability_spirit_path': 'Ruh Yolu (1x): Ölü dost piyon varsa maçta 1 kez çaprazda 90° yön kırar',
      'ability_quake_push': 'Sarsıntı İtişi (1x): Maçta 1 kez önündeki rakip şah-dışı taşı 1 kare geri iter',
      'ability_catapult_strike': 'Ağır Mancınık (1x): Düz en fazla 2 kare gider; maçta 1 kez 3 kare uzaktan vurur',
      'ability_barricade': 'Ağır Taş (Pasif): Bitişiğindeki dost taşlar rakip at sıçramalarından korunur',
      'ability_shadow_swap': 'Gölge Takası (1x): Maçta 1 kez en fazla 2 kare mesafedeki dost taşla yer değiştirir',
      'ability_flame_line': 'Alev Hattı (1x): Taş yediğinde arkasındaki boş kareyi 1 tur ateşe verir',
      'ability_time_step': 'Zaman Adımı (1x): Maçta 1 kez At gibi (L) sıçrayabilir (Şah hariç)',
      'ability_royal_guard': 'Kraliyet Siperi (1x): Şah altındayken 2 kare güvenli boş kareye sıçrar',
      'ability_last_stand': 'Son Direniş (1x): Şah altındayken bitişik (1 kare) tehdidi yerinden yok eder',
      'ability_soul_summon': 'Ruh Çağırma (1x): Piyon kalmadıysa boş bitişik kareye iskelet piyon çağırır',
    },
    AppLanguage.en: {
      // General
      'app_title': 'CHESS 2',
      'close': 'Close',
      'save': 'Save',
      'saved': 'Saved!',
      'cancel': 'Cancel',
      'gold': 'Gold',
      'elo': 'ELO',

      // Bottom navigation
      'nav_pve': 'Fun & PvE',
      'nav_store': 'Store',
      'nav_play': 'Play',
      'nav_cards': 'Cards',
      'nav_friends': 'Friends',

      // Roles
      'role_pawn': 'Pawn',
      'role_rook': 'Rook',
      'role_knight': 'Knight',
      'role_bishop': 'Bishop',
      'role_queen': 'Queen',
      'role_king': 'King',

      // ELO titles
      'elo_rank_novice': 'Novice',
      'elo_rank_strategist': 'Strategist',
      'elo_rank_master': 'Master',
      'elo_rank_grandmaster': 'Grandmaster',
      'elo_rank_legend': 'Legend',

      // Lobby & Match
      'lobby_subtitle': '8×8 Real Chess • Special Abilities • ELO Arena',
      'battle_button': 'ELO MATCH',
      'private_room_button': 'Private Room (1v1)',
      'private_room_create': 'Create Room',
      'private_room_join': 'Join Room',
      'private_room_code_label': 'Room Code (6 chars)',
      'private_room_waiting': 'Waiting for friend...',
      'private_room_share_hint': 'Share this code with your friend:',
      'private_room_copied': 'Room code copied!',
      'private_room_join_error': 'Room not found or already full',
      'searching_opponent': 'Searching ELO Opponent...',
      'searching_waiting_hint': 'Looking for similar ELO; range widens automatically while waiting.',
      'searching_error': 'Connection or matchmaking error, please try again',
      'cancel_search': 'Cancel Search',
      'return_to_lobby': 'Return to Lobby',
      'opponent_label': 'Opponent',
      'your_turn': 'Your Turn',
      'opponent_turn': "Opponent's Turn",
      'turn_white': "White's Turn",
      'turn_black': "Black's Turn",
      'check': 'CHECK!',
      'game_over': 'Game Over',
      'match_you_won': 'Checkmate — You Won!',
      'match_you_lost': 'Checkmate — You Lost',
      'match_draw': 'Draw!',
      'match_draw_stalemate': 'Stalemate — Draw!',
      'match_draw_insufficient': 'Insufficient Material — Draw',
      'match_draw_fifty': '50-Move Rule — Draw',
      'match_draw_repetition': 'Threefold Repetition — Draw',
      'match_opponent_resigned': 'Opponent resigned — You Won!',
      'match_you_resigned': 'You resigned',
      'match_won_by_disconnect': 'Opponent disconnected — You Won!',
      'match_lost_by_disconnect': 'Lost due to disconnection',
      'resign_button': 'Resign',
      'resign_confirm_title': 'Resign match?',
      'resign_confirm_body': 'Your opponent wins and you lose ELO in rated matches.',
      'leave_match_title': 'Leave Match?',
      'leave_match_body': 'The match is still active. Leaving counts as resigning.',
      'opponent_away_hint': 'Your opponent appears disconnected.',
      'claim_victory_button': 'Claim Victory',
      'resume_match_title': 'You have an active match',
      'resume_match_button': 'Resume Match',
      'promotion_title': 'Choose Promotion',
      'moves_label': 'Moves',
      'rewind_button': 'Rewind',
      'ability_used': 'Used',
      'piece_info_close': 'Close',

      // Profile & Account
      'profile_title': 'My Profile',
      'profile_name': 'Player Name',
      'profile_change_avatar': 'Choose Avatar',
      'profile_default_name': 'Player',
      'profile_stats': 'Match Statistics',
      'profile_wins': 'Wins',
      'profile_draws': 'Draws',
      'profile_losses': 'Losses',
      'profile_friend_code': 'Your Friend Code',
      'profile_code_copied': 'Friend code copied!',
      'account_section': 'Account Security',
      'account_anonymous_hint': 'Playing as guest. Link an email to keep your progress across devices.',
      'account_linked_hint': 'Your account is protected with email.',
      'account_link_button': 'Link Email',
      'account_login_button': 'Sign In',
      'account_email': 'Email',
      'account_password': 'Password',
      'account_success': 'Account updated!',

      // Settings
      'settings_title': 'Settings',
      'settings_sound': 'Sound & Haptics',
      'settings_music': 'Music',
      'settings_sfx': 'SFX & Haptics',
      'settings_language': 'Language',

      // Store
      'store_title': 'Store',
      'store_subtitle': 'Unlock tactical variations and arena cosmetics',
      'store_tab_cards': 'Cards',
      'store_tab_cosmetics': 'Cosmetics',
      'owned': 'Owned',
      'equipped': 'Equipped',
      'equip': 'Equip',
      'not_enough_gold': 'Not enough gold!',
      'purchased': 'purchased!',
      'cosmetic_boards_title': 'Arena Board Themes',
      'cosmetic_frames_title': 'Profile Frames',
      'theme_obsidian': 'Obsidian Temple',
      'theme_walnut': 'Royal Walnut',
      'theme_frost': 'Frost Citadel',
      'theme_lava': 'Lava Arena',
      'frame_steel': 'Steel Frame',
      'frame_arcane': 'Arcane Aura',
      'frame_royal_gold': 'Royal Gold',
      'frame_mythic_flame': 'Mythic Flame',

      // My Cards & 8x8 Formation
      'cards_title': 'My Cards',
      'cards_subtitle': 'Fair 1-HP tactical cards and your 8×8 army',
      'tab_collection': 'Collection',
      'tab_formation': '8×8 Formation',
      'test_lab_entry': 'Test Lab',
      'formation_title': 'Build Your 8×8 Army',
      'formation_subtitle': 'Assign unlocked variations to matching chess roles',
      'formation_back_rank': 'Back Rank (Rank 1)',
      'formation_pawns': 'Pawn Line (Rank 2)',
      'formation_reset_classic': 'Reset Classic',
      'formation_special_cap_title': 'Special Card Cap',
      'formation_special_cap_hint': 'Up to 3 special cards per 16-piece army for fair, readable chess.',
      'formation_special_cap_reached': 'You can equip at most 3 special cards! Swap another special back to classic first.',
      'formation_locked_hint': 'Every piece has 1 HP (no levels) and armies are capped at 3 special cards.',
      'tag_classic': 'CLASSIC',
      'tag_special_ready': 'SPECIAL READY',
      'tag_special_spent': '1x USED',
      'tag_special_short': 'SPECIAL',
      'ability_spent_hint': 'Special used — plays as a standard piece',
      'inspect_piece_hint': 'Tap any piece (including opponent\'s) to inspect its ability',
      'active_specials_chip': 'Specials',
      'active_specials_title': 'Special Cards in This Match',
      'team_white_specials': 'White Special Cards',
      'team_black_specials': 'Black Special Cards',
      'test_lab_title': '8×8 Card Test Lab',
      'test_reset': 'Reset Scenario',
      'test_lab_hint': 'Try any card ability freely on the 8×8 board. Long-press a piece for info.',

      // Friends & ELO Leaderboard
      'friends_title': 'Friends',
      'friends_subtitle': 'Add friends by code, challenge to 1v1, and climb ELO rankings',
      'friends_tab_list': 'Friends',
      'friends_tab_leaderboard': 'ELO Rankings',
      'friends_add_title': 'Add Friend',
      'friends_code_hint': 'Player code (e.g. C2-7K4M9P)',
      'friends_send_request': 'Send Request',
      'friends_request_sent': 'Friend request sent!',
      'friends_incoming': 'Incoming Requests',
      'friends_challenges': 'Match Challenges',
      'friends_challenge_btn': 'Challenge 1v1',
      'friends_accept': 'Accept',
      'friends_reject': 'Decline',
      'friends_empty': 'No friends yet. Add someone by code or share yours!',
      'friends_leaderboard_empty': 'Loading rankings or offline.',
      'friends_offline_error': 'Cannot use friends while offline',
      'friends_invalid_code': 'Enter a valid player code',
      'friends_cant_add_self': 'You cannot add yourself',
      'friends_not_found': 'No player found with that code',
      'friends_already': 'Already in your friends list',

      // PvE Fun Modes & Mini Games
      'pve_title': 'Fun & PvE',
      'pve_subtitle': 'Battle AI bots, solve tactical puzzles, and play mini-games',
      'pve_ai_title': 'AI Arena',
      'pve_ai_desc': 'Play your 8×8 formation against 3 AI difficulty levels (+Gold)',
      'pve_diff_easy': 'Easy',
      'pve_diff_medium': 'Medium',
      'pve_diff_hard': 'Hard',
      'pve_puzzle_title': 'Tactical Puzzles',
      'pve_puzzle_desc': 'Solve mate-in-1 and special ability puzzles (+40 Gold)',
      'pve_pawn_race_title': 'Pawn Race (Mini-Game)',
      'pve_pawn_race_desc': '8 Pawns + King vs AI! First to promote or checkmate wins',
      'pve_chaos_title': 'Chaos Chess (Mini-Game)',
      'pve_chaos_desc': 'Random special variations assigned to all 16 pieces on both sides!',
      'pve_play': 'Play',
      'pve_puzzle_solved': 'Correct Move! +40 Gold',
      'pve_puzzle_wrong': 'Wrong move, try again!',
      'pve_puzzle_next': 'Next Puzzle',
      'pve_ai_thinking': 'Bot is thinking...',
      'pve_pawn_race_win': 'Pawn promoted — You Won Pawn Race! (+45 Gold)',
      'pve_pawn_race_lose': 'Bot promoted first — You Lost!',

      // Rarities
      'rarity_common': 'Common',
      'rarity_rare': 'Rare',
      'rarity_epic': 'Epic',
      'rarity_legendary': 'Legendary',
      'rarity_mythic': 'Mythic',

      // Move styles
      'move_king_style': 'Moves 1 square any direction (Can castle)',
      'move_queen_style': 'Moves any distance straight or diagonal',
      'move_pawn_style': 'Moves forward, captures diagonally (En Passant & Promotion)',
      'move_knight_style': 'Jumps in an L-shape over pieces',
      'move_bishop_style': 'Moves any distance diagonally',
      'move_rook_style': 'Moves any distance straight (Can castle)',

      // Tiers
      'tier_pawn': 'Pawn Variations',
      'tier_knight': 'Knight Variations',
      'tier_bishop': 'Bishop Variations',
      'tier_rook': 'Rook Variations',
      'tier_queen': 'Queen Variations',
      'tier_king': 'King Variations',

      // 24 Piece names
      'piece_pawn': 'Pawn',
      'piece_knight_basic': 'Knight',
      'piece_bishop_basic': 'Bishop',
      'piece_rook_basic': 'Rook',
      'piece_queen': 'Queen',
      'piece_king': 'King',
      'piece_goblin': 'Goblin',
      'piece_sipahi': 'Cavalryman',
      'piece_maden_muhafizi': 'Mine Guardian',
      'piece_golge_piyonu': 'Shadow Pawn',
      'piece_pegasus': 'Pegasus',
      'piece_kabus': 'Nightmare',
      'piece_skele_archer': 'Skeleton Archer',
      'piece_buyucu': 'Illusionist',
      'piece_saman': 'Shaman',
      'piece_golem': 'Rock Golem',
      'piece_mancinik': 'Catapult Tower',
      'piece_barikat': 'Barricade Rook',
      'piece_dark_enchantress': 'Dark Enchantress',
      'piece_ejderha_kralice': 'Dragon Queen',
      'piece_zaman_lordu': 'Time Lord',
      'piece_armored_king': 'Armored King',
      'piece_savasci_kral': 'Warrior King',
      'piece_necromancer_sah': 'Necromancer King',

      // 18 Balanced Ability descriptions
      'ability_goblin_leap': 'Sneaky Leap (1x): Once per game, jumps in an L-shape (non-King)',
      'ability_cavalry_rush': 'Cavalry Rush (1x): Can leap 3 squares forward on its first move',
      'ability_stone_skin': 'Stone Skin (1x): Blocks the first capture attempt once per game',
      'ability_blind_spot': 'Blind Spot (1x): Once per game, jumps 2 squares diagonally to capture (non-King)',
      'ability_wind_glide': 'Wind Shield (1x): On capture, grants a 1-turn shield to adjacent allied pawns',
      'ability_fear_aura': 'Fear Aura (1x): On capture, freezes adjacent enemy pawns/knights/bishops for 1 turn',
      'ability_crossbow_snipe': 'Crossbow Snipe (1x): Strikes a non-King enemy 2 squares diagonally without moving',
      'ability_mirror_reflection': 'Mirror Reflection (1x): Once per game, shifts 1 square orthogonally to an empty square',
      'ability_spirit_path': 'Spirit Path (1x): Once per game (if an allied pawn died), bends its diagonal 90°',
      'ability_quake_push': 'Quake Push (1x): Once per game, pushes an adjacent enemy non-king piece 1 square back',
      'ability_catapult_strike': 'Heavy Catapult (1x): Slides up to 2 squares straight; once per game snipes 3 squares away',
      'ability_barricade': 'Heavy Stone (Passive): Orthogonally adjacent allies are protected from enemy knights',
      'ability_shadow_swap': 'Shadow Swap (1x): Once per game, swaps with an allied non-king piece within 2 squares',
      'ability_flame_line': 'Flame Line (1x): Once per game on capture, sets the square behind on fire for 1 turn',
      'ability_time_step': 'Time Step (1x): Once per game, leaps in an L-shape like a Knight (non-King)',
      'ability_royal_guard': 'Royal Guard (1x): Once per game while in check, leaps 2 squares to a safe empty square',
      'ability_last_stand': 'Last Stand (1x): Once per game while in check, destroys an adjacent (1-square) attacker',
      'ability_soul_summon': 'Soul Summon (1x): Once per game if no pawns remain, summons a skeleton pawn adjacent',
    },
  };
}

String loc(String key) => LocalizationService.instance.t(key);
