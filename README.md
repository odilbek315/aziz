# Duplicati bilan shifrlangan incremental zaxiralash

Bu loyiha [Duplicati](https://duplicati.com) yordamida ma'lumotlarni **AES-256 bilan shifrlangan**, **incremental** (faqat o'zgargan qismlarni saqlaydigan) usulda zaxiralashni Docker ichida ko'rsatadigan o'quv kursi uchun tayyorlangan. Konfiguratsiya bitta server (single-server) va BASIC darajasi uchun mo'ljallangan.

## Asosiy imkoniyatlar

- Zaxira nusxalari AES-256 (AESCrypt formati) bilan shifrlanadi.
- Incremental zaxira: birinchi ishga tushirishdan keyin faqat yangi yoki o'zgargan bloklar saqlanadi (deduplikatsiya va siqish bilan).
- Web UI faqat `127.0.0.1:8200` da ochiladi, tashqi tarmoqqa chiqmaydi.
- Zaxiralanadigan ma'lumotlar konteynerga faqat o'qish rejimida (`:ro`) ulanadi.
- Image versiyasi qotirilgan: `duplicati/duplicati:2.4.1.2-stable` (`latest` ishlatilmaydi).

## Texnologiyalar

| Komponent | Tavsif |
|---|---|
| Duplicati `2.4.1.2-stable` | Zaxiralash dasturi (Web UI + server) |
| Docker Engine | Konteynerlash |
| Docker Compose v2 | Xizmatni deklarativ boshqarish (`docker compose`) |
| AES-256 (AESCrypt) | Zaxira fayllarini shifrlash |

## Loyiha tuzilmasi

```text
.
├── docker-compose.yml      # Duplicati xizmati
├── .env.example            # Muhit o'zgaruvchilari namunasi
├── .env                    # Sizning maxfiy qiymatlaringiz (Git'ga qo'shilmaydi)
├── config/                 # Duplicati konfiguratsiyasi va bazasi (-> /data)
├── source-data/            # Zaxiralanadigan ma'lumotlar (-> /source-data, faqat o'qish)
├── backups/                # Shifrlangan zaxira nusxalari (-> /backups)
├── export/                 # Tiklash uchun alohida katalog (-> /export)
└── docs/                   # Batafsil hujjatlar
```

`config/`, `backups/`, `export/` va `.env` `.gitignore` orqali Git'dan chiqarilgan. Konteyner bu kataloglarni ishga tushganda o'zi yaratmasa, Docker ularni host'da yaratadi.

## O'rnatish

Docker va Docker Compose o'rnatilgan bo'lishi kerak. Batafsil: [docs/installation.md](docs/installation.md).

```bash
docker --version
docker compose version
```

## Ishga tushirish

1. Muhit faylini yarating:

   ```bash
   cp .env.example .env
   ```

   Windows PowerShell'da:

   ```powershell
   Copy-Item .env.example .env
   ```

2. `.env` faylini tahrirlab, namuna qiymatlarni **kuchli, noyob qiymatlar** bilan almashtiring:

   ```dotenv
   TZ=Asia/Tashkent
   DUPLICATI_UI_PASSWORD=<kuchli-ui-parol>
   DUPLICATI_SETTINGS_KEY=<uzun-tasodifiy-kalit>
   ```

   Tasodifiy qiymat olish uchun (Linux/macOS/Git Bash):

   ```bash
   openssl rand -base64 32
   ```

   Qiymatlarni parol menejerida saqlang. Ularni Git'ga qo'shmang, chatga yoki skrinshotga tushirmang.

3. Konfiguratsiyani tekshiring (ixtiyoriy, lekin tavsiya etiladi):

   ```bash
   docker compose config --quiet
   ```

   Buyruq xatosiz tugasa, `docker-compose.yml` va `.env` to'g'ri. Eslatma: `--quiet`siz `docker compose config` parollarni ochiq matnda chiqaradi.

4. Ishga tushiring:

   ```bash
   docker compose up -d
   docker compose ps
   ```

5. Holatni tekshiring:

   ```bash
   docker compose logs --tail 50 duplicati
   ```

## Web UI ga kirish

Brauzerda [http://localhost:8200](http://localhost:8200) manzilini oching. Parol sifatida `.env` fayldagi `DUPLICATI_UI_PASSWORD` qiymatidan foydalaning.

UI faqat `127.0.0.1` ga bog'langan, ya'ni boshqa kompyuterlardan ochilmaydi. Masofadan kerak bo'lsa, SSH tunnel ishlating:

```bash
ssh -L 8200:127.0.0.1:8200 user@server
```

Zaxira topshirig'ini (backup job) UI orqali sozlash: [docs/backup-configuration.md](docs/backup-configuration.md).

## Konteyner ichidagi yo'llar

| Konteyner | Host | Rejim | Vazifasi |
|---|---|---|---|
| `/source-data` | `./source-data` | faqat o'qish (`ro`) | Zaxiralanadigan ma'lumot |
| `/backups` | `./backups` | o'qish/yozish | Shifrlangan zaxira (UI'da manzil sifatida shu yo'l ko'rsatiladi) |
| `/data` | `./config` | o'qish/yozish | Duplicati konfiguratsiyasi va bazasi |
| `/export` | `./export` | o'qish/yozish | Tiklangan fayllar uchun |

## Boshqarish buyruqlari

```bash
docker compose ps                    # holat
docker compose logs -f duplicati     # loglarni kuzatish
docker compose restart duplicati     # qayta ishga tushirish
docker compose down                  # to'xtatish (ma'lumotlar host'da qoladi)
docker compose pull && docker compose up -d   # image'ni yangilash (avval versiyani compose'da o'zgartiring)
```

## Muammolarni bartaraf qilish

### Port 8200 band

`docker compose up` xatosi: `port is already allocated` yoki `address already in use`. Portni nima band qilganini toping:

```bash
# Linux
ss -ltnp | grep 8200
```

```powershell
# Windows PowerShell
Get-NetTCPConnection -LocalPort 8200 | Select-Object OwningProcess, State
```

Eski Duplicati konteyneri bo'lsa, `docker ps` bilan toping va to'xtating. Boshqa dastur band qilgan bo'lsa, `docker-compose.yml` dagi `127.0.0.1:8200:8200` qatorida host portini o'zgartiring (masalan, `127.0.0.1:8201:8200`) va UI'ni `http://localhost:8201` orqali oching.

### `.env` da qiymat belgilanmagan

`required variable DUPLICATI_UI_PASSWORD is missing` kabi xato `.env` fayli yo'qligini yoki qiymat bo'shligini bildiradi. `cp .env.example .env` bajarib, qiymatlarni to'ldiring. Compose ularni `docker-compose.yml` dagi `:?` tekshiruvi orqali majburiy qiladi.

### Ruxsatlar (permission denied)

- `/source-data` faqat o'qish uchun ulangan, shuning uchun uni konteynerdan o'zgartirib bo'lmaydi. Bu ataylab qilingan.
- `/backups`, `/data` yoki `/export` ga yozish xatosi chiqsa, host'dagi katalog egasi va ruxsatlarini tekshiring (`ls -ld config backups export`). Linux'da katalogni konteyner foydalanuvchisi yoza oladigan qilish kerak.
- Zaxiralanadigan fayllarni konteyner o'qiy olmasa, host'dagi fayl ruxsatlarida o'qishga ruxsat bo'lishi kerak.
- Windows/macOS'da Docker Desktop'da katalog "File sharing" ro'yxatida bo'lishi kerak.

### Parol yoki kalit o'zgargandan keyin konfiguratsiya ochilmaydi

`DUPLICATI_SETTINGS_KEY` (`SETTINGS_ENCRYPTION_KEY`) Duplicati server bazasidagi maxfiy maydonlarni (field-level shifrlash) himoyalaydi. Rasmiy hujjatga ko'ra, agar maydonlar allaqachon shifrlangan bo'lsa, Duplicati kalitsiz ishga tushishni rad etadi.

- `DUPLICATI_SETTINGS_KEY` ni ishga tushgan va `./config` da ma'lumot to'plangan tizimda **o'zgartirmang**.
- Kalit yo'qolgan yoki adashib o'zgargan bo'lsa, avval eski qiymatni qaytaring. Topilmasa, `./config` ni boshqa joyga nusxalab qo'yib, yangi konfiguratsiya bilan boshlash kerak bo'ladi: topshiriqlarni qayta kiritasiz, lekin `./backups` dagi zaxira fayllari saqlanadi va ularni zaxira shifrlash parolingiz bilan tiklash mumkin.
- `DUPLICATI_UI_PASSWORD` ni o'zgartirish bazadagi UI parolini yangilashi kerak. Natija sozlamaga bog'liq, shuning uchun o'zgartirgach `docker compose up -d --force-recreate` qiling va yangi parol bilan kirib ko'ring. Ishlamasa, Duplicati hujjatidagi `duplicati-server-util change-password` usulidan foydalaning.
- **Zaxira shifrlash parolini** (UI'dagi topshiriq sozlamasi) `.env` dagi kalit bilan adashtirmang. Zaxira parolisiz `./backups` dagi ma'lumotni hech kim tiklay olmaydi. Uni konfiguratsiyadan tashqarida, alohida saqlang.

### Konteyner loglari

```bash
docker compose logs --tail 100 duplicati     # oxirgi 100 qator
docker compose logs -f duplicati             # real vaqtda
docker inspect --format '{{.State.Status}} {{.State.ExitCode}}' duplicati
```

Konteyner doimiy qayta ishga tushayotgan bo'lsa (`Restarting`), `docker compose ps` va loglarni ko'ring. Eng ko'p uchraydigan sabablar: `.env` qiymatlari, band port, `./config` katalogi ruxsatlari yoki kalit mos kelmasligi.

### Vaqt zonasi noto'g'ri

`.env` dagi `TZ` ni o'zgartiring (masalan, `Asia/Tashkent`) va `docker compose up -d --force-recreate` bajaring. Jadvalli zaxiralar shu vaqt zonasi bo'yicha ishlaydi.

## Xavfsizlik eslatmalari

- `.env` va `config/` ni hech qachon Git'ga qo'shmang (`.gitignore` bunga yordam beradi).
- Web UI'ni `0.0.0.0` ga ochmang. Tashqi kirish kerak bo'lsa, SSH tunnel yoki HTTPS reverse proxy ishlating.
- Zaxira nusxasini boshqa fizik joyga ham saqlang (3-2-1 qoidasi). Bu loyiha bitta serverdagi katalogni ko'rsatadi, u o'zi to'liq falokatdan himoya qilmaydi.

## Hujjatlar

| Hujjat | Mazmuni |
|---|---|
| [docs/installation.md](docs/installation.md) | Docker va Compose o'rnatish, loyihani olish, ishga tushirish |
| [docs/architecture.md](docs/architecture.md) | Arxitektura, Docker infratuzilmasi, zaxiralash printsipi |
| [docs/backup-configuration.md](docs/backup-configuration.md) | Zaxira topshirig'ini UI orqali sozlash |
| [docs/restore.md](docs/restore.md) | Ma'lumotni tiklash |
| [docs/testing.md](docs/testing.md) | Zaxira va tiklashni sinash |

Rasmiy Duplicati hujjatlari: [docs.duplicati.com](https://docs.duplicati.com).
