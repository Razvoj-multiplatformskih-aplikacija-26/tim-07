#!/bin/sh
# Proverava gotov HTML javnog sajta. Pokreće se posle `jaspr build`.
# Podrazumevano gleda build/jaspr; drugi folder se zadaje kao prvi argument.
cd "$(dirname "$0")/.." || exit 1
root="${1:-build/jaspr}"
failed=0

fail() {
  echo "$1: $2"
  failed=1
}

# has <stranica> <regularni izraz> <šta nedostaje>
has() {
  tr '\r\n' '  ' < "$1" | grep -qE "$2" || fail "$1" "nedostaje $3"
}

check_page() {
  has "$1" '<html[^>]* lang="sr-Latn"' 'jezik dokumenta'
  has "$1" '<title>[^<]*[^< ][^<]*</title>' 'naslov'
  has "$1" '<meta [^>]*name="description"[^>]* content="[^"]+"|<meta [^>]*content="[^"]+"[^>]* name="description"' 'opis'
  has "$1" '<header' 'header'
  has "$1" '<nav' 'nav'
  has "$1" '<main' 'main'

  # Nivoi naslova redom, npr. "1 2 2 3".
  levels=$(grep -oE '<h[1-6]' "$1" | tr -dc '1-6\n')
  [ "$(echo "$levels" | grep -c 1)" -eq 1 ] || fail "$1" 'mora da ima tačno jedan h1'
  echo "$levels" | awk 'NF { if ($1 > last + 1) bad = 1; last = $1 } END { exit bad }' ||
    fail "$1" 'preskočen nivo naslova'

  if tr '\r\n' '  ' < "$1" | grep -oE '<img[^>]*>' | grep -qvE ' alt="[^"]+"'; then
    fail "$1" 'slika bez alternativnog teksta'
  fi
}

[ -f "$root/index.html" ] || { echo "$root/index.html ne postoji. Prvo: jaspr build"; exit 1; }

for page in index.html tereni/index.html 404/index.html privatnost/index.html brisanje-naloga/index.html; do
  [ -f "$root/$page" ] || fail "$root/$page" 'stranica ne postoji'
done

list=$(mktemp)
trap 'rm -f "$list"' EXIT
# packages/ su tuđi fajlovi koje build ostavi, a ne naše stranice.
find "$root" -path "$root/packages" -prune -o -name index.html -print | sort > "$list"
while IFS= read -r page; do check_page "$page"; done < "$list"

# Podaci o terenu moraju da budu u HTML-u, pre JavaScript-a.
fields=0
for page in "$root"/tereni/*/index.html; do
  [ -f "$page" ] || continue
  fields=$((fields + 1))
  has "$page" '[0-9] RSD' 'cena'
  has "$page" 'Radno vreme' 'radno vreme'
  has "$page" 'Slobodni termini se učitavaju' 'rečenica umesto slobodnih termina'
done
[ "$fields" -gt 0 ] || fail "$root/tereni" 'nema nijedne stranice terena'

[ "$failed" -eq 0 ] && echo "Sve stranice su ispravne ($(wc -l < "$list" | tr -d ' '), od toga terena: $fields)."
exit "$failed"
