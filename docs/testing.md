# Sinov hujjati (docs/testing.md)

Bu hujjat Duplicati (2.4.1.2-stable, Docker) zaxiralash tizimining haqiqatda o'tkazilgan sinovlarini qayd etadi.
Maxfiy qiymatlar (UI paroli, sozlamalar kaliti, zaxira passphrase) bu yerga yozilmagan.

Belgilar: ✅ bajarildi va tasdiqlandi | ❌ muvaffaqiyatsiz | ⏭ bajarilmadi

> **Muhim farq:** Sinov to'liq avtomatlashtirilgan tarzda **REST API orqali** o'tkazildi (Web UI brauzerda ochilmadi).
> Shuning uchun "Course Project Backup" UI ustasi (wizard) orqali emas, API orqali yaratildi. Sozlamalar UI dagiga
> imkon qadar mos qilindi (pastdagi "API va UI o'rtasidagi farqlar" bo'limiga qarang).

## 1. Sinov muhiti

| Parametr | Qiymat |
|---|---|
| OT | Windows 11, Git Bash + PowerShell |
| Docker | Engine 29.10.2 |
| Image | `duplicati/duplicati:2.4.1.2-stable` (Duplicati `2.4.1.2_stable_2026-11-30`) |
| Web UI | `127.0.0.1:8200` |
| Manba | `source-data/` (konteynerda `/source-data`, `:ro`) — `test-data/` nusxasi, 15 fayl |
| Maqsad | `backups/` (konteynerda `/backups`, `file:///backups`) |
| Tiklash | `export/` (konteynerda `/export`) |
| Zaxira nomi | Course Project Backup |

## 2. Ssenariylar va natijalar

| # | Ssenariy | Kutilgan natija | Haqiqiy natija | Holat |
|---|---|---|---|---|
| 1 | `docker compose config` (`.env`siz) | `DUPLICATI_UI_PASSWORD`/`DUPLICATI_SETTINGS_KEY` yo'qligi haqida xato | Aynan shunday xato chiqdi (majburiy o'zgaruvchilar ishlayapti) | ✅ |
| 2 | `docker compose config -q` (vaqtinchalik `.env` bilan) | Xatosiz, exit 0 | exit 0 | ✅ |
| 3 | `docker compose up -d` | Image yuklanadi, konteyner ishga tushadi | Konteyner `Up`, jurnal: "Server has started and is listening on *, port 8200" | ✅ |
| 4 | UI javobi | `http://127.0.0.1:8200/` HTTP 200 | HTTP 200 | ✅ |
| 5 | Port faqat localhost'ga bog'langan | `docker port` -> `127.0.0.1:8200` | `8200/tcp -> 127.0.0.1:8200` (`0.0.0.0` yo'q) | ✅ |
| 6 | Manba katalog read-only | Konteyner ichidan `/source-data` ga yozib bo'lmaydi | `touch: ... Read-only file system` | ✅ |
| 7 | AES-256 shifrlangan zaxira yaratish (API) | Backup ID qaytadi, sozlamalar saqlanadi | `ID=1`; sozlamalar: `encryption-module=aes`, `compression-module=zip`, `keep-time=7D`, maqsad `file:///backups`, manba `/source-data/`, kunlik jadval (`Repeat=1D`) | ✅ |
| 8 | 1-zaxira (to'liq) | 15 fayl qo'shiladi, xatosiz | Added 15, Modified 0, Deleted 0, Examined 15, hajm 63 406 bayt; yuklandi 76 327 bayt (3 fayl); Success, 0 xato, 0 ogohlantirish | ✅ |
| 9 | Manbani o'zgartirish | 2 qo'shish, 1 o'zgartirish, 1 o'chirish | Hostda bajarildi (yangi 2 fayl, `kirish.txt` ga qator qo'shildi, `xodimlar-test.csv` o'chirildi) | ✅ |
| 10 | 2-zaxira — inkremental | Faqat o'zgarganlar yuklanadi | Added 2, Modified 1, Deleted 1; Examined 16, **Opened 3** (qolgan 13 tegilmadi); yuklandi **7 287 bayt** (1-zaxirada 76 327); yangi dblock **2 525 bayt** (1-dblock 70 717 bayt) | ✅ |
| 11 | Versiyalar ro'yxati | 2 ta versiya | Version 0 (21:54:14 +05), Version 1 (21:53:49 +05) | ✅ |
| 12 | `/backups` ichida `.aes` fayllar | Hamma fayl `.aes` | 6 fayl: 2 `dlist`, 2 `dblock`, 2 `dindex` — hammasi `*.zip.aes`; tozalangan `.zip` yo'q | ✅ |
| 13 | AES sarlavhasi | Fayl boshi `AES` (0x41 0x45 0x53) | Hamma 6 faylning birinchi 4 bayti `41455302` ("AES" + versiya 2) | ✅ |
| 14 | Ochiq matn yo'qligi | Test so'zlari `grep` bilan topilmaydi | `OLMAXONSINOV_TEST_SOZI`, `KULRANG_BULUT_42`, `YANGI_SOZ_777`, `Salom`, `Lorem`, `yanvar`, `PK` — `/backups` da 0 ta moslik. Nazorat: manba faylda `grep` so'zni topdi | ✅ |
| 15 | Restore -> `/export` (asl joyga emas), oxirgi versiya | 16 fayl tiklanadi | 16 fayl `export/` ga tiklandi | ✅ |
| 16 | `compare.sh` va `compare.ps1` (manba vs `export/`) | Hamma SHA-256 mos | Ikkalasi ham: Bir xil 16, Farqli 0, Yo'q 0, Ortiqcha 0, exit 0 | ✅ |
| 17 | Skript salbiy sinovi (buzilgan nusxa) | Farq aniqlanadi, exit 1 | 1 ta farqli, 1 ta yo'q, 1 ta ortiqcha fayl topildi; ikkala skriptda exit 1 | ✅ |
| 18 | Eski versiyani tiklash (Version 1 -> `export/v1`) | Asl `test-data` bilan mos | `compare.sh test-data export/v1`: Bir xil 15, Farqli 0 — mos | ✅ |
| 19 | `docker compose restart` | Konteyner qayta ishga tushadi, UI javob beradi | `Up`, HTTP 200, port yana `127.0.0.1:8200` | ✅ |
| 20 | Restartdan keyin konfiguratsiya | Zaxira vazifasi, jadval, versiyalar saqlanib qoladi | Vazifa bor (aes, 7D, zip, `/source-data/`), jadval bor (`1D`, keyingi ishga tushish 2026-12-23T21:00Z), passphrase saqlangan, 2 versiya ko'rinadi | ✅ |
| 21 | `docker compose down` (config/backups o'chirilmaydi) | Konteyner va tarmoq o'chadi, papkalar qoladi | Konteyner o'chdi; `backups/` da 6 fayl, `config/` qoldi | ✅ |
| 22 | Jadval bo'yicha avtomatik ishga tushish | Belgilangan vaqtda zaxira o'zi ishlaydi | Kuzatilmadi (keyingi ishga tushish ertaga 02:00 Toshkent vaqti bilan; vaqt kutilmadi) | ⏭ |
| 23 | Retention (7D) eski versiyalarni o'chirishi | 7 kundan eski versiyalar tozalanadi | Tekshirilmadi: barcha versiyalar bir necha daqiqalik | ⏭ |
| 24 | Noto'g'ri passphrase bilan tiklash rad etilishi | Xato | Tekshirilmadi | ⏭ |
| 25 | Web UI'da qo'lda bajariladigan qadamlar (login, wizard, Restore sahifasi) | UI orqali ham bir xil natija | Brauzerda bajarilmadi (pastdagi "Qo'lda qadamlar" bo'limi) | ⏭ |
| 26 | Konteyner "healthy" holati | `docker ps` da `healthy` | `docker-compose.yml` da `healthcheck` aniqlanmagan, shuning uchun faqat `Up` + HTTP 200 tekshirildi | ⏭ |

## 3. Foydalanilgan buyruqlar (maxfiy qiymatlarsiz)

```bash
# 1-2. Konfiguratsiyani tekshirish
docker compose config -q                     # .env yo'q: xato kutiladi
# .env: cp .env.example .env  va qiymatlarni tasodifiy kuchli qiymatlar bilan almashtirish
docker compose config -q                     # endi exit 0

# 3. Ishga tushirish va tekshirish
docker compose up -d
docker ps --filter name=duplicati --format '{{.Status}}'
docker port duplicati                        # 8200/tcp -> 127.0.0.1:8200
curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8200/
docker exec duplicati touch /source-data/x   # Read-only file system

# manba tayyorlash
python scripts/generate-images.py test-data/images
cp -r test-data/. source-data/

# 9. Manbani o'zgartirish
echo "yangi qator" >> source-data/documents/kirish.txt
# + 2 ta yangi fayl qo'shish, reports/xodimlar-test.csv ni o'chirish

# 12-14. Shifrni tekshirish
ls backups/                                  # *.zip.aes
for f in backups/*.aes; do head -c 4 "$f" | xxd -p; done        # 41455302
grep -c -a "OLMAXONSINOV_TEST_SOZI" backups/*.aes                # 0

# 16-18. Solishtirish
bash scripts/compare.sh source-data export
powershell -File scripts/compare.ps1 -Source source-data -Restored export

# 19, 21
docker compose restart
docker compose down
```

### Duplicati REST API (2.4.1.2) — sinovda ishlatilgan chaqiruvlar

Barcha so'rovlar `http://127.0.0.1:8200` ga yuborildi; avval token olinadi, keyin `Authorization: Bearer <token>` yuboriladi.

| Maqsad | Chaqiruv |
|---|---|
| Login | `POST /api/v1/auth/login` tanasi `{"Password":"<UI paroli>"}` -> `{"AccessToken":..., "RefreshNonce":...}` |
| Zaxira yaratish | `POST /api/v1/backups` tanasi `{"Backup":{Name, TargetURL, Sources, Settings[], Filters, Metadata}, "Schedule":{Repeat, Time, Tags}}` -> `{"ID":"1"}` |
| Zaxira sozlamalari | `GET /api/v1/backup/1` (ro'yxat `GET /api/v1/backups` da `Settings` bo'sh keladi) |
| Ishga tushirish | `POST /api/v1/backup/1/run` |
| Holat | `GET /api/v1/serverstate` |
| Hisobot/jurnal | `GET /api/v1/backup/1/log?pagesize=N` (`Type":"Result"` yozuvida `AddedFiles`, `ModifiedFiles`, `DeletedFiles`, `ExaminedFiles`, `OpenedFiles`, `BackendStatistics.BytesUploaded`) |
| Versiyalar | `GET /api/v1/backup/1/filesets` |
| Tiklash | `POST /api/v1/backup/1/restore` tanasi `{"time":"<versiya vaqti>","restore_path":"/export","overwrite":false,"permissions":false}` |

Zaxira sozlamalari (`Settings`): `passphrase` (qiymati maxfiy), `encryption-module=aes`, `compression-module=zip`,
`zip-compression-level=9`, `dblock-size=50mb`, `blocksize=100kb`, `keep-time=7D`.
Jadval: `Repeat=1D`, `Time` = keyingi 02:00 Toshkent vaqti (UTC da 21:00).

## 4. API va UI o'rtasidagi farqlar (halol qayd)

- Zaxira UI ustasi orqali emas, API orqali yaratildi. UI ustasi boshqa standart qiymatlar qo'yishi mumkin; UI'da qo'lda yaratilganda
  `docs/backup-configuration.md` dagi qadamlarga amal qiling.
- Sinov uchun `blocksize=100kb` qo'lda berildi (kichik fayllarda blok darajasidagi deduplikatsiya yaxshi ko'rinishi uchun). Bu UI standartini
  ifodalamaydi; haqiqiy foydalanishda bu parametrni o'zgartirish shart emas.
- Retention API'da `keep-time=7D` sifatida berildi (UI'dagi "Keep backups for 7 days" ga mos bo'lishi kutiladi, lekin UI'da tekshirilmadi). "Smart backup retention" ishlatilmadi.
- Jadval API'da `Repeat=1D` va `Time` bilan berildi; jadvalning ish vaqti kuzatilmadi (#22).
- Tiklashda `paths: ["/source-data/"]` filtri bilan so'rov yuborilganda Duplicati **hech narsa tiklamadi** va ogohlantirish berdi
  (`NoFilesOrFoldersRestored`). `paths` bermasdan yuborilganda hamma fayl tiklandi. Fayllar `/export/<katalog>/...` ko'rinishida
  (umumiy prefiks `/source-data/` olib tashlangan holda) joylashadi — `compare.sh` shunga moslangan.
- Duplicati API hujjatini (docs.duplicati.com) men bu sinovda o'qimadim; API shakllari serverga to'g'ridan-to'g'ri so'rov yuborib, tajriba yo'li bilan aniqlandi.

## 5. Qo'lda (UI orqali) bajarilishi kerak bo'lgan qadamlar

Quyidagilar brauzerda bajarilmadi — kurs ishini topshirishdan oldin bir marta qo'lda tekshiring:

1. `http://127.0.0.1:8200` ni brauzerda ochib, `.env` dagi `DUPLICATI_UI_PASSWORD` bilan kirish.
2. "Add backup" ustasi orqali zaxira yaratish (AES-256, `/source-data`, `/backups`, kunlik jadval, 7 kun saqlash) va skrinshot olish.
3. "Run now" bilan ishga tushirib, UI'dagi "Last successful backup" va hajmni kuzatish.
4. "Restore" sahifasida "Pick location" -> `/export` tanlab tiklash, so'ng `scripts/compare.sh` ishga tushirish.
5. Jadval bo'yicha kunlik avtomatik ishga tushishni (ertasi kuni) tasdiqlash.

## 6. Qayta ishga tushirish uchun eslatmalar

- Zaxira passphrase'i yo'qolsa, `backups/` dagi ma'lumotlarni tiklab bo'lmaydi. Sinov passphrase'i repoga yozilmadi (faqat repodan tashqaridagi
  vaqtinchalik fayl); shuning uchun shu sinovda yaratilgan `backups/` nusxalari faqat namuna sifatida qaraladi.
- `source-data/` — ish katalogi; uni Git'ga qo'shmang. Ma'lumot manbai `test-data/`.
- Tiklangan fayllar `export/` ichida root egaligida bo'lishi mumkin (konteyner root sifatida yozadi); Windows'da bu muammo tug'dirmadi.
