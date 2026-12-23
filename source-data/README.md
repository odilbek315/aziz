# test-data

Duplicati zaxiralash sinovi uchun **sintetik** fayllar. Haqiqiy shaxsiy ma'lumot yo'q.

| Katalog | Mazmun |
|---|---|
| `documents/` | `.txt`, `.md` hujjatlar (ichida grep uchun maxsus so'zlar bor) |
| `images/` | Kichik PNG (`scripts/generate-images.py` bilan yaratilgan) va SVG |
| `reports/` | `.csv` hisobotlar |
| `projects/` | Kichik JS/HTML/Python loyiha namunalari |

Ishlatish: tarkibni `source-data/` ga nusxalang (`source-data/` — sinov ish katalogi, uni Git'ga qo'shmang):

```bash
cp -r test-data/. source-data/
```

Keyin Duplicati manba katalogi sifatida `/source-data` ni ishlatadi.
