# Arxitektura

Bu hujjat loyiha komponentlari, Docker infratuzilmasi va Duplicati zaxiralashni qanday amalga oshirishini tushuntiradi. Texnik faktlar [docs.duplicati.com](https://docs.duplicati.com) rasmiy hujjatlariga asoslangan.

## Umumiy ko'rinish

```mermaid
flowchart LR
    subgraph HOST["Host (bitta server)"]
        SRC[("./source-data")]
        BKP[("./backups")]
        CFG[("./config")]
        EXP[("./export")]
        ENV[".env (maxfiy qiymatlar)"]
        BROWSER["Brauzer<br/>http://localhost:8200"]

        subgraph DOCKER["Docker: konteyner 'duplicati'<br/>2.4.1.2-stable"]
            DUP["Duplicati server<br/>(Web UI :8200)"]
            P1["/source-data (ro)"]
            P2["/backups"]
            P3["/data"]
            P4["/export"]
        end
    end

    SRC -- "bind mount :ro" --> P1
    P1 -- "o'qish" --> DUP
    DUP -- "bloklar -> siqish -> AES-256" --> P2
    P2 --- BKP
    CFG <-- "bind mount" --> P3
    P3 <--> DUP
    DUP -- "tiklangan fayllar" --> P4
    P4 --- EXP
    ENV -. "environment" .-> DUP
    BROWSER -- "127.0.0.1:8200 (faqat localhost)" --> DUP
```

Asosiy g'oyalar:

- **Manba o'zgarmaydi.** `/source-data` faqat o'qish uchun ulangan: Duplicati yoki unga kirgan tajovuzkor manba fayllarni o'zgartira yoki o'chira olmaydi.
- **Zaxira shifrlangan holda yoziladi.** `/backups` dagi fayllar AES-256 bilan shifrlangan; kalit (parol) host'dagi katalogda saqlanmaydi.
- **Konfiguratsiya alohida.** Topshiriqlar, jadval va lokal baza `/data` (host: `./config`) da turadi, shuning uchun konteyner qayta yaratilsa ham saqlanadi.
- **Tiklash alohida katalogga.** `/export` manbaga yozmasdan tiklangan fayllarni tekshirish imkonini beradi.
- **UI faqat localhost.** Port `127.0.0.1:8200` ga bog'langan.

## Docker infratuzilmasi

Hammasi bitta `docker-compose.yml` dagi bitta xizmat (`duplicati`).

| Parametr | Qiymat | Sababi |
|---|---|---|
| `image` | `duplicati/duplicati:2.4.1.2-stable` | Aniq versiya: takrorlanuvchan va kutilmagan yangilanishsiz. `latest` ishlatilmaydi. |
| `container_name` | `duplicati` | Buyruqlarda oson murojaat (`docker logs duplicati`). |
| `restart` | `unless-stopped` | Server qayta ishga tushsa yoki konteyner tushib qolsa, avtomatik ko'tariladi; qo'lda `docker compose stop` qilinsa, qayta ko'tarilmaydi. Jadvalli zaxira uchun muhim. |
| `ports` | `127.0.0.1:8200:8200` | Web UI faqat host'ning loopback interfeysida. Tarmoqdagi boshqa kompyuterlar ulana olmaydi. |
| `security_opt` | `no-new-privileges:true` | Konteyner ichidagi jarayon `setuid` kabi vositalar bilan qo'shimcha huquq ola olmaydi. |
| `environment` | `TZ`, `DUPLICATI__WEBSERVICE_PASSWORD`, `SETTINGS_ENCRYPTION_KEY` | Qiymatlar `.env` dan olinadi; `:?` bilan majburiy qilingan. |

### Volume va bind mountlar

Barchasi **bind mount** (host kataloglari), nomlangan Docker volume emas. Shu sababli ma'lumotlar loyiha katalogida ko'rinadi va oddiy fayl vositalari bilan zaxiralanadi.

| Host | Konteyner | Rejim | Vazifasi |
|---|---|---|---|
| `./config` | `/data` | o'qish/yozish | Duplicati server bazasi (`Duplicati-server.sqlite`) va lokal zaxira bazalari. Konteyner rasmiy image'da `/data` dan foydalanadi. |
| `./source-data` | `/source-data` | **`:ro`** | Zaxiralanadigan ma'lumotlar. |
| `./backups` | `/backups` | o'qish/yozish | Shifrlangan zaxira fayllari (UI'da "Local folder or drive" manzili). |
| `./export` | `/export` | o'qish/yozish | Tiklash natijalari uchun. |

`.env`, `config/`, `backups/`, `export/` Git'ga kiritilmaydi.

### Maxfiy qiymatlar

- `DUPLICATI_UI_PASSWORD` -> konteynerda `DUPLICATI__WEBSERVICE_PASSWORD`: Web UI paroli. Duplicati server opsiyalarini `DUPLICATI__` prefiksli muhit o'zgaruvchilari orqali qabul qiladi.
- `DUPLICATI_SETTINGS_KEY` -> `SETTINGS_ENCRYPTION_KEY`: server bazasidagi maxfiy maydonlarni (field-level) shifrlash kaliti. Rasmiy hujjatga ko'ra, kalitsiz ishga tushganda ogohlantirish chiqadi; maydonlar allaqachon shifrlangan bo'lsa, kalitsiz server ishga tushmaydi.
- **Zaxira shifrlash paroli** bulardan alohida: u UI'da har bir topshiriq uchun belgilanadi va `/backups` dagi fayllarni shifrlaydi. Uni yo'qotish zaxirani tiklab bo'lmaydigan qiladi.

## Zaxiralash qanday ishlaydi

Rasmiy hujjatdagi yuqori darajali jarayon:

1. (Mumkin bo'lsa) operatsion tizim snapshot'i yoqiladi.
2. Manba kataloglar rekursiv skanerlanadi.
3. Har bir fayl **bloklarga** bo'linadi va blok-blok o'qiladi.
4. Har bir blok uchun hash bo'yicha tekshiriladi: shunday blok **allaqachon bor** bo'lsa, o'tkazib yuboriladi; **yangi** bo'lsa, joriy hajmga (volume) qo'shiladi.
5. Hajm maksimal o'lchamga yetganda yopiladi va **siqiladi**, so'ng **shifrlanadi** va omborga yuklanadi; yangi hajm boshlanadi.
6. Oxirida shu zaxira versiyasidagi barcha fayllarni qayta tiklash uchun kerakli **fayl ro'yxati** yuklanadi.
7. Yuklashdan keyin ombor tekshiriladi va bir nechta tasodifiy hajm yuklab olinib, ma'lumot o'qilishi sinaladi.
8. Saqlash qoidalari (retention) bo'lsa, eski ro'yxatlar o'chiriladi va keraksiz hajmlar birlashtirilib joy bo'shatiladi.

### Bloklarga bo'lish va deduplikatsiya

Fayllar qat'iy o'lchamdagi bloklar ketma-ketligiga bo'linadi. Bir xil blok (hash bo'yicha) faqat bir marta saqlanadi: fayl nusxalari yoki katta fayllarning o'zgarmagan qismlari qayta yuklanmaydi. Hujjatga ko'ra, kichik blok o'lchami deduplikatsiyani yaxshilaydi va o'zgarishdan keyin yuklanadigan hajmni kamaytiradi, lekin kuzatiladigan bloklar sonini oshirib, unumdorlikni pasaytirishi mumkin. Odatiy qiymat 100 KiB (3 GiB dan kichik zaxiralar uchun) dan 1 MiB gacha. **Blok o'lchamini birinchi zaxiradan keyin o'zgartirib bo'lmaydi**, chunki turli o'lchamdagi bloklarni solishtirib bo'lmaydi.

### Siqish

Hajmlar `.zip` konteyneri sifatida siqiladi (fayl nomlarida `.zip` qismi shuni ko'rsatadi, masalan `...dblock.zip.aes`).

### AES-256 shifrlash (AESCrypt formati)

Duplicati'ning o'rnatilgan AES shifrlashi ochiq spetsifikatsiyali **AESCrypt fayl formatining** C# porti. Hujjatga ko'ra:

- Har bir hajm alohida tasodifiy fayl shifrlash kaliti (FEK) bilan shifrlanadi, bu tahlilni qiyinlashtiradi.
- Format HMAC imzosini qo'shadi, shuning uchun shifrlangan hajmni o'zgartirish aniqlanadi.
- Fayllar `.aes` kengaytmasi bilan tugaydi.
- Duplicati 2.4 AES Crypt formatining ikki versiyasini yoza oladi. Versiya 3 kuchliroq kalit hosil qilish (`--aes-v3-iterations`, standart `300000`) ishlatadi, lekin 2.4 odatda `--aes-version=3` berilmaguncha versiya 2 yozadi. Loyiha standart sozlamani o'zgartirmaydi; versiya 3 hajmlarini faqat Duplicati 2.4 va undan yangisi o'qiy oladi. Duplicati ikkala versiyani o'qiydi.

Shifrlash **mijoz tomonda** (konteynerda), ombor (`/backups`) ga yozishdan oldin bajariladi.

### Incremental zaxira

Birinchi ishga tushirishda barcha bloklar yuklanadi (to'liq nusxa). Keyingi ishga tushirishlarda Duplicati manbani qayta skanerlaydi, lekin faqat omborda hali yo'q bloklarni yozadi. Natijada har bir zaxira versiyasi **to'liq tiklash nuqtasi** bo'ladi, hajmi esa faqat o'zgarishlar bilan o'sadi. Eski "to'liq + incremental zanjir" modeli yo'q: har bir versiya o'z fayl ro'yxatiga (`dlist`) ega va umumiy bloklarni baham ko'radi.

### Ombordagi fayllar: dblock, dindex, dlist

Hammasi `duplicati-` bilan boshlanadi va (shifrlanganda) `.zip.aes` bilan tugaydi.

| Tur | Nomi misoli | Mazmuni |
|---|---|---|
| `dblock` | `duplicati-b<hash>.dblock.zip.aes` | Ma'lumot bloklari bor asosiy hajm fayllari. |
| `dindex` | `duplicati-i<hash>.dindex.zip.aes` | Har bir `dblock` ga yo'ldosh indeks: qaysi blok qaysi `dblock` da ekanini aytadi. Yo'qolsa, qayta tiklanadi. |
| `dlist` | `duplicati-<vaqt>.dlist.zip.aes` | Zaxira versiyasining fayl ro'yxati: har bir versiya uchun bitta fayl, fayllarni bloklardan qanday yig'ishni tasvirlaydi. |

Rasmiy hujjat (Disaster recovery sahifasi): "har bir zaxira versiyasi uchun bitta `.dlist` fayl bor, ma'lumotning o'zi bir nechta `.dblock` faylda; har bir `.dblock` ning yo'ldosh `.dindex` fayli bor".

Tiklash uchun kichik fayl uchun ham butun `dblock` hajmi yuklab olinishi kerak. Shu sababli hajm o'lchami tiklash tezligiga ta'sir qiladi. Hujjat bulut uchun 50-500 MiB, lokal tarmoq uchun 500-2000 MiB oralig'ini oqilona deb ataydi; Disaster recovery sahifasi standart yuklash hajmini 50 MB deb eslatadi; amaldagi qiymatni UI'da tekshiring.

### Lokal baza

Duplicati har bir topshiriq uchun lokal baza (SQLite) saqlaydi: u qaysi blok qayerda ekanini biladi. U `/data` (host: `./config`) da turadi. Baza yo'qolsa, ombordagi `dlist` va `dindex` fayllaridan qayta qurish mumkin (Repair/Recreate), lekin bu sekin bo'lishi mumkin.

## Xavfsizlik chegaralari

```mermaid
flowchart TB
    Internet(("Tarmoq / Internet")) -. "bloklangan" .-> UIPORT
    Local["Host'dagi jarayonlar<br/>(brauzer)"] --> UIPORT["127.0.0.1:8200"]
    UIPORT --> UI["Duplicati UI<br/>parol + token talab qilinadi"]
```

- Tarmoq darajasi: port faqat loopback'ga bog'langan.
- Duplicati darajasi: server standart bo'yicha faqat lokal mashinadan so'rovlarni qabul qiladi; shunga qaramay parol va token har bir so'rov uchun talab qilinadi.
- Konteyner darajasi: `no-new-privileges`, manba `:ro`.
- Ma'lumot darajasi: zaxira AES-256 bilan shifrlangan, server bazasidagi maxfiy maydonlar `SETTINGS_ENCRYPTION_KEY` bilan himoyalangan.

## Cheklovlar

- Bitta server, bitta konteyner: zaxira shu serverning diskida (`./backups`). Server yoki disk yo'qolsa, zaxira ham yo'qoladi. Haqiqiy himoya uchun `./backups` ni boshqa jismoniy joyga ham nusxalash kerak (bu loyiha doirasidan tashqarida).
- Blok o'lchami birinchi zaxiradan keyin o'zgartirilmaydi.
- Zaxira shifrlash parolini yo'qotish ma'lumotni tiklab bo'lmaydigan qiladi.

## Manbalar

- [How Backup Works](https://docs.duplicati.com/technical-details/understanding-backup/how-backup-works)
- [Encryption Algorithms](https://docs.duplicati.com/technical-details/understanding-backup/encryption-algorithms)
- [Backup size parameters](https://docs.duplicati.com/technical-details/understanding-backup/backup-size-parameters)
- [Server](https://docs.duplicati.com/duplicati-programs/server)
- [Using Duplicati from Docker](https://docs.duplicati.com/platform-specific-guides/using-duplicati-from-docker)
- [Disaster recovery](https://docs.duplicati.com/using-tools/disaster-recovery)
