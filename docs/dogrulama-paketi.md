# FamilyHub — 11. Gün Doğrulama Paketi

**Amaç:** Belçika'da yaşayan Türkçe konuşan ailelerin üç işi — okul tatilleri, belediye evrakları ve e-postadan takvime ekleme — gerçekten FamilyHub ile yapıp yapmayacağını 5 kişiyle kanıtlamak.

**Başarı tanımı (MVP kapsamından):** 14. günün sonunda 5 ebeveynden en az 3'ü senaryoları yardımsız tamamlar ve “okuldan / belediyeden gelen bir tarihi bir daha elle girmeyeceğim” derse MVP çalışıyor demektir. Özellik sayısı başarı değildir.

**Durum notu — 11 Aralık 2026:** PR #21 (1–10. gün) açık ve birleştirilmemiş; CI'da `analyze-and-test` geçti. Uygulama henüz Mustafa tarafından telefonda çalıştırılmadı. Oturumlardan önce yerelde `flutter pub get && flutter analyze && flutter test` çalıştırılmalı ve uygulama gerçek cihazda baştan sona denenmelidir.

---

## 1. Bilinen sınırlar — katılımcıya dürüstçe söyle

Bunları saklama, büyütme de. Katılımcı sorarsa aynen böyle açıkla:

- **Gmail canlı bağlı değil.** E-posta senaryosunda ekranda “Test e-postaları (Gmail henüz bağlı değil)” etiketiyle gömülü test e-postaları gösterilir. Gerçek olan: tarih çıkarma, onay akışı ve onaylananların takvimde görünmesi. Gerçek olmayan: canlı Gmail senkronu ve Google Calendar'a yazma.
- **Bildirimler cihazda test edilmedi.** Hatırlatmalar planlanıyor (tatilde 14/3 gün önce, evrakta 30/7/1 gün önce, saat 09.00), ama telefonda gerçekten çalıp çalmadığı doğrulanmadı. Katılımcıya “bildirim kesin gelecek” deme.
- **Uygulama henüz telefonda çalıştırılmadı.** CI'da analyze + test geçti; ilk cihaz denemesi oturumlardan önce, tek başına yapılmalı. İlk katılımcı, ilk cihaz testi olmamalı.
- **Resmi bilgi uyarısı:** Belediye evrakları ve tatil tarihleri resmi kaynaklardan derlendi ama uygulama resmi bilgi değildir; katılımcıya “belediyenizden / okulunuzdan teyit edin” uyarısının ekranda olduğunu göster, gizleme.
- **Fransız topluluğu yaz tatili bitişi (29 Ağustos 2027)** üç bağımsız kaynakta doğrulandı, resmi sayfadan doğrudan teyit edilemedi; JSON'da işaretli. Katılımcı o tarihi sorarsa bunu söyle.

---

## 2. Katılımcı profili

- Belçika'da yaşayan, okul çağında (3–12 yaş) çocuğu olan, evde Türkçe konuşan **5 ebeveyn**.
- Okul yazışmalarını, belediye mektuplarını/randevularını ve tatil planını çoğunlukla tek başına takip eden kişi tercih edilir.
- Tanıdık çevreden bulunur ama **yakın aileden değil** — yakın çevre nazik davranır, veri bozulur.
- Mümkünse karışık: en az bir Flaman topluluğu, en az bir Fransız topluluğu ebeveyni; bölge seçimi senaryosu iki tarafta da sınanır.
- Her katılımcıya kod ver: K1, K2, K3, K4, K5. Puanlama tablosuna isim yazma; isim–kod eşleşmesi gerekirse ayrı, katılımcıyla paylaşılmayan bir notta tut.

---

## 3. Başlamadan önce kontrol listesi

Oturumlar başlamadan hepsi işaretlenmiş olmalı:

- [ ] 5 katılımcı bulundu, profil yukarıdaki tanıma uyuyor (yakın aile yok)
- [ ] Oturum saatleri kondu: günde 2–3 oturum, her biri 45 dk, aralarda en az 30 dk boşluk (sıfırlama + not tamamlama için)
- [ ] PR #21 dalından (`mvp/day1-narrow-scaffold`) uygulama yerelde derlendi; `flutter pub get && flutter analyze && flutter test` çalıştırıldı, sonucu not edildi
- [ ] Uygulama gerçek telefonda baştan sona denendi: bölge seçimi, takvim/tatiller, evrak ekleme, e-posta onay akışı
- [ ] Aynı cihaz hazır (veya uzaktan oturum için ekran paylaşımı bağlantısı test edildi)
- [ ] Cihaz şarjı dolu, şarj aleti yanında, bildirimler sessize alındı, ekran kilidi oturum boyunca kapanmayacak şekilde ayarlandı
- [ ] Kayıt onayı metni hazır (yazdırılmış veya telefonda imzalanabilir/okunabilir)
- [ ] Senaryo kartları ve puanlama tablosu (`dogrulama-puanlama.csv`) açık/hazır
- [ ] Süre ölçmek için kronometre hazır
- [ ] Kapsam dışı listesi duvarda: ödeme, sohbet, alışveriş/görevler, fotoğraf paylaşımı, çoklu aile, iOS — yeni fikir oraya gider, oturumda tartışılmaz
- [ ] Sıfırlama adımları (aşağıda) bir kez prova edildi ve çalıştığı görüldü

---

## 4. Kurulum ve oturumlar arası sıfırlama

Her katılımcı aynı başlangıç noktasından başlamalı; aksi halde süreler karşılaştırılamaz.

**Kurulum (ilk oturumdan önce):**

1. Uygulamayı PR #21 dalından aynı cihaza kur. Her oturumda aynı cihazı kullan; uzaktan oturumda katılımcı kendi telefonuna kurmaz, ekran paylaşımıyla senin cihazını görür/kullanır.
2. Uygulamayı aç, giriş yap (demo hesabı kullanılıyorsa her oturumda aynı hesap).
3. Başlangıç durumunu doğrula: bölge henüz seçilmemiş (ilk açılışta bölge seçimi çıkıyor), takvimde kullanıcı evrağı/e-postadan eklenmiş etkinlik yok, e-posta önerileri ilk hâlinde.

**Her oturumdan sonra sıfırla:**

1. Eklenen belediye evrağını sil (veya uygulama verisini temizle).
2. Onaylanan/reddedilen e-posta önerilerini ilk hâline getir.
3. Eklenen ek kapalı gün varsa kaldır.
4. Bölge seçimini sıfırla; bir sonraki katılımcı bölgeyi kendisi seçmeli.
5. Uygulamayı kapatıp açarak başlangıç durumunu gözle doğrula.

> Not: Uygulama telefonda henüz çalıştırılmadığı için sıfırlamanın en güvenilir yolu (uygulama verisini temizleme / yeniden kurma / uygulama içi silme) ilk cihaz denemesinde belirlenmeli ve buraya not edilmelidir. Prova etmediğin sıfırlama yöntemine oturum günü güvenme.

---

## 5. Oturum akışı — 45 dakika, sesli düşünme

| Süre | Bölüm |
|---|---|
| 0–5 dk | Karşılama, kayıt onayı, “uygulamayı değil, uygulamayı test ediyoruz; takıldığın yer senin hatan değil, bizim verimiz” |
| 5–8 dk | Kısa bağlam soruları: çocuğun okulu hangi toplulukta, tatilleri/evrakları bugün nasıl takip ediyorsun? (Yönlendirme yapma, sadece dinle ve not al.) |
| 8–13 dk | Senaryo 1 — Okul tatilleri |
| 13–23 dk | Senaryo 2 — Kimlik yenileme evrağı |
| 23–33 dk | Senaryo 3 — E-postadan takvime |
| 33–40 dk | Yararlılık puanı (1–5) ve kapanış soruları |
| 40–45 dk | Serbest yorum, teşekkür, kayıt/nottan silinmesini istediği bir şey var mı diye sor |

Üç senaryo herkese aynı, aynı sırayla okunur. Senaryo kartındaki metni aynen oku; ek açıklama yapma.

**Sesli düşünme yönergesi (oturum başında söyle):**

> “Kullanırken aklından geçenleri sesli söylemeni rica edeceğim: ne arıyorsun, ne bekliyorsun, neye şaşırdın. Sessiz kalırsan ‘şu an ne düşünüyorsun?’ diye sorabilirim; bu bir sınav değil.”


---

## 6. Kolaylaştırıcı kuralları — ne söyle, ne söyleme

**Söyle:**

- “Takıldığın yer senin hatan değil; tam da bunu görmek için buradayız.”
- Sessizlikte: “Şu an ne düşünüyorsun?” / “Ne olmasını bekliyordun?”
- Katılımcı bir şeyi yanlış anlarsa düzeltmeden önce not al; yanlış anlama da veridir.
- Yardım isterse önce bekle. Yardım kaçınılmazsa en küçük ipucunu ver, **yardım sayısını puanlama tablosuna işle** ve senaryoyu “yardımlı tamamlandı” say.
- Kapanış cevaplarını aynen yaz; yorumlama, özetleme, güzelleştirme.

**Söyleme:**

- “Şuraya bas”, “o buton orada”, “aslında çok kolay” — yönlendirme, senaryoyu geçersiz kılar.
- “Bu özellik yakında gelecek”, “Gmail de bağlanacak, merak etme” — olmayan şeyi vaat etme; bilinen sınırları Bölüm 1'deki gibi söyle.
- “Beğendin mi?” gibi onay bekleyen sorular. Onun yerine: “Bu, haftalık hayatında işine yarar mı?” (1–5 puan) ve kapanış soruları.
- Fiyatı sen açma. Katılımcı kendiliğinden fiyat / “ne zaman çıkar?” sorarsa aynen not al — bu, karar kapılarından biridir. Kapanışta soracağın “Bunun için ayda ne öderdin?” sorusu bundan ayrıdır.
- Katılımcının kişisel evrak/e-posta bilgisini isteme; senaryolar test verisiyle yapılır.

**Gmail tereddüdü olursa:**

1. Savunma yapma, ikna etmeye çalışma. Önce dinle.
2. Ekrandaki cümleyi göster: “E-postanız saklanmaz, sadece tarih önerilir.” Ve test e-postası etiketini göster: bu oturumda gerçek e-postasına dokunulmuyor.
3. Nedeni **tek cümleyle, katılımcının kendi kelimeleriyle** puanlama tablosuna yaz. MVP kapsamına göre bu, ürünün en değerli verisi olabilir.
4. Tereddüt senaryoyu durduruyorsa zorlama; senaryoyu “tamamlanmadı — Gmail tereddüdü” olarak işaretle ve kapanış sorularına geç.

---

## 7. Senaryo kartları

Her kartı katılımcıya aynen oku. Süreyi kartı okumayı bitirdiğin anda başlat.

### Kart 1 — Okul tatilleri

> **“Çocuğunun okulunun bu yılki tatillerini bul ve bir sonraki tatile kaç gün kaldığını söyle.”**

- **Başarı ölçüsü:** Yardımsız, 1 dk içinde; bölge seçimini doğru yapar.
- **Doğru sayılan:** Kendi topluluğunu (Flaman/Fransız) seçer, tatilleri takvimde görür, sıradaki tatile kalan gün sayısını söyler.
- **Not al:** Bölgeyi ilk seferde doğru seçti mi? “Sıradaki tatil” kartını kendiliğinden buldu mu? Süre ve yardım sayısı.

### Kart 2 — Belediye evrağı

> **“Kimlik yenileme evrağın geldi, son tarihi 3 hafta sonra. Evrağı ekle ve hatırlatma kur.”**

- **Başarı ölçüsü:** Yardımsız, 2 dk içinde; belgeler listesini açıp bakar.
- **Doğru sayılan:** Kimlik yenileme şablonunu bulur, gerekli belgeler listesini açar, son tarihi bugünden 3 hafta sonrası olarak girer, hatırlatmayla ekler.
- **Not al:** Şablonu ne kadar sürede buldu? Belgeler listesine baktı mı, yoksa atladı mı? “Resmi bilgi değildir” uyarısını fark etti mi? Süre ve yardım sayısı.
- **Hazırlık:** Oturumdan önce “bugünden 3 hafta sonrası” tarihini hesapla ve karta not et; katılımcı tarihi sorarsa senaryodaki gibi “3 hafta sonra” de, tarihi sen verme.

### Kart 3 — E-postadan takvime

> **“Okuldan veli toplantısı e-postası geldi. Bunu takvimine ekle.”**

- **Başarı ölçüsü:** Öneriyi bulur, tarihi kontrol eder, onaylar; 20 sn hedefi.
- **Doğru sayılan:** E-posta önerisini bulur, çıkarılan tarih/saati kontrol eder, onaylar ve etkinliğin takvimde göründüğünü görür.
- **Not al:** Öneriyi kendiliğinden buldu mu? Tarihi onaylamadan önce kontrol etti mi, yoksa körü körüne mi onayladı? “Bu bir etkinlik değil” seçeneğini fark etti mi? Süre ve yardım sayısı.
- **Dürüstlük notu:** Bu senaryo test e-postalarıyla yapılır; katılımcı sorarsa Bölüm 1'deki gibi açıkla, canlı Gmail varmış gibi davranma.

---

## 8. Kayıt onayı — okunacak/imzalanacak metin

> **FamilyHub test oturumu — kayıt onayı**
>
> Bu oturumda FamilyHub uygulamasının erken bir sürümünü deneyeceksiniz. Amaç sizi değil, uygulamayı test etmektir; doğru ya da yanlış cevap yoktur.
>
> Oturum yaklaşık 45 dakika sürer. İzninizle oturumun sesini/ekranını kaydedeceğiz ve not alacağız. Kayıt ve notlar yalnızca uygulamayı iyileştirmek için kullanılacak, üçüncü kişilerle paylaşılmayacaktır.
>
> Bu testte gerçek e-postanıza dokunulmaz; örnek/test e-postaları kullanılır ve e-posta içeriğiniz saklanmaz. Sizden kişisel evrak bilgisi istenmez.
>
> İstediğiniz anda, sebep göstermeden oturumu durdurabilir ve kaydın silinmesini isteyebilirsiniz. Bu durumda kayıt ve notlarınız silinir.
>
> Katılım tamamen gönüllüdür.
>
> ☐ Okudum, anladım ve oturumun kaydedilmesine izin veriyorum.
>
> Ad Soyad: ______________________  Tarih: ____________  İmza: ______________________

Sözlü onay alınırsa (uzaktan oturum): metni oku, katılımcının “kabul ediyorum” dediği anı kayda geçir ve puanlama tablosunun not alanına “sözlü onay alındı + tarih/saat” yaz.

---

## 9. Katılımcı bulma mesajı — şablon (gönderme, sadece şablon)

> Merhaba [İsim], ben Mustafa. Belçika'da yaşayan Türkçe konuşan aileler için bir uygulama geliştiriyorum: okul tatilleri, belediye evrakları ve okuldan/belediyeden gelen e-postalardaki tarihleri tek takvimde topluyor.
>
> 5 ebeveynle 45 dakikalık kısa bir test yapıyorum; uygulamayı denemen ve aklından geçenleri sesli söylemen yeterli. Doğru/yanlış yok, uygulamayı test ediyoruz, seni değil. Gerçek e-postana dokunulmuyor, örnek e-postalar kullanılıyor.
>
> [Gün/saat seçenekleri] sana uyar mı? [Yer / uzaktan bağlantı] üzerinden yapabiliriz. Katılmak istersen kayıt onayı metnini önceden göndereyim.
>
> Teşekkürler!

Kullanırken: köşeli yerleri doldur, tek tek kişiye gönder, toplu mesaj atma. Yakın aileye gönderme. Reddedeni ikna etmeye çalışma; reddetme nedeni kendiliğinden söylenirse not al.


---

## 10. Puanlama tablosu

Her senaryoda topla: tamamlandı mı, süre, yardım sayısı, takıldığı ekran. Tek soruluk puan (1–5): **“Bu, haftalık hayatında işine yarar mı?”** Kapanış soruları: **“Bunun için ayda ne öderdin?”** ve **“Bunu kime önerirdin?”** — cevaplar aynen not edilir, yorumlanmaz. Gmail bağlantısında tereddüt eden olursa nedeni tek cümleyle yazılır.

Aynı tablo doldurulabilir hâliyle `dogrulama-puanlama.csv` dosyasında.

### Senaryo sonuçları

| Katılımcı | Senaryo | Tamamlandı mı? (yardımsız / yardımlı / hayır) | Süre (sn) | Yardım sayısı | Takıldığı ekran / not |
|---|---|---|---:|---:|---|
| K1 | 1 — Okul tatilleri |  |  |  |  |
| K1 | 2 — Kimlik yenileme evrağı |  |  |  |  |
| K1 | 3 — E-postadan takvime |  |  |  |  |
| K2 | 1 — Okul tatilleri |  |  |  |  |
| K2 | 2 — Kimlik yenileme evrağı |  |  |  |  |
| K2 | 3 — E-postadan takvime |  |  |  |  |
| K3 | 1 — Okul tatilleri |  |  |  |  |
| K3 | 2 — Kimlik yenileme evrağı |  |  |  |  |
| K3 | 3 — E-postadan takvime |  |  |  |  |
| K4 | 1 — Okul tatilleri |  |  |  |  |
| K4 | 2 — Kimlik yenileme evrağı |  |  |  |  |
| K4 | 3 — E-postadan takvime |  |  |  |  |
| K5 | 1 — Okul tatilleri |  |  |  |  |
| K5 | 2 — Kimlik yenileme evrağı |  |  |  |  |
| K5 | 3 — E-postadan takvime |  |  |  |  |

### Kapanış cevapları (aynen yaz)

| Katılımcı | Yararlılık puanı (1–5) | “Bunun için ayda ne öderdin?” | “Bunu kime önerirdin?” | Kendiliğinden fiyat / “ne zaman çıkar?” sordu mu? | Gmail tereddüdü nedeni (tek cümle) |
|---|---:|---|---|---|---|
| K1 |  |  |  |  |  |
| K2 |  |  |  |  |  |
| K3 |  |  |  |  |  |
| K4 |  |  |  |  |  |
| K5 |  |  |  |  |  |

**Özet hesabı (14. gün):**

- Üç senaryoyu da yardımsız bitiren katılımcı sayısı: ___ / 5
- Ortalama yararlılık puanı: ___ / 5
- Kendiliğinden fiyat / “ne zaman çıkar?” soran katılımcı sayısı: ___ / 5

---

## 11. Karar kapıları — 14. gün (MVP kapsamından aynen)

**Devam et, eğer:**

- 5 kişiden en az 3'ü üç senaryoyu da yardımsız bitirir,
- Ortalama yararlılık puanı 4 ve üzeridir,
- En az 2 kişi kendiliğinden fiyat / “ne zaman çıkar?” sorar.

Sonraki adım: bekleme listesi + fiyat testi (aylık küçük abonelik varsayımı ile).

**Pivot et veya dur, eğer:**

- Senaryolar bitiyor ama puan 3'ün altındaysa: acı gerçek değil, özellik yanlış — görüşme notlarından tek işe daral.
- E-posta senaryosu herkeste takılıyorsa: o işi kes, iki işle devam et.
- Kimse fiyat sormuyorsa: ürünü değil, kitleyi sorgula.

Kararı eşiklere göre ver; tek bir katılımcının coşkusuna veya tek bir kötü oturuma göre değil. Bulguları 14. günde tek sayfada topla: özet hesabı, senaryo başına takılan ekranlar, kapanış cevaplarından aynen alıntılar, Gmail tereddüt nedenleri ve karar (devam / pivot / dur) ile gerekçesi.

---

## 12. Oturum günleri kuralları (12–13. gün)

- Günde 2–3 oturum, her biri 45 dk.
- Oturum arası sadece kırıcı hata düzeltilir, özellik eklenmez.
- Her oturumdan sonra cihazı Bölüm 4'e göre sıfırla ve puanlama tablosunu o gün tamamla; notları ertesi güne bırakma.
- Bir katılımcı gelmezse yerine yakın aileden birini koyma; oturumu yeniden planla veya 4 kişiyle karar verirken bunu kararda açıkça belirt.
