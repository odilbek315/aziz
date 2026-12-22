# O'rnatish

Bu qo'llanma Docker va Docker Compose'ni o'rnatish, loyihani olish va Duplicati'ni ishga tushirishni qisqa bayon qiladi. Platforma bo'yicha batafsil qadamlar rasmiy hujjatlarda: [Docker Engine](https://docs.docker.com/engine/install/), [Docker Desktop](https://docs.docker.com/desktop/), [Compose plugin](https://docs.docker.com/compose/install/).

## Talablar

- Docker Engine (yoki Windows'da Docker Desktop) va Docker Compose v2 (`docker compose` buyrug'i).
- `localhost:8200` portining bo'shligi.
- Zaxira va konfiguratsiya uchun yetarli disk joyi.
- Image'ni yuklab olish uchun internet (`duplicati/duplicati:2.4.1.2-stable`).

## 1. Docker o'rnatish

### Linux (Ubuntu/Debian misolida)

Eng sodda yo'l: Docker'ning rasmiy o'rnatish skripti (avval skriptni o'qib chiqing).

```bash
curl -fsSL https://get.docker.com -o get-docker.sh
less get-docker.sh
sudo sh get-docker.sh
```

Yoki rasmiy APT repozitoriysi orqali, Docker hujjatidagi qadamlar bilan. O'rnatilgach, `sudo`siz ishlatish uchun (ixtiyoriy):

```bash
sudo usermod -aG docker "$USER"
# tizimdan chiqib qayta kiring
```

Eslatma: `docker` guruhiga qo'shilish foydalanuvchiga root'ga teng huquq beradi. Server uchun buni hisobga oling.

Tekshirish:

```bash
docker --version
docker compose version
docker run --rm hello-world
```

### Windows

1. [Docker Desktop](https://docs.docker.com/desktop/setup/install/windows-install/) ni o'rnating. U WSL 2 backend'ini tavsiya qiladi (Windows funksiyalarida WSL va virtualizatsiya yoqilgan bo'lishi kerak).
2. O'rnatgandan keyin Docker Desktop'ni ishga tushiring va "Engine running" holatini kuting.
3. PowerShell'da tekshiring:

   ```powershell
   docker --version
   docker compose version
   docker run --rm hello-world
   ```

Docker Desktop Compose v2 ni o'zi bilan olib keladi, alohida o'rnatish shart emas. Loyiha katalogi Docker Desktop'ga "file sharing" orqali ochiq bo'lishi kerak (odatda foydalanuvchi katalogi ochiq).

## 2. Loyihani olish

Git bilan:

```bash
git clone <loyiha-repozitoriysi-URL> duplicati-backup
cd duplicati-backup
```

Yoki loyiha arxivini yuklab, ochib, ichiga kiring. Katalogda `docker-compose.yml` va `.env.example` bo'lishi kerak:

```bash
ls docker-compose.yml .env.example
```

## 3. `.env` faylini yaratish

```bash
cp .env.example .env
```

Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

`.env` ni tahrirlang:

```dotenv
TZ=Asia/Tashkent
DUPLICATI_UI_PASSWORD=<kuchli-ui-parol>
DUPLICATI_SETTINGS_KEY=<uzun-tasodifiy-kalit>
```

| O'zgaruvchi | Vazifasi |
|---|---|
| `TZ` | Vaqt zonasi (jadvalli zaxira shu bo'yicha ishlaydi). |
| `DUPLICATI_UI_PASSWORD` | Web UI paroli (konteynerda `DUPLICATI__WEBSERVICE_PASSWORD`). |
| `DUPLICATI_SETTINGS_KEY` | Server bazasidagi maxfiy maydonlarni shifrlash kaliti (`SETTINGS_ENCRYPTION_KEY`). |

Tavsiyalar:

- Namuna matnlarni (`BU_YERGA_...`) albatta almashtiring.
- Kuchli qiymat olish: `openssl rand -base64 32` (Linux/macOS/Git Bash). PowerShell'da parol menejeri generatoridan foydalaning.
- Qiymatlarni parol menejerida saqlang. `.env` Git'ga qo'shilmaydi (`.gitignore` da bor), uni hech kimga yubormang.
- `DUPLICATI_SETTINGS_KEY` ni keyinchalik o'zgartirmang, aks holda mavjud konfiguratsiya ochilmay qolishi mumkin (qarang: [README: Muammolarni bartaraf qilish](../README.md#muammolarni-bartaraf-qilish)).

## 4. Compose konfiguratsiyasini tekshirish

```bash
docker compose config --quiet
```

- Chiqish yo'q va xato kodi 0 bo'lsa, fayl to'g'ri.
- `required variable ... is missing` xatosi `.env` da qiymat yo'qligini bildiradi.

To'liq birlashtirilgan konfiguratsiyani ko'rish uchun `docker compose config` ni ishlating. **Diqqat:** u `.env` qiymatlarini (parol va kalit) ochiq matnda chiqaradi, shuning uchun natijani hech kimga yubormang va skrinshotga tushirmang.

Quyidagilarni tekshiring:

- `image: duplicati/duplicati:2.4.1.2-stable`
- `ports` da host `127.0.0.1`, port `8200`
- `/source-data` uchun `read_only: true` (qisqa yozuvdagi `:ro`)
- `security_opt: no-new-privileges:true`

## 5. Kataloglarni tayyorlash (ixtiyoriy)

Docker yo'q kataloglarni o'zi yaratadi, lekin ularni oldindan yaratib, egasini o'zingiz belgilash qulayroq:

```bash
mkdir -p config source-data backups export
```

PowerShell:

```powershell
New-Item -ItemType Directory -Force config, source-data, backups, export
```

`source-data/` ga zaxiralanadigan fayllarni qo'ying (sinov uchun: [docs/testing.md](testing.md)).

## 6. Duplicati'ni ishga tushirish

```bash
docker compose up -d
```

Birinchi marta image yuklab olinadi. Keyin tekshiring:

```bash
docker compose ps
docker compose logs --tail 50 duplicati
```

Holat `running` (yoki `Up`) bo'lishi kerak. Web UI: [http://localhost:8200](http://localhost:8200). Parol: `.env` dagi `DUPLICATI_UI_PASSWORD`.

## 7. Keyingi qadam

- Zaxira topshirig'ini sozlash: [backup-configuration.md](backup-configuration.md)
- Tiklash: [restore.md](restore.md)
- Sinash: [testing.md](testing.md)
- Tizim tuzilishi: [architecture.md](architecture.md)

## To'xtatish va o'chirish

```bash
docker compose stop        # to'xtatish
docker compose down        # konteynerni o'chirish (config/backups host'da qoladi)
```

`./config` va `./backups` kataloglarini qo'lda o'chirmaguningizcha ma'lumot saqlanadi.

## Tez-tez uchraydigan muammolar

| Belgi | Sabab / yechim |
|---|---|
| `docker: command not found` | Docker o'rnatilmagan yoki PATH'da yo'q; terminalni qayta oching. |
| `Cannot connect to the Docker daemon` | Docker xizmati/Docker Desktop ishga tushmagan. Linux: `sudo systemctl start docker`. |
| `permission denied` (docker.sock) | Foydalanuvchi `docker` guruhida emas yoki `sudo` ishlating. |
| `port is already allocated` | 8200 band. [README](../README.md#port-8200-band) dagi yechimga qarang. |
| `required variable ... is missing` | `.env` yaratilmagan yoki qiymat bo'sh. |

Ko'proq: [README: Muammolarni bartaraf qilish](../README.md#muammolarni-bartaraf-qilish).
