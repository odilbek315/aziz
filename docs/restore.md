# Tiklash va yaxlitlikni tekshirish

Bu hujjat zaxirani tiklash, tiklangan fayllarni asl bilan solishtirish va shifrlash/yaxlitlikni tekshirish tartibini beradi. Oldin zaxira vazifasi sozlangan bo'lishi kerak: [`backup-configuration.md`](backup-configuration.md).

> Bu hujjat **tartib (ko'rsatma)**. Haqiqiy bajarilgan sinov natijalari [`testing.md`](testing.md) da; bu yerda hech narsa "bajarildi" deb da'vo qilinmaydi.
>
> UI yorliqlari rasmiy hujjatlardan (2.4.x) olingan; shubhali joylar **[tekshirilmagan]** deb belgilangan.

## Umumiy ketma-ketlik

1. Zaxirani bajarish
2. `source-data` dagi test faylni o'zgartirish yoki o'chirish (hostda)
3. Restore bo'limiga o'tish
4. Versiyani tanlash
5. Fayllarni `/export` ga tiklash (original joyga emas)
6. Tiklanganlarni asl bilan solishtirish

## 1. Zaxirani bajarish

Test ma'lumotlarini repo ildizidan `source-data/` ga nusxalang:

```bash
cp -r test-data/. source-data/
```

Keyin Web UI da (`http://localhost:8200`) **Course Project Backup** dagi **Start** ni bosing va tugashini kuting. Bu birinchi versiya.

## 2. Test faylni o'zgartirish yoki o'chirish

`source-data` konteynerga `:ro` ulangan, shuning uchun o'zgartirishni **hostda** qiling (konteyner ichidan emas):

```bash
# fayl nomini o'zingiznikiga almashtiring
echo "o'zgartirildi" >> source-data/<fayl>
# yoki o'chirish
rm source-data/<fayl>
```

```powershell
Add-Content source-data\<fayl> "o'zgartirildi"
# yoki
Remove-Item source-data\<fayl>
```

So'ng **Start** bilan ikkinchi zaxirani bajaring. Endi kamida 2 ta versiya bo'lishi kerak: o'zgarishdan oldingi va keyingi.

## 3. Restore bo'limi

Web UI da chap menyudan **Restore** ni oching va birini tanlang:

- **Existing backup:** ro'yxatdan **Course Project Backup** ni tanlang -> **Restore**. Odatiy yo'l.
- **Restore from configuration:** eksport qilingan konfiguratsiya faylini (shifrlangan bo'lsa parol bilan) bering.
- **Direct restore from backup files:** konfiguratsiya yo'qolganda (pastga qarang).

## 4. Versiyani tanlash

- Duplicati standart bo'yicha **eng so'nggi** versiyani tanlaydi; ro'yxatdan boshqa sana/vaqtni tanlang.
- Maqsad: o'zgartirish/o'chirishdan **oldingi** versiyani tanlash, shunda fayl asl holida qaytadi.
- Faylni topish: nomining bir qismini yozib **Search**; **Search all versions** barcha versiyalarda qidiradi.
- Kerakli fayl/papkalarni belgilang -> **Continue**.

## 5. Fayllarni `/export` ga tiklash

Restore options bosqichida:

1. Tiklash joyini **original joyga EMAS**, boshqa joyga o'zgartiring. Rasmiy hujjatda: standart sozlama joyida tiklaydi, "yoki boshqa joyni tanlang" deyiladi; tugma nomi **Pick location** bo'lishi kutiladi **[aniq yorliq tekshirilmagan]**.
2. Katalog sifatida **`/export`** ni tanlang.
3. Ruxsatlar (permissions) tiklanishi standart bo'yicha o'chiq; tegmang.
4. **Submit** (yoki **Restore**) ni bosing.

Nima uchun original joyga emas:

- `/source-data` baribir `:ro`, unga yozib bo'lmaydi.
- Asl fayllar ustiga yozilmaydi, shuning uchun tiklanganini asl bilan **solishtirish** mumkin.
- Natija hostda `./export` papkasida paydo bo'ladi.

Tugagach Duplicati restore xulosasini (summary) ko'rsatadi; u qo'shimcha tekshiruvni tavsiflamaydi, shuning uchun 6-bosqich shart.

Muqobil: **Download in the browser** orqali brauzerdan yuklab olish mumkin, lekin bu loyiha uchun `/export` ishlatiladi.

## 6. Tiklanganlarni asl bilan solishtirish

Asl fayllar 2-bosqichda o'zgartirilgan/o'chirilgan bo'lsa, `source-data` bilan farq **kutilgan**. Ishonchli solishtirish uchun o'zgarmagan asl nusxa `test-data/` dan foydalaning.

Avval tiklangan tuzilishni ko'ring (Duplicati manba yo'lini tiklangan papka ichida saqlashi mumkin **[tuzilma tekshirilmagan]**):

```bash
find export -type f
```

> **Eslatma (API orqali sinovda kuzatilgan, `docs/testing.md`):** `/export` ga tiklaganda `/source-data/` prefiksi tushib qoldi va fayllar to'g'ridan-to'g'ri `export/documents/...` ko'rinishida chiqdi, ya'ni `<TIKLANGAN_PAPKA>` = `export`. UI orqali tiklashda tuzilma boshqacha bo'lishi mumkin; `find export -type f` bilan avval ko'ring. Solishtirishni `scripts/compare.sh` / `scripts/compare.ps1` bilan ham bajarish mumkin.

### Linux / macOS / Git Bash

```bash
# Tarkib bo'yicha farq (chiqish bo'sh bo'lsa, bir xil)
diff -r test-data export/<TIKLANGAN_PAPKA>

# SHA-256 bilan
(cd test-data && find . -type f -exec sha256sum {} + | sort -k2) > /tmp/a.sha256
(cd export/<TIKLANGAN_PAPKA> && find . -type f -exec sha256sum {} + | sort -k2) > /tmp/b.sha256
diff /tmp/a.sha256 /tmp/b.sha256 && echo "MOS"

# Yagona fayl
sha256sum test-data/<fayl> export/<TIKLANGAN_PAPKA>/<fayl>
```

### Windows PowerShell

```powershell
# Yagona fayl
Get-FileHash -Algorithm SHA256 test-data\<fayl>, export\<TIKLANGAN_PAPKA>\<fayl>

# Papkalarni xesh bo'yicha solishtirish (chiqish bo'sh bo'lsa, mos)
$a = Get-ChildItem test-data -Recurse -File | Get-FileHash -Algorithm SHA256
$b = Get-ChildItem export\<TIKLANGAN_PAPKA> -Recurse -File | Get-FileHash -Algorithm SHA256
Compare-Object ($a | ForEach-Object Hash | Sort-Object) ($b | ForEach-Object Hash | Sort-Object)
```

## Yaxlitlikni tekshirish

### a) Verify files

Web UI: vazifada **More actions** -> **Verify and repair** -> **Verify files**. Tugagach natija xabari chiqadi. Xato bo'lsa **More actions** -> **Advanced** -> **Log** da tafsilotlarni ko'ring.

### b) Backup fayllari shifrlanganini ko'rsatish

Zaxira fayllari matn sifatida o'qilmasligi kerak:

```bash
ls -la backups/
head -c 64 backups/*.aes | xxd
```

Kutilgan: fayl boshi `41 45 53` (ASCII `AES`) bilan boshlanadi (AES Crypt sarlavhasi), qolgani tasodifiy ma'lumotga o'xshaydi. Test fayldagi so'zni qidirib ko'ring, topilmasligi kerak:

```bash
grep -l "<test fayldagi so'z>" backups/* || echo "Ochiq matn topilmadi"
```

Windows: `Format-Hex -Path (Get-ChildItem backups\*.aes | Select-Object -First 1) -Count 64`.

Eslatma: `.aes` kengaytmasi va "AES" sarlavhasi AES Crypt formatidan kelib chiqadi; rasmiy hujjatda sarlavha tuzilishi batafsil berilmagan, shuning uchun natijani `xxd` bilan o'zingiz tasdiqlang **[tekshirilmagan]**. Natija `head -c 64 backups/*.aes` bir nechta faylda bir nechta blok chop etadi; bitta faylni tanlash qulayroq.

### c) Nima tekshiriladi

| Tekshiruv | Qanday |
|---|---|
| Vazifa bajarilganmi | UI da oxirgi zaxira muvaffaqiyatli; Log da xato yo'q |
| Fayllar yaratilganmi | `ls backups/` da `dblock`, `dindex`, `dlist` fayllari bor |
| Shifrlash ishlayaptimi | `xxd` da `AES` sarlavhasi, ochiq matn topilmaydi |
| Versiyalar bormi | Restore da versiya ro'yxatida kamida 2 ta sana |
| Tiklash muvaffaqiyatlimi | `/export` ga fayllar tushdi, restore summary xatosiz |
| Fayllar mosmi | `diff -r` yoki SHA-256 xeshlari mos |

Haqiqiy natijalar: [`testing.md`](testing.md).

## Konfiguratsiya yo'qolganda: Direct restore from backup files

`./config` yo'qolgan yoki boshqa mashinada tiklash kerak bo'lsa, vazifa konfiguratsiyasisiz tiklash mumkin:

1. **Restore** -> **Direct restore from backup files**.
2. Destination: **Local folder or drive**, yo'l `/backups`; **Test now** -> **Continue**.
3. Zaxira **paroli**ni kiriting (parol menejeridan); shifrlanmagan bo'lsa bo'sh qoldiring -> **Continue**.
4. Duplicati vaqtinchalik baza quradi (zaxira katta bo'lsa vaqt oladi), so'ng versiya va fayllarni tanlab, 4-5 bosqichlardagidek `/export` ga tiklang.

Parol yo'qolgan bo'lsa, bu usul ham ishlamaydi; shuning uchun parolning alohida zaxira nusxasi muhim.

## Manbalar

- docs.duplicati.com: "Restoring files", "How Restore Works", "Encryption Algorithms" (2.4.x).
