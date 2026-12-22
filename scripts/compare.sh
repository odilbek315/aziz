#!/usr/bin/env bash
# Tiklangan fayllarni asl manba bilan SHA-256 bo'yicha solishtiradi.
# Ishlatish: scripts/compare.sh [MANBA_KATALOG] [TIKLANGAN_KATALOG]
# Standart: ./source-data  va  ./export
# Chiqish kodi: 0 = hammasi bir xil, 1 = farq bor, 2 = xato (katalog yo'q va h.k.)
set -u

SRC="${1:-./source-data}"
DST="${2:-./export}"

[ -d "$SRC" ] || { echo "XATO: manba katalog topilmadi: $SRC" >&2; exit 2; }
[ -d "$DST" ] || { echo "XATO: tiklangan katalog topilmadi: $DST" >&2; exit 2; }

# Duplicati ba'zan tiklangan fayllarni qo'shimcha "source-data" ichki katalogiga joylaydi.
if [ -d "$DST/source-data" ] && [ ! -e "$DST/documents" ]; then
  DST="$DST/source-data"
  echo "Eslatma: tiklangan katalog sifatida $DST ishlatilmoqda"
fi

# "nisbiy/yo'l  sha256" ro'yxatini tuzadi (tartiblangan)
hash_list() {
  ( cd "$1" && find . -type f -print0 | sort -z | xargs -0 sha256sum | sed 's#^\([0-9a-f]*\) [ *]\./#\1  #' )
}

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
hash_list "$SRC" > "$TMP/src.txt"
hash_list "$DST" > "$TMP/dst.txt"

# yo'l -> hash jadvallari
awk '{h=$1; $1=""; sub(/^ +/,""); print $0 "\t" h}' "$TMP/src.txt" | sort > "$TMP/src.tsv"
awk '{h=$1; $1=""; sub(/^ +/,""); print $0 "\t" h}' "$TMP/dst.txt" | sort > "$TMP/dst.tsv"

ok=0; diff_n=0; missing=0; extra=0

while IFS=$'\t' read -r path hash; do
  other="$(grep -F -m1 -- "$path"$'\t' "$TMP/dst.tsv" | awk -F'\t' -v p="$path" '$1==p{print $2}')"
  if [ -z "$other" ]; then
    echo "YO'Q (tiklanmagan): $path"; missing=$((missing+1))
  elif [ "$other" != "$hash" ]; then
    echo "FARQ (hash boshqa): $path"; diff_n=$((diff_n+1))
  else
    ok=$((ok+1))
  fi
done < "$TMP/src.tsv"

while IFS=$'\t' read -r path hash; do
  if ! awk -F'\t' -v p="$path" '$1==p{f=1} END{exit !f}' "$TMP/src.tsv"; then
    echo "ORTIQCHA (manbada yo'q): $path"; extra=$((extra+1))
  fi
done < "$TMP/dst.tsv"

echo "----------------------------------------"
echo "Bir xil: $ok | Farqli: $diff_n | Yo'q: $missing | Ortiqcha: $extra"
if [ $diff_n -eq 0 ] && [ $missing -eq 0 ] && [ $extra -eq 0 ]; then
  echo "NATIJA: OK - barcha fayllar SHA-256 bo'yicha mos keldi"
  exit 0
fi
echo "NATIJA: FARQ BOR"
exit 1
