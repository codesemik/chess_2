# ♟️ Chess 2 — Yeni Mimari & Geliştirme Yol Haritası

> **Amaç:** Mevcut 4×8 HP/seviye tabanlı prototipi bırakıp; **gerçek 8×8 satranç kuralları**, **tek can (klasik yeme)**, **özel yetenekli stratejik varyasyonlar**, **ELO derecelendirme**, **arkadaşlık sistemi**, **tamamen yenilenmiş kozmetik arayüz** ve **en son aşamada PvE/mini oyunlar** ile adil ve rekabetçi bir satranç oyununa dönüştürmek.

---

## 🎯 Alınan Temel Tasarım Kararları

| Sistem | Eski Hâli | Yeni Karar |
| :--- | :--- | :--- |
| **Tahta & Kurallar** | 4×8 tahta, HP/Saldırı puanı, gerçek mat/pat yok | **Gerçek 8×8 satranç tahtası (`a1–h8`)**; tam satranç kuralları (Şah, Mat, Pat, Rok, En Passant, Terfi, yetersiz materyal / 3 tekrar beraberliği) |
| **Can & Seviye Sistemi** | 1–3 seviye yükseltme, çoklu HP/ATK | **Seviye sistemi tamamen kaldırılıyor.** Her taşın **tek canı (1 HP)** var — klasik satranç gibi tek hamlede yeme. Adil, sıfır Pay-to-Win rekabet |
| **Kartlar & Mağaza** | Stat farkı veren kartlar + seviye harcaması | **Mağaza kalıyor.** Yeni özel yetenekli taş varyasyonları + **kozmetikler** (tahta temaları, taş kostümleri, efektler, çerçeveler) satılacak |
| **Derecelendirme** | Sabit `+20 / -10` kupa, lig yok | **Gerçek ELO sistemi** (rakibin ELO'suna göre puan kazanma/kaybetme, ELO bazlı eşleştirme ve liderlik tablosu) |
| **Sosyal / Klan** | Sahte botlu Klan & Klan Savaşı | **Klan sistemi tamamen kaldırılıyor.** Yerine **Arkadaşlık Sistemi** (arkadaş kodu/arama, arkadaş listesi, 1v1 meydan okuma / özel oda) geliyor |
| **PvE & Mini Oyunlar** | Yok | **En sol sekmeye** PvE eğlence modları, taktik bulmacalar ve mini oyunlar eklenecek (**en son safha**) |
| **Kozmetik & UI** | Varsayılan koyu Flutter + sistem emojileri | **Baştan aşağı yenilenecek:** özel tema/renk paleti, özel taş görselleri, animasyonlu 8×8 tahta, TCG kart tasarımı, ses efektleri |

---

## 🧭 Yeni Navigasyon Yapısı (Alt Menü)

```text
[ 🎮 Eğlence / PvE ]  ·  [ 🏪 Mağaza ]  ·  [ ⚔️ Oyun ]  ·  [ 🃏 Kartlarım ]  ·  [ 👥 Arkadaşlar ]
   (En Sol - Son Safha)    (Kart + Kozmetik)  (ELO & 1v1)    (8×8 Diziliş)     (Klan yerine)
```
*(Not: PvE sekmesi en son safhada aktif edilene kadar "Yakında" placeholder'ı veya ilk fazlarda 4 sekme + son fazda 5. en sol sekme olarak eklenebilir.)*

---

## ⚠️ 1-HP / 8×8 Geçişinde Kart Tasarımı Notu

Eski sistemde bazı kartlar yalnızca yüksek HP veya ATK değerine göre ayrışıyordu. Her şey **tek can (1 HP)** olunca şu 5 kartın rolü/yeteneği yeniden tasarlanmalı:
1. **Zırhlı Şah** *(eskiden 5 HP)* → Örn: Maçta 1 kez şah çekildiğinde ekstra rok/zırh hamlesi veya kozmetik/özel pasif.
2. **Kaya Golem** *(eskiden 4 HP Kale)* → Örn: Hareket ettiği kareyi 1 tur bloklayan / ittiren taktiksel kale yeteneği.
3. **Kara Büyücü** *(eskiden 3 ATK Vezir)* → Örn: Uzaktan takas veya lanetli kare yeteneği.
4. **Okçu İskelet** *(eskiden 2 ATK Fil)* → Örn: Çapraz 2 kare uzaktan yerinden kıpırdamadan tek atış.
5. **Goblin** *(eskiden Piyon/DPS At)* → 8×8'de piyon sırasına konabilen "L sıçrayan" (veya ileri 2 çapraz sıçrayan) taktiksel piyon olarak kalabilir; denge için **Deste Bütçesi (Deck Cost)** veya slot başına özel taş sınırı uygulanmalı.

**Özel Yetenekli Kartların 1-HP'ye Uyumu:**
- **Maden Muhafızı (Taş Deri):** 1 HP + maçta 1 kez ilk yenilme girişimini engelleyip saldırganı geri püskürtür.
- **Pegasus (Rüzgar Süzülüşü):** İndiği karenin komşusundaki dost piyonlara 1 turluk koruma kalkanı verir (o tur yenilemez).
- **Kabus (Korku Halesi):** İndiği karenin komşusundaki rakip taşları 1 tur kilitler.
- **Savaşçı Kral (Son Direniş):** Şah çekildiğinde kendisini tehdit eden bitişik taşı (korumalı olsa bile mi, yoksa şah altındayken özel karşı hamle mi — kurallara göre netleştirilecek).
- **Sipahi, Gölge Piyonu, Büyücü, Şaman, Mancınık, Barikat, Ejderha Kraliçe, Zaman Lordu, Ölüçağıran Şah:** 8×8 ve 1-HP satranca doğrudan çok iyi oturuyor!

---

## 🗺️ Uygulama Safhaları (Fazlar)

### Faz 1 — Temizlik & Altyapı Hazırlığı
- [x] **Klan sistemini tamamen kaldır:** `clan_service.dart`, `clan_screen.dart`, `clan_war_screen.dart`, `CloudSyncService` ve `localization_service.dart` içindeki klan kalıntıları.
- [x] **Seviye sistemini tamamen kaldır:** `card_level_service.dart`, `card_level_service_test.dart`, kart detayındaki yükseltme UI'ı, `Piece.level` / `maxHp` / `attackPower` / `usesRemaining` seviye ölçeklendirmeleri.
- [x] Kullanılmayan 28 çeviri anahtarını, eski `PieceType` kalıntısını ve deprecated (`withOpacity`, `Key? key`) uyarılarını temizle.

### Faz 2 — Gerçek 8×8 Satranç Motoru (Çekirdek)
- [x] **8×8 tahta & tam satranç kuralları (`BoardController`):**
  - 64 kare (`a1–h8`), 16 vs 16 taş dizilimi (8 Piyon, 2 Kale, 2 At, 2 Fil, 1 Vezir, 1 Şah).
  - Gerçek hamle doğrulama: kendi şahını açıkta bırakan hamleler **yasak** (`legalMovesFor` gerçek simülasyonla filtreler).
  - **Rok (Kısa/Uzun Castling)**, **Geçerken Alma (En Passant)**, **Piyon Terfisi** (Vezir/Kale/Fil/At seçim diyaloğu).
  - **Oyun sonu kuralları:** Şah Mat (Checkmate), Pat (Stalemate), 3 kez konum tekrarı, 50 hamle kuralı, yetersiz materyal beraberliği.
- [x] **Tek can (1 HP) kuralına göre 24 kartın yeteneklerini 8×8'e entegre et** + eski stats-only kartlara gerçek satranç yeteneği ver.
- [x] **8×8 Diziliş (Formation) Sistemi:** Oyuncunun 8×8 başlangıç tahtasındaki 16 slota açtığı varyasyon kartlarını yerleştirmesi.
- [x] Kapsamlı birim testleri (mat, pat, rok, en passant, pin/açmaz, özel yetenekler).

### Faz 3 — Kozmetik Baştan Tasarım (Tam Görsel & Ses Yenileme)
- [x] **Yeni Tasarım Sistemi (Theme):** "Obsidyen & Altın" karanlık fantezi renk paleti (`app_theme.dart`), özel kart çerçeveleri, metalik derinlik.
- [x] **Özel 24 Taş Vektör Amblem Seti:** Sistem emojileri yerine tutarlı, yüksek kontrastlı özel vektör madalyonlar (`piece_emblem.dart`).
- [x] **Yeni 8×8 Arena Tahtası & Animasyonlar:** `a–h` / `1–8` koordinatlar (Siyah için ters), son hamle vurgusu, seçili kare ışıltısı, yeme/takas halkaları, şah çekme nabız çerçevesi, yenilen taşlar tepsisi ve hamle notasyonu geçmişi.
- [x] **Mağaza Kozmetik Kategorisi:** Satın alınabilir 4 Arena Tahta Teması (*Obsidyen*, *Kraliyet Cevizi*, *Buz Kalesi*, *Lav Arenası*) ve 4 Profil Çerçevesi (`cosmetic_service.dart`).
- [x] **Ses & Titreşim Efektleri (SFX):** `SoundService` + `SettingsService` bağlantısı.

### Faz 4 — ELO Sistemi, Online Eşleştirme & Arkadaşlık Sistemi
- [x] **Gerçek ELO Sistemi (`elo_service.dart`):** Başlangıç `1000` ELO, standart ELO formülü, maç sonu altın ödülü, ELO bazlı eşleştirme + rastgele Beyaz/Siyah ataması ve Global ELO Sıralaması.
- [x] **Arkadaşlık Sistemi (`friend_service.dart`, `friends_screen.dart`):** Benzersiz `C2-XXXXXX` Oyuncu Kodu, kodla arkadaş ekleme, istek kabul/red, 1v1 meydan okuma daveti ve 6 haneli Özel Oda kodu.
- [x] **Hesap Bağlama (E-posta / Şifre UI):** `ProfileScreen` içinde hesap bağlama / başka hesaba giriş + sıkılaştırılmış ve yayınlanmış `firestore.rules`.

### Faz 5 — PvE Eğlence Modları & Mini Oyunlar *(En Sol Sekme)*
- [x] **AI (Bot) Satranç Motoru (`chess_ai.dart`):** Alpha-Beta budamalı Minimax (Kolay / Orta / Zor).
- [x] **PvE Eğlence Sekmesi (`pve_screen.dart` — Alt menünün en solu):** Yapay Zeka Arenası, Taktik Bulmacalar, Piyon Yarışı mini oyunu ve Kaos Satrancı mini oyunu.
