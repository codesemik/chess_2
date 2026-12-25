# Chess 2 — Proje Analiz Raporu

> **Güncel Yol Haritası:** Yeni ürün yönelimi (8×8 gerçek satranç, tek can / seviyesiz sistem, ELO, Arkadaşlık, tam kozmetik yenileme ve son safhada PvE mini oyunlar) için bkz. [YOL_HARITASI.md](YOL_HARITASI.md).

> **İncelenen Proje:** `chess_2` (Flutter + Firebase)  
> **Kapsam:** `lib/` (~7.200 satır), `test/` (~850 satır), `firestore.rules`, `pubspec.yaml`, `.github/workflows/flutter_ci.yml`, `android/`, `web/`, `README.md`

---

## 📊 Genel Bakış

| Alan | Mevcut Durum |
| :--- | :--- |
| **Mimari** | 4 sekmeli (`Mağaza`, `Oyun`, `Kartlarım`, `Klan`) Flutter uygulaması; singleton `ChangeNotifier` servisleri + polimorfik kart şablonları |
| **İçerik** | 24 benzersiz kart (6 temel + 18 varyasyon), 13 özel yetenek enum'u, 3 seviyeli yükseltme sistemi, 2 dil (`TR` / `EN`, 209 anahtar) |
| **Backend / Senkron** | Firebase Anonymous Auth, Firestore kullanıcı senkronu (`users/{uid}`), transaction tabanlı eşleştirme (`matchmaking_queue`), canlı maç (`matches/{matchId}`) |
| **Testler** | 6 test dosyası mevcut; ancak **5 kritik test `skip` edilmiş** durumda (gerçek bug'ları gizliyor) |
| **Öne Çıkan Risk** | Bazı seviye-1 kart yetenekleri hiç çalışmıyor, Klan Savaşı'nda AI yok, Siyah oyuncu tahtayı ters görüyor ve sınırsız altın açığı mevcut |

---

## 🔴 1. Düzeltilmesi Gereken Yerler (Hatalar, Bug'lar ve Güvenlik)

### 1.1. Kritik Oyun Motoru Hataları (`lib/controllers/board_controller.dart`)

1. **Durum etkileri (Kalkan, Kilit, Alev) uygulandığı TURUN sonunda anında eksiliyor (Seviye 1'de tamamen bozuk!)**
   - **Nerede:** `lib/controllers/board_controller.dart` → `movePiece()` → `_applyFlameLine()`, `_applyKnightAuraEffects()`, ardından hemen `_finishTurn()` → `_tickStatuses()`.
   - **Sorun:**
     - **Pegasus (Sv.1):** `shieldTurns = 1` atanıyor → aynı hamlenin sonunda `_tickStatuses()` bunu `0` yapıyor. **Seviye 1 Pegasus hiç kalkan vermiyor!** Sv.2 ve Sv.3 ise 1 tur eksik çalışıyor.
     - **Kabus (Sv.1):** `frozenTurns = 1` atanıyor → aynı hamlenin sonunda `0` oluyor. **Seviye 1 Kabus rakibi hiç kilitlemiyor!**
     - **Ejderha Kraliçe (Sv.1):** `firedSquares[pt] = 1` atanıyor → aynı hamlenin sonunda siliniyor. **Seviye 1 Ejderha Kraliçe'nin ateşi rakip sırası gelmeden sönüyor!** (`board_controller_test.dart:294`'te bu hata düzeltilmek yerine *"DİKKAT — seviye 1 iken ateş anında söner"* diye test olarak kabul edilmiş.)
   - **Çözüm:** `_tickStatuses()` hamlenin **başında** (sıra değiştikten sonra yeni sırası gelen/biten takıma göre) veya yeni eklenen etkileri o tur pas geçecek şekilde (`level + 1` yerine takım bazlı süre azaltımı ile) çalıştırılmalı.

2. **Ölüçağıran Şah'ın çağırdığı İskelet Piyon `CardRole.pawn` rolüne sahip değil**
   - **Nerede:** `lib/controllers/board_controller.dart` (`movePiece()` içi `SpecialAbility.soulSummon`, satır ~670).
   - **Sorun:** Oluşturulan `Piece` nesnesine `roles: const [CardRole.pawn]` verilmemiş (`roles` boş `[]` kalıyor). Motor tüm piyon kontrollerini `isPawnPiece` (`roles.contains(CardRole.pawn)`) üzerinden yaptığı için:
     - Çağrılan iskelet piyon karşı son sıraya ulaşınca **Vezir'e terfi edemiyor**.
     - `_pawnAliveCount` onu saymıyor; Sv.2/Sv.3 Ölüçağıran Şah piyon yaşarken bile arka arkaya iskelet basabiliyor.
     - Öldüğünde `deadPawnCount` artmıyor (Şaman sinerjisi bozuluyor), Pegasus kalkanı ve Kabus kilidi onu piyon saymıyor.

3. **Zaman Lordu (`rewind`) birden fazla ciddi hataya sahip**
   - **Nerede:** `lib/controllers/board_controller.dart` (`_Snapshot`, `loadFromMatchStateJson`, `rewind`) ve `lib/models/online_match_controller.dart`.
   - **Sorunlar:**
     - **İlk turda boş tahta bug'ı:** Online maç ilk yüklendiğinde `controller.grid` henüz boşken `loadFromMatchStateJson()` önce `_pushSnapshot()` çağırıyor. Maçın ilk turunda Geri Sar'a basılırsa **tüm tahta boşalıyor!**
     - **Kalp atışı (heartbeat) geçmişi eziyor:** `OnlineMatchController` her 12 saniyede bir `whiteLastSeen`/`blackLastSeen` yazıyor. Bu yazım Firestore `.snapshots()` akışını tetikliyor ve her seferinde `loadFromMatchStateJson()` → `_pushSnapshot()` çalışıp `_history` dizisini **aynı tahtanın kopyalarıyla** dolduruyor. 12 saniye sonra Geri Sar hiçbir hamleyi geri almıyor!
     - **Eksik snapshot:** `_Snapshot` yalnızca `grid`, `currentTurn` ve `winner` saklıyor; `firedSquares` ve `deadPawnCount` geri sarılmıyor.

4. **Savaşçı Kral (`SpecialAbility.lastStand`) hiçbir kod karşılığına sahip değil**
   - **Nerede:** `lib/models/pieces/savasci_kral.dart`, `lib/models/pieces/piece_base.dart`.
   - **Sorun:** `lastStand` enum'u ve açıklaması (*"Şah çekildiğinde bitişikteki tehdit eden taşı yiyebilir"*) var, kart üzerinde parlayan yetenek yıldızı (⭐) ve seviye göstergesi çıkıyor; ancak `BoardController`'da `lastStand` hiç kontrol edilmiyor. Zaten her Şah bitişik taşı yiyebiliyor. Oyuncu epik kartı boş bir yetenek için alıyor.

5. **Piyon terfisi (`_maybePromote`) kart seviyesini yok sayıyor (Seviye 3 piyon terfi edince zayıflayabiliyor!)**
   - **Nerede:** `lib/controllers/board_controller.dart` (`_maybePromote`, satır ~775).
   - **Sorun:** Terfi eden taş her zaman sabit `hp: 2, attackPower: 2` (Seviye 1 Vezir) oluyor. Seviye 3 bir Piyon (`HP 3 / ATK 3`) veya Seviye 3 Goblin (`HP 4 / ATK 3`) terfi ettiğinde **canı ve saldırı gücü düşüyor**.

6. **Maden Muhafızı yeteneği tükenince UI'da "kullanıldı" görünmüyor**
   - **Nerede:** `lib/widgets/board_grid.dart` (`piece.specialUsed`), `lib/models/pieces/piece_base.dart`.
   - **Sorun:** `BoardGrid` ve `showPieceInfoDialog`, yeteneğin kullanıldığını `piece.specialUsed` (`usesRemaining <= 0`) ile kontrol ediyor. Oysa Maden Muhafızı `stoneSkinCharges` / `stoneSkinUsed` kullanıyor; `usesRemaining` hiç azalmadığı için yıldız ikonu asla grileşmiyor.

7. **Pegasus kalkanı tek vuruşta tüketilmiyor**
   - **Nerede:** `lib/controllers/board_controller.dart` (`_dealDamage`, satır ~720).
   - **Sorun:** Açıklama *"bir sonraki hasarı tamamen söndürür"* diyor ama `target.shieldTurns > 0` durumunda hasar emildikten sonra `shieldTurns` azaltılmıyor/sıfırlanmıyor.

8. **Gerçek Şah / Mat / Pat (Beraberlik) kuralı yok**
   - **Nerede:** `lib/controllers/board_controller.dart` (`legalMovesFor`, `isTeamInCheck`).
   - **Sorun:** Oyuncu şah çekilirken şahı görmezden gelebiliyor veya kendi şahını doğrudan tehdit altına yürütebiliyor. Ayrıca tahtada sadece iki şah veya hareketsiz Mancınıklar kaldığında **beraberlik/pat tespiti olmadığı için** maç sonsuza kadar kilitlenebiliyor.

---

### 1.2. Çok Oyunculu (Multiplayer) ve Senkronizasyon Hataları

1. **Siyah oyuncu tahtayı ters (baş aşağı) oynuyor**
   - **Nerede:** `lib/widgets/board_grid.dart`, `lib/screens/game_screen.dart`.
   - **Sorun:** `BoardGrid` her zaman 0. satırı üstte, 7. satırı altta çiziyor. Siyah takım (0–1. satırlar) ekranın en üstünde kalıyor; Siyah oyuncu kendi taşlarını yukarıdan aşağıya oynamak zorunda kalıyor.

2. **`CardLevelService.toJson()` iç haritayı referans olarak döndürüyor (Veri Bozulması Bug'ı)**
   - **Nerede:** `lib/models/card_level_service.dart:74`.
   - **Sorun:** `Map<String, dynamic> toJson() => {'levels': _levels};` kopya oluşturmadığı için `_levels` sonradan değiştiğinde/temizlendiğinde önceki snapshot da bozuluyor (`card_level_service_test.dart`'ın skip edilmesinin gerçek sebebi bu). `Map<String, int>.from(_levels)` dönmeli.

3. **`ClanService` bulutla senkronize değil — bağışlanan altın kalıcı olarak gidiyor, klan siliniyor**
   - **Nerede:** `lib/models/cloud_sync_service.dart`, `lib/models/clan_service.dart`.
   - **Sorun:** Oyuncu klana altın bağışladığında `CollectionService.spendGold()` çalışıp altını Firestore'a kaydediyor; ancak `ClanService` tamamen bellekte (in-memory). Uygulama kapanıp açıldığında klan, seviye, hazine ve savaş skorları sıfırlanıyor, ama harcanan altın geri gelmiyor.

4. **Geri oku ile maçtan çıkınca kupa düşmüyor (Pes etme tutarsızlığı)**
   - **Nerede:** `lib/screens/game_screen.dart` (`_confirmLeaveMatch`, satır ~185).
   - **Sorun:** Kullanıcı bayrak ikonundan pes ederse maç ekranında kalıp `_showGameOverDialog()` tetikleniyor ve `-10` kupa düşüyor. Ancak üstteki geri okundan "Pes Et" derse hemen `_returnToLobby()` çağrılıp `_match.dispose()` edildiği için `_showGameOverDialog()` hiç çalışmıyor ve **kupa kaybetmeden kaçabiliyor**.

5. **Online hamlede yarış durumu ve hata durumunda geri alma (rollback) yok**
   - **Nerede:** `lib/models/online_match_controller.dart` (`tryMove`, `_push`).
   - **Sorun:** Hamle önce yerel tahtaya uygulanıyor, sonra Firestore'a `set(..., merge: true)` ile yazılıyor. İnternet kopar ve `_push()` hata verirse kullanıcıya hata gösterilmiyor, yerel tahta ilerlemiş ama sunucu eski halde kalıyor. Ayrıca sıra/status kontrolü transaction ile yapılmıyor.

6. **İlk kalp atışı (`_sendHeartbeat`) boşa gidiyor ve maç yüklenirken boş tahta görünüyor**
   - **Nerede:** `lib/models/online_match_controller.dart:80`, `lib/screens/game_screen.dart:680`.
   - **Sorun:** `listen()` içinde `_sendHeartbeat()` hemen çağrılıyor ama o anda `myColor == null` olduğu için ilk 12 saniye kalp atışı gitmiyor. `GameScreen._buildBoard()` ise `match.myColor == null` iken yükleme göstergesi yerine boş tahta + `"Rakip: ?"` gösteriyor.

---

### 1.3. Güvenlik ve Yapılandırma Hataları

1. **Firestore kuralları (`firestore.rules`) hileye ve kötüye kullanıma açık**
   - `users/{uid}`: İstemci kendi `gold`, `owned`, `cardLevels`, `trophies` değerlerini hiçbir doğrulama olmadan sınırsız artırabilir. Ayrıca `allow read: if request.auth != null;` tüm kullanıcı verilerini (ayarlar, altın vb.) herkese açıyor; oysa eşleşmede sadece `formation` ve `cardLevels` gerekiyor.
   - `matches/{matchId}`: Katılımcılardan herhangi biri sırası olmasa bile tahtayı komple değiştirebilir veya doğrudan `winner: kendiUid` yazabilir.
   - `matchmaking_queue/{queueUid}`: `allow update: if request.auth != null;` herhangi bir kullanıcının başkasının kuyruk kaydındaki tüm alanları (yalnızca `matchId` değil) değiştirmesine izin veriyor.
   - `clans` koleksiyonu için kural tanımlı değil.

2. **Hassas / Gerçek Proje Kimlikleri ve Şablon Kalıntıları**
   - `firebase.json` dosyası gerçek Firebase proje ID'sini ve App ID'lerini (`chess-2-tactical-chaos-af6ca`) repo içinde açık tutuyor (`.gitignore` yalnızca `firebase_options.dart`'ı hariç tutmuş).
   - `README.md` içinde CI badge ve `git clone` komutunda hâlâ `KULLANICI_ADIN/REPO_ADIN` placeholder'ı var (badge bağlantısı `codesemik/chess_2` iken görsel URL'si `KULLANICI_ADIN/REPO_ADIN`). Ayrıca README "25+ kart" diyor ama kodda 24 kart var.
   - `android/app/build.gradle.kts`: `applicationId = "com.example.chess_2"` ve release build'de debug imzası (`signingConfigs.getByName("debug")`) bırakılmış.

---

### 1.4. Test ve Bellek Hataları

1. **5 adet `skip` edilmiş test gerçek hataları örtbas ediyor**
   - `test/controllers/board_controller_test.dart`:
     - Pegasus testi (skip) → `_tickStatuses()` bug'ından dolayı patlıyor.
     - Kabus testi (skip) → `_tickStatuses()` bug'ından dolayı patlıyor.
     - Zaman Lordu testi (skip) → Testin kendisinde Siyah piyon geri yöne (`5,1 -> 4,1`) oynatılmaya çalışıldığı için patlıyor (Siyah `+1` yönünde ilerler, `5,1 -> 6,1` olmalı).
   - `test/models/card_level_service_test.dart`:
     - `toJson / restoreFromJson` testi (skip) → `toJson()`'ın `_levels` haritasını kopyalamadan referans dönmesinden dolayı patlıyor.
   - `test/widget_test.dart`:
     - Smoke test (skip) → `GameScreen.initState()` doğrudan `AuthService.instance.uid` (FirebaseAuth) çağırdığı için Firebase mock'lanmadan widget testi çöküyor.

2. **Dialog içindeki `TextEditingController` nesneleri `dispose` edilmiyor**
   - **Nerede:** `lib/screens/clan_screen.dart` (`_showCreateClanDialog`: `nameController`, `tagController`; `_showDonateDialog`: `amountController`). Her dialog açılışında küçük bellek sızıntısı oluşturuyor.

---

## 🟡 2. Eksikler (Olmayan Temel Özellikler)

1. **Yapay Zeka (AI / Bot) Rakip Yok**
   - Oyunda **hiçbir AI yok**. Lobi ekranında tek oyunculu/bot antrenman modu yok.
   - Daha da önemlisi, **`ClanWarScreen` ("Klan Savaşı") içinde bile AI yok** — oyuncu hem Beyaz hem Siyah taşları kendisi oynuyor! Rakip klan şampiyonu gerçekte kendi kendini hareket ettirmiyor.

2. **Altın Kazanma Döngüsü Bozuk / Eksik**
   - Çevrimiçi maç kazanmak veya oynamak **hiç altın vermiyor** (sadece kupa veriyor).
   - Başlangıçtaki 3.000 altın bitince kart açmak veya yükseltmek (ör. Mythic Sv.3 = 10.000 altın!) için normal oyun içi kaynak yok.
   - Buna karşın Klan ekranında **sınırsız görev yenileme butonu (`refreshQuests`) + kendi kendine oynanan Klan Savaşı** birleşince **sınırsız altın hilesi (exploit)** ortaya çıkıyor.

3. **Hesap Yönetimi Arayüzü (UI) Yok**
   - `AuthService` içinde `linkEmailPassword`, `signInWithEmailPassword`, `signOut` yazılmış ama `ProfileScreen` veya `SettingsScreen`'de kullanıcıya sunulan hiçbir buton/form yok.
   - Hesap değiştirildiğinde (giriş/çıkış) yerel singleton servisleri sıfırlayıp yeni hesabın verisini yükleyen bir akış (`CloudSyncService.reloadForCurrentUser`) eksik.

4. **Ses Motoru, VFX ve Özel Görseller Eksik**
   - `SettingsScreen` üzerinde Müzik ve Efekt ses açma/kapama ile slider'lar var ama projede **hiçbir ses paketi (`audioplayers` vb.) veya ses dosyası yok**.
   - Tüm taşlar sistem emojileriyle (`♙`, `👺`, `🐉`) çiziliyor; cihazlar/OS'ler arası tutarsız görünebilir. Hamle, hasar, kalkan, alev, terfi ve şah çekme animasyonları yok.

5. **Maç İçi Yaşam Kalitesi (UX) Eksikleri**
   - Siyah oyuncu için tahtayı döndürme (`flipped` modu).
   - Son yapılan hamlenin vurgulanan başlangıç/bitiş kareleri.
   - Tur süresi / hamle sayacı (rakip hamle yapmazsa bağlantı kopmasa bile sonsuza kadar bekleniyor).
   - Maç içi sohbet / hızlı ifadeler (emote) veya maç sonu istatistik özeti.
   - Yenilen taşların (özellikle Şaman'ın "ölü piyon" koşulu için) ekranda gösterilmesi.

6. **Çevrimdışı (Offline) Yerel Kayıt Eksik**
   - `main.dart` Firebase başlatılamazsa çevrimdışı modda açılıyor ama `shared_preferences` / yerel depolama olmadığı için offline yapılan değişiklikler uygulama kapanınca kayboluyor. Ayrıca bağlantı sonradan gelince tekrar `AuthService.ensureSignedIn()` + `CloudSyncService.loadAndAttach()` tetiklenmiyor.

7. **Test Kapsamı Eksikleri**
   - Hiç birim testi olmayan kritik modüller:
     - `FormationService` (diziliş ve `sanitize`)
     - `ClanService` (bağış, seviye atlama, görevler, savaş skoru)
     - `ProfileService`, `SettingsService`, `LocalizationService`
     - `MatchStateBuilder` / `FormationSnapshot`
     - `BoardController.toMatchStateJson()` & `loadFromMatchStateJson()` round-trip testleri
     - `OnlineMatchController` (en azından saf zaman/durum fonksiyonları)

8. **Yayınlama / Platform Hazırlığı**
   - Özel uygulama paketi adı (`applicationId` / iOS Bundle ID), gerçek uygulama adı (`chess_2` yerine `Chess 2`), özel launcher ikonları, splash screen ve `web/index.html` SEO/meta bilgileri eksik.

---

## 🟠 3. Devam Etmesi Gereken Yerler (Yarım Kalmış & Genişletilecek Sistemler)

1. **Klan Sistemini Simülasyondan Gerçek Backend'e Taşımak**
   - Şu an `ClanService` tamamen sahte klanlar, rastgele isim/avatarlı bot üyeler ve sabit rakip `"Gölgeavcıları"` ile çalışıyor.
   - Devam edilmesi gerekenler: Firestore `clans/{clanId}` koleksiyonu, gerçek klan kurma/arama/katılma, üye rolleri yönetimi (Lider/Yönetici/Üye yetkileri), klan hazinesinin gerçek bir işlevi (klan buff'ı/mağazası), gerçek oyuncularla Klan Savaşı eşleştirmesi ve günlük/haftalık kilitli görev döngüsü.

2. **Eşleştirme (Matchmaking) Sisteminin Olgunlaştırılması**
   - `trophies` alanı kuyruğa yazılıyor ama eşleştirme algoritmasında **hiç kullanılmıyor** — kupa aralığına göre eşleştirme eklenmeli.
   - Bekleme sırası adaleti için Firestore composite index (`matchId` + `joinedAt`) eklenmeli.
   - Her zaman eşleştirmeyi başlatan taraf Beyaz, bekleyen taraf Siyah oluyor; renk ataması rastgele yapılmalı.
   - Belirli bir süre (ör. 30–45 sn) rakip bulunamazsa **AI bot ile eşleştirme** veya zaman aşımı uyarısı eklenmeli.
   - İleride Cloud Functions (veya sunucu taraflı hakemlik) ile hile önleme ve güvenli eşleştirme sağlanmalı.

3. **Kart Seviyeleme ve Dengeleme Sistemi**
   - Pasif yetenekli kartlarda (`Sipahi`, `Gölge Piyonu`, `Şaman`, `Mancınık`, `Barikat`, `Savaşçı Kral`) seviye atlamak yeteneği hiç değiştirmiyor ama UI'da `• Seviye 2` eki sanki yetenek güçlenmiş gibi gösteriyor. Her yetenek için seviyeye göre neyin değiştiği netleştirilmeli ve açıklamalara yansıtılmalı.
   - **Mancınık Kulesi tasarım kısıtı:** 4 sütunlu tahtada (0–3) tam 3 kare yatay mesafe yalnızca `0 ↔ 3` sütunları arasında var; hareket edemediği için çok kısıtlı/kilitlenmeye açık. Denge gözden geçirilmeli.
   - **Savaşçı Kral:** Gerçek bir özel yetenek tasarlanıp `BoardController`'a eklenmeli (ör. şah çekildiğinde +saldırı veya zırh, ya da etrafındaki tehdide karşı karşı-saldırı).

4. **README Yol Haritasındaki Planlanan Özellikler**
   - Sezonluk sıralamalı liderlik tablosu (Leaderboard).
   - Geçmiş maçların kaydı ve tekrar izleme (Replay) sistemi.
   - Çoklu zorluk seviyeli AI botlar (Kolay / Orta / Zor).

5. **CI/CD ve Kod Kalitesi Sıkılaştırması**
   - `.github/workflows/flutter_ci.yml` içinde `flutter analyze --no-fatal-infos` kullanılıyor (commit `c15700e`). Tüm info-seviyesi uyarılar temizlenip sıkı `flutter analyze` kontrolüne dönülmeli.
   - Dependency injection (veya test edilebilir servis katmanı) eklenerek `FirebaseAuth` / `FirebaseFirestore` bağımlılığı singleton'lardan ayrılmalı ki widget testleri ve online servis testleri çalışabilsin.

---

## 🔵 4. Fazlalıklar / Temizlenmesi Gereken Yerler

1. **28 Adet Kullanılmayan Lokalizasyon Anahtarı (TR + EN = 56 Ölü Satır)**
   - **Nerede:** `lib/l10n/localization_service.dart`
   - **Kullanılmayan anahtarlar:** `ability_none`, `attack`, `black_wins`, `buy`, `card_level_bonus_attack`, `card_level_bonus_hp`, `card_level_preview`, `card_level_up_cost`, `clan_join`, `clan_members`, `clan_or_create`, `clan_placeholder`, `coming_soon`, `formation_choose_card`, `language`, `left_wing`, `new_game`, `ok`, `play_again`, `reset`, `right_wing`, `select_language`, `settings_music_volume`, `settings_sfx_volume`, `special_ability`, `start_formation`, `test_lab_subtitle`, `white_wins`.

2. **Artık İşlevsiz Olan `PieceType` Enum'u**
   - **Nerede:** `lib/models/pieces/piece_base.dart` ve 24 taş dosyası.
   - **Neden fazlalık:** Kodun kendi yorumlarında bile *"KRİTİK: type değil, role bakılır — tarihsel nedenlerle..."* yazıyor. Taş kimliği tamamen `roles` (`CardRole`) ve `moveStyle` (`MoveStyle`) ile yönetiliyor. `PieceType` yalnızca gereksiz veri ve Firestore JSON şişkinliği yaratıyor.

3. **Hiç Çağrılmayan Ölü Kodlar (Dead Code)**
   - `PieceLibrary.storeItems` (`lib/models/piece_library.dart:107`) — Mağaza ekranı sadece kategori listelerini (`pawnTierStoreItems` vb.) kullanıyor.
   - `LocalizationService.toggleLanguage()` (`lib/l10n/localization_service.dart:45`) — Hiç çağrılmıyor.
   - `CloudSyncService.saveNow()` (`lib/models/cloud_sync_service.dart:99`) — Maç sonunda çağrılmak üzere yazılmış ama hiçbir yerde çağrılmıyor (ya `GameScreen._showGameOverDialog()` içinde çağrılmalı ya silinmeli).
   - `AuthService` içindeki `linkEmailPassword`, `signInWithEmailPassword`, `signOut`, `isSignedIn`, `isAnonymous` (`lib/models/auth_service.dart`) — UI bağlanacaksa tutulmalı, bağlanmayacaksa fazlalık.

4. **Güncel Olmayan (Deprecated) Flutter API Kullanımları**
   - **26 yerde** `.withOpacity(...)` → Flutter 3.27+ ile deprecated (`.withValues(alpha: ...)` kullanılmalı).
   - **10 yerde** `{Key? key}` / `super(key: key)` → `{super.key}` kullanılmalı.
   - **1 yerde** `RadioListTile(groupValue: ..., onChanged: ...)` (`lib/screens/settings_screen.dart:24`) → Yeni Flutter sürümlerinde `RadioGroup` ile değiştirildi.

5. **Kod Tekrarları ve Şablon Kalıntıları**
   - `Piece.copyWith()`, `Piece.clone()` ve `Piece.copyForPlacement()` (`lib/models/pieces/piece_base.dart`) neredeyse aynı 15 satırlık constructor çağrısını 3 kez tekrarlıyor; tek bir ortak yardımcı metodla birleştirilebilir.
   - Kart seçici grid/chip tasarımı `cards_screen.dart` (`_SlotPicker`) ve `card_test_screen.dart` (`_openPiecePicker`) arasında tekrar ediyor; ortak bir `PiecePickerCard` widget'ına alınabilir.
   - `pubspec.yaml` içinde Flutter'ın varsayılan oluşturduğu uzun şablon yorum blokları ve `"A new Flutter project."` açıklaması duruyor.

---

## ✅ 5. Önerilen Öncelikli Aksiyon Planı

### Faz 1 — Acil Hata Düzeltmeleri (P0)
- [x] `BoardController._tickStatuses()` zamanlamasını düzelt (Lv.1 Pegasus, Kabus, Ejderha Kraliçe çalışsın).
- [x] `soulSummon` ile çağrılan iskelet piyona `roles: const [CardRole.pawn]` ekle.
- [x] `CardLevelService.toJson()` içinde `Map<String, int>.from(_levels)` döndür.
- [x] `OnlineMatchController` + `BoardController`: İlk snapshot ve heartbeat güncellemelerinde `_history` kirlenmesini engelle; `_Snapshot`'a `firedSquares` ve `deadPawnCount` ekle.
- [x] `BoardGrid`'e `bool flipped` parametresi ekle ve Siyah oyuncuya tahtayı düz göster.
- [x] `Maden Muhafızı` için `BoardGrid` ve `showPieceInfoDialog`'da `stoneSkinUsed` durumunu doğru yansıt.
- [x] Piyon terfisinde (`_maybePromote`) kartın mevcut seviyesini koru.
- [x] 5 adet `skip` edilmiş testi düzeltip yeniden aktif et (Firebase bağımlılığını testlerde soyutla).
- [x] `Savaşçı Kral` (`lastStand`) mekaniğini `BoardController`'a ekle, Pegasus kalkanının vuruşta 1 kullanım düşmesini sağla.
- [x] `ClanService` bulut senkronunu (`CloudSyncService`) ekle, `ClanScreen` dialog bellek sızıntısını düzelt.
- [x] `GameScreen` geri okundan pes etme kupa tutarsızlığını, `saveNow()` çağrısını, ilk yükleme spinner'ını ve `_push()` başarısız olunca rollback akışını düzelt.
- [x] `firestore.rules` (kuyruk update + bitmiş maç koruması) ve `README.md` placeholder'larını düzelt.

### Faz 2 — Temel Oynanış & Ekonomi Tamamlama (P1)
- [ ] Basit bir **AI (Bot) motoru** yaz ve hem Lobi (Tek Oyunculu / Antrenman) hem de `ClanWarScreen` içine bağla.
- [ ] Online maç sonuna altın ödülü ekle (kazanan/kaybeden); klan görevi yenilemesine günlük limit/süre koyarak sınırsız altın açığını kapat.
- [ ] `Savaşçı Kral` (`lastStand`) için gerçek bir mekanik ekle ve gerçek Şah/Mat/Pat kurallarına karar ver.
- [ ] Maç sonunda `CloudSyncService.instance.saveNow()` çağır; geri okundan çıkınca da kupa kaybının tutarlı işlenmesini sağla.
- [ ] `OnlineMatchController._push()` için hata bildirimi / yeniden deneme (veya rollback) ve tur kilidi ekle.

### Faz 3 — Hesap, Klan ve Güvenlik (P2)
- [ ] `ProfileScreen` veya `SettingsScreen`'e E-posta ile Hesap Bağlama / Giriş / Çıkış arayüzünü ekle + hesap değişiminde `CloudSyncService` verisini temizle/yeniden yükle.
- [ ] `ClanService`'i Firestore `clans` koleksiyonuna taşı (veya geçici olarak `CloudSyncService` ile kalıcı hale getir) ve `firestore.rules` kurallarını sıkılaştır.
- [ ] `MatchmakingService`'e kupa bazlı eşleştirme, rastgele renk ataması ve bekleme zaman aşımı ekle.
- [ ] `audioplayers` ile gerçek ses/müzik motorunu `SettingsService`'e bağla.

### Faz 4 — Temizlik & Yayın Hazırlığı (P3)
- [ ] 28 kullanılmayan lokalizasyon anahtarını, ölü kodları ve `PieceType` kalıntısını temizle.
- [ ] Deprecated API'leri (`.withOpacity`, `Key? key`, `RadioListTile`) güncelle ve CI'dan `--no-fatal-infos` bayrağını kaldır.
- [ ] `README.md`, `pubspec.yaml`, `web/index.html`, `android/app/build.gradle.kts` içindeki şablon/placeholder değerlerini güncelle.
- [ ] Eksik servisler (`FormationService`, `ClanService`, `MatchStateBuilder`, JSON senkronu) için birim testleri yaz.
