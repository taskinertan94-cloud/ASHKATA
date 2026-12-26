# ASHKATA

iPhone'da yatay oynanan, tek karakterli (suikastçı) aksiyon RPG. Godot 4.4, tamamen çevrimdışı hedefli.

**Oyna:** https://taskinertan94-cloud.github.io/ASHKATA/

## Şu an oyunda
- **Ötüken köyü:** Demirci (+9'a kadar basma), Tüccar (iksir, eşya satışı), Terbiyeci (tilki pet), Yaşlı Kam (görevler)
- **Altay Ormanı (Sv 1-10):** Kurt, Yaban Domuzu, Eşkıya, Ayı kampları; dere ve köprü
- **Kurt İni (zindan, Sv 8+):** Kara Kurtlar ve boss Ulu Kurt; yükseltme parçası ve efsun kağıdı burada düşer
- **Suikastçı:** hançer ve yay, 3 yetenek (Gölge Adımı, Bıçak Fırtınası / Ok Yağmuru, Zehir), iksir
- 7 eşya yuvası (Kask, Zırh, Hançer, Yay, Ayakkabı, Bilezik, Küpe), silahlarda 5 efsun
- Zor seviye eğrisi (1-99), seviye görevleri, ölünce XP kaybı, otomatik kayıt
- Metin2 usulü: ızgara envanter, skill puanı (17 = Master), Beceri Kitabı ile M1-M10, Ruh Taşı ile G1-G10 (yanma şansı var)
- Büyük haritalar (yaklaşık 190x190 m), her bölgede 20 kamp ve 6 metin taşı
- 5. seviyede iki yol (Bıçak Dövüşü / Okçuluk), her yolda 5 skill; M, G ve P kademeleri
- Binek: Seyis'ten at, 1-21 seviye (Acemi, Zırhlı, Savaş Atı), saman ile besleme
- Köyde Işınlayıcı (altınla bölgelere), 2 sayfa envanter, kolye yuvası, eşya karşılaştırma
- İnternetsiz çalışır: Safari'de Paylaş > Ana Ekrana Ekle

## Kontroller
Sol: joystick. Sağ: VUR (basılı tut), 3 yetenek, iksir, etkileşim. Masaüstünde ok tuşları ve boşluk.

## Geliştirme
- `scripts/` kodlar: `game.gd` (veri, kayıt), `main.gd` (oyun döngüsü), `world.gd` (bölgeler), `enemy.gd`, `models.gd`, `hud.gd`
- `tests/smoke.gd` her yayında oyunu otomatik oynatıp kontrol eder
- `main` dalına her gönderimde GitHub Actions test eder ve sitede yayınlar

## Sıradaki
Gerçek fotoğraf dokuları (Poly Haven) → bölgelere özel harita şekilleri → çevrimdışı kurulum (PWA)
