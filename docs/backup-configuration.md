# Zaxiralash vazifasini sozlash (Web UI)

Bu hujjatda Duplicati Web UI orqali **Course Project Backup** vazifasi bosqichma-bosqich sozlanadi. Muhit (Docker, `docker-compose.yml`) tayyor deb hisoblanadi; o'rnatish uchun `docs/installation.md` ga qarang.

> **Eslatma (versiya):** Image `duplicati/duplicati:2.4.1.2-stable`. 2.4.x da sehrgar (wizard) tartibi: **Basic configuration -> Source data -> Storage destination -> Schedule -> Retention and miscellaneous**. 2.4.0.1 dan oldin Source va Destination o'rni teskari edi (manba: docs.duplicati.com, "Set up a backup in the UI"). Quyidagi tugma/yorliq nomlari rasmiy hujjatlardan olingan; kichik farqlar bo'lishi mumkin, shubhali joylar **[tekshirilmagan]** deb belgilangan.

## 0. Konteyner kataloglari

| Konteyner ichida | Hostda | Vazifasi |
|---|---|---|
| `/source-data` | `./source-data` (read-only, `:ro`) | Zaxiralanadigan fayllar |
| `/backups` | `./backups` | Shifrlangan zaxira fayllari (destination) |
| `/data` | `./config` | Duplicati konfiguratsiyasi va lokal bazasi |
| `/export` | `./export` | Tiklangan fayllar uchun alohida katalog |

## 1. Web UI ga kirish

1. Konteyner ishlayotganini tekshiring: `docker compose ps`.
2. Brauzerda `http://localhost:8200` ni oching (port faqat `127.0.0.1` ga bog'langan, tashqaridan kirib bo'lmaydi).
3. UI paroli so'ralsa, `.env` dagi `DUPLICATI_UI_PASSWORD` qiymatini kiriting (qiymat hujjatga yozilmaydi).
4. Bosh sahifada **Add backup** -> **Add a new backup** ni tanlang.

## 2. Basic configuration (umumiy sozlamalar va shifrlash)

| Maydon | Qiymat |
|---|---|
| Name | `Course Project Backup` |
| Description | ixtiyoriy, masalan `Kurs loyihasi: AES-256 shifrlangan incremental zaxira` |
| Encryption | **AES-256 encryption, built in** (aniq yorliq UI da biroz farq qilishi mumkin **[tekshirilmagan]**) |
| Passphrase | `<KUCHLI_PAROL>` (placeholder; haqiqiy parolni faqat UI ga kiriting, hujjatga yozmang) |

### Kuchli parol qoidalari

- **Uzunligi:** kamida 20 belgi (ideal 24+), katta/kichik harf, raqam va belgilar aralash. UI dagi parol generatori va kuchlilik ko'rsatkichidan (strength meter) foydalaning.
- **Parol menejeri:** parolni parol menejerida (masalan Bitwarden, KeePassXC) yarating va saqlang; oddiy matn faylga yozmang.
- **Yo'qolsa tiklab bo'lmaydi:** parol yo'qolsa zaxira ma'lumotlarini hech kim, shu jumladan Duplicati ham, qayta ochib bera olmaydi. Rasmiy hujjat ham buni ogohlantiradi.
- **Parolni kodga, `docker-compose.yml` ga yoki Git'ga yozmang.** Zaxira paroli compose/`.env` da talab qilinmaydi; u faqat Web UI da kiritiladi va Duplicati konfiguratsiyasida saqlanadi. `.env` Git'ga qo'shilmaydi (`.env.example` da faqat placeholder bor).
- **Parolning zaxira nusxasi alohida joyda:** parol menejeridan tashqari, zaxira fayllari bilan **bir joyda bo'lmagan** xavfsiz joyda (masalan seyfdagi qog'oz yoki boshqa shifrlangan saqlagich) ham bo'lsin. Aks holda disk buzilsa, zaxira va parol birga yo'qoladi.
- **Konfiguratsiyani eksport qilsangiz** (**More actions** -> **Export**), eksport faylini ham parolni ham alohida saqlang va Git'ga qo'shmang. Eksport faylida parol bo'lishi mumkin **[tekshirilmagan]**.

### Shifrlash haqida (rasmiy hujjatdan)

- Built-in AES - AES Crypt formatining C# porti; har bir zaxira fayli (volume) alohida tasodifiy kalit (FEK) bilan shifrlanadi va HMAC imzosi bilan himoyalanadi (o'zgartirishdan himoya).
- 2.4 da AES Crypt v2 formati standart; `--aes-version=3` bilan v3 (kuchliroq kalit hosil qilish) yoqiladi. Bu loyihada standart qoldiriladi.
- Kalit uzunligining aynan 256 bit ekani "Encryption Algorithms" sahifasida aniq yozilmagan; "AES-256" nomi UI dagi variant nomidan olinadi **[tekshirilmagan]**.

## 3. Source data (manba)

1. Fayl daraxtidan `/source-data` ni toping va belgilang. Papkani belgilash ichidagi barcha fayl va pastki papkalarni qamrab oladi.
2. Daraxtda ko'rinmasa, yo'lni qo'lda `/source-data` deb kiriting **[qo'lda kiritish maydoni mavjudligi tekshirilmagan]**.
3. Keraksizlarini belgidan oling yoki **Filters** orqali istisno qiling (ixtiyoriy).
4. **Continue**.

Manba konteynerga `:ro` ulangani uchun Duplicati uni o'zgartira olmaydi; bu xavfsiz. Test fayllarni hostda `./source-data` ga qo'ying: `cp -r test-data/. source-data/` (qarang `docs/test-data.md`).

## 4. Storage destination (saqlash joyi)

1. Storage type: **Local folder or drive**.
2. Folder path: `/backups` (har bir vazifa uchun alohida papka; bu loyihada bitta vazifa bor).
3. **Test now** tugmasini bosing. Papka bo'sh bo'lsa, tasdiqlash so'rovi chiqishi mumkin; tasdiqlang.
4. **Continue**.

Muvaffaqiyatli bo'lsa, hostdagi `./backups` da faqat shifrlangan fayllar paydo bo'ladi.

## 5. Schedule (jadval)

1. Built-in scheduler ni yoqing (avtomatik ishga tushirish).
2. Takrorlash: **har kuni** (1 kun).
3. Vaqt: masalan `02:00` (tunda, yuklama kam).
4. **Continue**.

Vaqt mintaqasi: compose da `TZ=Asia/Tashkent` (standart) berilgan. Duplicati hujjatlarida jadval vaqt mintaqasi aniq yozilmagan **[tekshirilmagan]**; birinchi avtomatik ishga tushishni kuzatib tasdiqlang.

**Konteyner qayta ishga tushganda:** compose da `restart: unless-stopped` bor, shuning uchun konteyner xatodan yoki host qayta yuklanishidan keyin o'zi ko'tariladi. Konfiguratsiya `./config` (`/data`) da saqlangani uchun jadval yo'qolmaydi. Rasmiy hujjatga ko'ra, o'tkazib yuborilgan (missed) zaxira rejalashtirilgan vaqtdan 10 daqiqadan ko'p o'tgan bo'lsa, Duplicati ishga tushgach darhol bajariladi (`--skip-missed-scheduled-backups` bilan o'tkazib yuborish mumkin; bu loyihada ishlatilmaydi).

## 6. Compression (siqish) va qolgan sozlamalar

- Siqish Duplicati da standart holda ishlaydi (zip moduli). Rasmiy hujjatda faqat `--compression-module` (masalan `zip`) ilg'or opsiyasi tilga olingan; UI da alohida yoqish tugmasi borligi va standart qiymat **[tekshirilmagan]**. Aniq belgilash uchun **Advanced options** ga `compression-module = zip` qo'shish mumkin.
- **Remote volume size:** standart qiymatni qoldiring (lokal disk uchun yetarli). Standart son **[tekshirilmagan]**.

## 7. Retention (oxirgi 7 kun)

Maqsad: faqat oxirgi 7 kunlik versiyalar saqlansin, eskilari o'chirilsin.

UI dagi variantlar (hujjat bo'yicha): `Keep all backups`, `Delete backups that are older than`, `Keep a specific number of backups`, `Smart backup retention`, `Custom backup retention`.

- Tavsiya: **`Delete backups that are older than` = `7 Days`**. Bu `--keep-time=7D` ga mos (vaqt formati: `D` kun, `W` hafta, `M` oy, `Y` yil).
- Vazifa shartida "Keep all backups for 7 days" deb yozilgan; rasmiy hujjatda aynan shu nomli yorliq topilmadi, "Delete backups that are older than" shu ma'noni beradi. UI yorlig'i va `--keep-time` ga aniq moslik **[tekshirilmagan]**.
- UI da kerakli variant topilmasa: **Advanced options** -> `keep-time` -> `7D`. Natija bir xil: 7 kundan eski versiyalar o'chiriladi.
- `Smart backup retention` (standart `1W:1D,4W:1W,12M:1M`) bu loyihaga mos emas: u 7 kundan ancha uzoq saqlaydi.
- Eskirgan versiyalar o'chirilgach Duplicati ishlatilmagan bloklarni compaction orqali tozalaydi; shuning uchun `./backups` hajmi darhol kamaymasligi mumkin.

Oxirida **Submit** bosing.

## 8. Incremental zaxiralash qanday ishlaydi

Duplicati tabiatan incremental: birinchi ishga tushirish barcha fayllarni qayta ishlaydi (eng sekin), keyingilari faqat yangi yoki o'zgargan ma'lumotni. Mexanizm (qisqa):

1. Fayllar **bloklarga** bo'linadi, har blok xesh orqali aniqlanadi.
2. Oldin saqlangan blok qayta yozilmaydi (deduplikatsiya); faqat yangi bloklar yangi zaxira fayliga (volume) yoziladi.
3. Har bir ishga tushirish yangi **versiya** (fayllar ro'yxati va ular qaysi bloklardan iboratligi) yaratadi, shuning uchun har bir oldingi holat tiklanishi mumkin.
4. Siqish va shifrlash volume darajasida qo'llanadi.

Batafsil tuzilma (dlist/dblock/dindex) uchun rasmiy "How Backup Works" sahifasi; bu hujjatda to'liq tekshirilmagan.

## 9. Birinchi zaxira va holatni ko'rish

1. Bosh sahifada vazifadagi **Start** tugmasini bosing.
2. Yuqoridagi progress panelida jarayon ko'rinadi (birinchi ishga tushirish eng uzoq).
3. Tugagach, vazifa kartasida oxirgi muvaffaqiyatli zaxira vaqti va holat ko'rinadi **[kartochkadagi aniq matnlar tekshirilmagan]**.
4. Hostda tekshiring:

```bash
ls -la backups/
```

`dblock`, `dindex`, `dlist` nomli fayllar bo'lishi kerak; shifrlangani `.aes` bilan tugaydi **[kengaytma rasmiy hujjatda tasdiqlanmagan; amalda tekshirish `docs/restore.md` da]**.

### Backup tarixi (versiyalar)

- **Restore** bo'limida (yoki vazifadan **Restore** ni bosganda) versiya ro'yxatida har bir zaxira sana/vaqt bilan ko'rinadi.
- Versiyalarni solishtirish: **More actions** -> **Compare versions** -> **From version** va **To version** -> **Compare**.

## 10. Xatoliklarni aniqlash

| Qayerda | Qanday |
|---|---|
| Vazifa kartasi | Oxirgi ishga tushirish muvaffaqiyatsiz bo'lsa, bosh sahifada ko'rsatiladi |
| Vazifa logi | **More actions** -> **Advanced** -> **Log** |
| Umumiy loglar | Chap menyuda **About** -> **Show log** (aniq joylashuv versiyaga qarab farq qilishi mumkin **[tekshirilmagan]**) |
| Fayllarni tekshirish | **More actions** -> **Verify and repair** -> **Verify files**; tugagach natija xabari chiqadi |
| Konteyner logi | `docker compose logs --tail 100 duplicati` |

Tez-tez uchraydigan holatlar:

- **Parol xatosi / decryption xatosi:** parol noto'g'ri; parol menejeridagi qiymatni tekshiring.
- **Folder not found / ruxsat xatosi:** `/backups` konteynerga ulanganini va hostdagi papkaga yozish huquqini tekshiring.
- **Manba bo'sh:** `./source-data` ga fayl qo'yilmagan.
- Lokal baza muammosi: **Verify and repair** -> **Repair** **[tugma nomi tekshirilmagan]**.

## Keyingi qadam

Tiklash va yaxlitlikni tekshirish: [`restore.md`](restore.md). Haqiqiy sinov natijalari: [`testing.md`](testing.md).

## Manbalar

- docs.duplicati.com: "Set up a backup in the UI", "Running a backup", "Retention settings", "Encryption Algorithms", "Scheduling and running backups in order" (2.4.x).
