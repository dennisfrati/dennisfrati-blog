#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

SITE="Dennis Frati blog"
SRC="${SRC:-posts}"
OUT="public"
TPL="template.html"

MONTHS=(gennaio febbraio marzo aprile maggio giugno luglio agosto settembre ottobre novembre dicembre)

# Escape characters that would break HTML
html_escape() {
	sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

# Convert YYYY-MM-DD to "D month YYYY" in Italian
format_date() {
	local y m d
	IFS=- read -r y m d <<< "$1"
	echo "$((10#$d)) ${MONTHS[$((10#$m - 1))]} $y"
}

rm -rf "$OUT"
mkdir -p "$OUT"
cp style.css "$OUT/"

# Copy images if the folder exists
if [ -d img ]; then
	cp -r img "$OUT/"
fi

entries=""

for md in "$SRC"/*.md; do
	name=$(basename "$md" .md)

    # Read title and date from the YAML front matter
    title=$(sed -n 's/^title: *//p' "$md" | head -n1 | tr -d '"' | html_escape)
    date=$(sed -n 's/^date: *//p' "$md" | head -n1)
    pretty=$(format_date "$date")

    # Convert Markdown to a standalone HTML page
    pandoc "$md" \
	    --standalone \
	    --template="$TPL" \
	    --toc \
	    -M site="$SITE" \
	    -M prettydate="$pretty" \
	    -o "$OUT/$name.html"

    entries+="$date|<li><span class=\"date\">$pretty</span> <a href=\"$name.html\">$title</a></li>"$'\n'
    echo "built: $name.html"
done

if [ -z "$entries" ]; then
	echo "error: no posts found in $SRC/" >&2
	exit 1
fi

# Index page, newest first
{
	cat <<EOF
<!DOCTYPE html>
<html lang="it">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$SITE</title>
<link rel="stylesheet" href="style.css">
</head>
<body>
<header><h1 class="title">$SITE</h1></header>
<ul class="index">
EOF
printf "%s" "$entries" | sort -r | cut -d'|' -f2-
cat <<'EOF'
</ul>
</body>
</html>
EOF
} > "$OUT/index.html"

echo "done: $OUT/index.html"
