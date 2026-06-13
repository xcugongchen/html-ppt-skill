#!/usr/bin/env bash
# learn-theme-from.sh — Extract design tokens from an HTML template and
# generate a compatible theme CSS file for html-ppt.
#
# Usage:
#   ./scripts/learn-theme-from.sh path/to/template.html [--name my-theme] [--out assets/themes/]
#
# The script reads the HTML, looks for CSS custom properties in <style> blocks
# or linked CSS files, maps them to the html-ppt token system, and writes a
# new theme file.
#
# Output: assets/themes/<name>.css  (default name = "learned-<timestamp>")

set -euo pipefail

INPUT="${1:-}"
if [[ -z "$INPUT" ]]; then
  echo "Usage: $0 <template.html> [--name theme-name] [--out output-dir]"
  exit 1
fi

NAME=""
OUTDIR=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --name) NAME="$2"; shift 2 ;;
    --out)  OUTDIR="$2"; shift 2 ;;
    *) shift ;;
  esac
done

# Defaults
SKILL_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
[[ -z "$OUTDIR" ]] && OUTDIR="$SKILL_ROOT/assets/themes"
[[ -z "$NAME" ]] && NAME="learned-$(date +%s)"

# Ensure input exists
if [[ ! -f "$INPUT" ]]; then
  echo "❌ File not found: $INPUT"
  exit 1
fi

echo "🔍 Reading $INPUT ..."

HTML=$(cat "$INPUT")

# --- Extract CSS custom properties ---
# Look for :root { ... } or html { ... } blocks containing --*
# This is a best-effort extraction; complex cases need manual review.
EXTRACTED=$(echo "$HTML" | perl -0777 -ne '
  while (/(?:^|\})[^\{]*?\{(.*?)\}/gs) {
    $block = $1;
    while ($block =~ /(--[\w-]+)\s*:\s*([^;]+);/g) {
      print "$1: $2\n";
    }
  }
' | sort -u)

# Also check inline <style> blocks without :root wrapper
EXTRACTED2=$(echo "$HTML" | perl -0777 -ne '
  while (/<style[^>]*>([\s\S]*?)<\/style>/gi) {
    $css = $1;
    # skip already-captured :root blocks
    next if $css =~ /:root/;
    while ($css =~ /(--[\w-]+)\s*:\s*([^;]+);/g) {
      print "$1: $2\n";
    }
  }
' | sort -u)

ALL_EXTRACTED=$(echo -e "$EXTRACTED\n$EXTRACTED2" | sort -u | grep -v '^\s*$')

if [[ -z "$ALL_EXTRACTED" ]]; then
  echo "⚠️  No CSS custom properties found in :root or <style> blocks."
  echo "   Will try to infer tokens from CSS rules and inline styles..."
  # TODO: more advanced inference from CSS selectors
fi

echo "📦 Found $(echo "$ALL_EXTRACTED" | wc -l | tr -d ' ') CSS variable(s)"
echo "$ALL_EXTRACTED" | head -30

# --- Build token mapping ---
# Map common CSS variable names to html-ppt tokens
declare -A TOKEN_MAP
TOKEN_MAP["--bg"]="--bg"
TOKEN_MAP["--background"]="--bg"
TOKEN_MAP["--color-bg"]="--bg"
TOKEN_MAP["--background-color"]="--bg"
TOKEN_MAP["--color-background"]="--bg"

TOKEN_MAP["--bg-soft"]="--bg-soft"
TOKEN_MAP["--bg-secondary"]="--bg-soft"
TOKEN_MAP["--bg-muted"]="--bg-soft"

TOKEN_MAP["--surface"]="--surface"
TOKEN_MAP["--card"]="--surface"
TOKEN_MAP["--card-bg"]="--surface"
TOKEN_MAP["--panel"]="--surface"

TOKEN_MAP["--surface-2"]="--surface-2"
TOKEN_MAP["--surface-hover"]="--surface-2"

TOKEN_MAP["--text"]="--text-1"
TOKEN_MAP["--text-primary"]="--text-1"
TOKEN_MAP["--fg"]="--text-1"
TOKEN_MAP["--color-text"]="--text-1"
TOKEN_MAP["--foreground"]="--text-1"

TOKEN_MAP["--text-secondary"]="--text-2"
TOKEN_MAP["--muted"]="--text-2"
TOKEN_MAP["--text-muted"]="--text-2"

TOKEN_MAP["--text-tertiary"]="--text-3"
TOKEN_MAP["--text-dim"]="--text-3"

TOKEN_MAP["--primary"]="--accent"
TOKEN_MAP["--brand"]="--accent"
TOKEN_MAP["--color-primary"]="--accent"

TOKEN_MAP["--secondary"]="--accent-2"
TOKEN_MAP["--color-secondary"]="--accent-2"

# --accent in a template is the primary brand color, maps to our primary
TOKEN_MAP["--accent"]="--accent"

TOKEN_MAP["--success"]="--good"
TOKEN_MAP["--green"]="--good"
TOKEN_MAP["--positive"]="--good"

TOKEN_MAP["--warning"]="--warn"
TOKEN_MAP["--yellow"]="--warn"
TOKEN_MAP["--orange"]="--warn"
TOKEN_MAP["--caution"]="--warn"

TOKEN_MAP["--error"]="--bad"
TOKEN_MAP["--danger"]="--bad"
TOKEN_MAP["--red"]="--bad"
TOKEN_MAP["--negative"]="--bad"

TOKEN_MAP["--border"]="--border"
TOKEN_MAP["--stroke"]="--border"
TOKEN_MAP["--border-color"]="--border"

TOKEN_MAP["--radius"]="--radius"
TOKEN_MAP["--rounded"]="--radius"
TOKEN_MAP["--corner"]="--radius"

TOKEN_MAP["--radius-sm"]="--radius-sm"
TOKEN_MAP["--radius-lg"]="--radius-lg"

TOKEN_MAP["--shadow"]="--shadow"
TOKEN_MAP["--elevation"]="--shadow"
TOKEN_MAP["--box-shadow"]="--shadow"
TOKEN_MAP["--shadow-lg"]="--shadow-lg"

TOKEN_MAP["--font-sans"]="--font-sans"
TOKEN_MAP["--font-body"]="--font-sans"
TOKEN_MAP["--font-text"]="--font-sans"

TOKEN_MAP["--font-display"]="--font-display"
TOKEN_MAP["--font-heading"]="--font-display"
TOKEN_MAP["--font-title"]="--font-display"

TOKEN_MAP["--font-mono"]="--font-mono"
TOKEN_MAP["--font-code"]="--font-mono"

TOKEN_MAP["--letter-spacing"]="--letter-normal"
TOKEN_MAP["--letter-tight"]="--letter-tight"

# --- Build the theme file ---
mkdir -p "$OUTDIR"
OUTFILE="$OUTDIR/$NAME.css"

# Determine if dark theme based on --bg or --text luminance (rough heuristic)
BG_VAL=""
for src_var in "--bg" "--background" "--color-bg"; do
  VAL=$(echo "$ALL_EXTRACTED" | grep "^${src_var}:" | head -1 | sed 's/^[^:]*:\s*//')
  if [[ -n "$VAL" ]]; then
    BG_VAL="$VAL"
    break
  fi
done

IS_DARK="false"
if [[ -n "$BG_VAL" ]]; then
  # Very rough: if value starts with # and is short, check if dark
  if echo "$BG_VAL" | grep -q '^#'; then
    HEX=$(echo "$BG_VAL" | sed 's/#//')
    if [[ ${#HEX} -eq 3 ]]; then
      R=$((16#$(echo $HEX | cut -c1)$(echo $HEX | cut -c1)))
      G=$((16#$(echo $HEX | cut -c2)$(echo $HEX | cut -c2)))
      B=$((16#$(echo $HEX | cut -c3)$(echo $HEX | cut -c3)))
    elif [[ ${#HEX} -ge 6 ]]; then
      R=$((16#$(echo $HEX | cut -c1-2)))
      G=$((16#$(echo $HEX | cut -c3-4)))
      B=$((16#$(echo $HEX | cut -c5-6)))
    fi
    LUM=$(( (R*299 + G*587 + B*114) / 1000 ))
    [[ $LUM -lt 128 ]] && IS_DARK="true"
  fi
fi

# Helper: get a value from extracted tokens, or use default
get_val() {
  local var="$1"
  local default="$2"
  local val
  val=$(echo "$ALL_EXTRACTED" | grep "^${var}:" | head -1 | sed 's/^[^:]*:\s*//' | sed 's/\s*!important//' | sed 's/\s*$//')
  if [[ -n "$val" ]]; then
    echo "$val"
  else
    echo "$default"
  fi
}

# Map using TOKEN_MAP
map_val() {
  local src_var="$1"
  local default="$2"
  for map_key in "${!TOKEN_MAP[@]}"; do
    if [[ "${TOKEN_MAP[$map_key]}" == "$src_var" ]]; then
      local val
      val=$(echo "$ALL_EXTRACTED" | grep "^${map_key}:" | head -1 | sed 's/^[^:]*:\s*//' | sed 's/\s*!important//' | sed 's/^\s*//' | sed 's/\s*$//')
      if [[ -n "$val" ]]; then
        echo "$val"
        return
      fi
    fi
  done
  echo "$default"
}

# Build the actual theme values
BG=$(map_val "--bg" "#ffffff")
BG_SOFT=$(map_val "--bg-soft" "#f7f7f8")
SURFACE=$(map_val "--surface" "#ffffff")
SURFACE_2=$(map_val "--surface-2" "#f2f2f4")
BORDER=$(map_val "--border" "rgba(0,0,0,.08)")
BORDER_STRONG=$(map_val "--border-strong" "rgba(0,0,0,.16)")
TEXT_1=$(map_val "--text-1" "#111216")
TEXT_2=$(map_val "--text-2" "#55596a")
TEXT_3=$(map_val "--text-3" "#8a8f9e")
ACCENT=$(map_val "--accent" "#3b6cff")
ACCENT_2=$(map_val "--accent-2" "#7a5cff")
ACCENT_3=$(map_val "--accent-3" "#ff5c8a")
GOOD=$(map_val "--good" "#1aaf6c")
WARN=$(map_val "--warn" "#f5a524")
BAD=$(map_val "--bad" "#e0445a")
RADIUS=$(map_val "--radius" "18px")
RADIUS_SM=$(map_val "--radius-sm" "12px")
RADIUS_LG=$(map_val "--radius-lg" "26px")
SHADOW=$(map_val "--shadow" "0 10px 30px rgba(18,24,40,.08)")
SHADOW_LG=$(map_val "--shadow-lg" "0 24px 60px rgba(18,24,40,.14)")
FONT_SANS=$(map_val "--font-sans" "'Inter','Noto Sans SC',sans-serif")
FONT_DISPLAY=$(map_val "--font-display" "var(--font-sans)")
FONT_MONO=$(map_val "--font-mono" "'JetBrains Mono','IBM Plex Mono',monospace")

if [[ "$IS_DARK" == "true" ]]; then
  # For dark themes, use more subtle borders
  [[ "$BORDER" == "rgba(0,0,0,.08)" ]] && BORDER="rgba(255,255,255,.10)"
  [[ "$BORDER_STRONG" == "rgba(0,0,0,.16)" ]] && BORDER_STRONG="rgba(255,255,255,.20)"
  [[ "$SHADOW" == "0 10px 30px rgba(18,24,40,.08)" ]] && SHADOW="0 10px 30px rgba(0,0,0,.45)"
  [[ "$SHADOW_LG" == "0 24px 60px rgba(18,24,40,.14)" ]] && SHADOW_LG="0 24px 62px rgba(0,0,0,.6)"
fi

# Generate gradient from accent
GRAD="linear-gradient(135deg,${ACCENT},${ACCENT_2})"
GRAD_SOFT="linear-gradient(135deg,${SURFACE_2},${BG_SOFT})"

cat > "$OUTFILE" << CSSEOF
/* theme: ${NAME} — learned from ${INPUT} */
/* Auto-generated by learn-theme-from.sh on $(date) */
:root{
  --bg:${BG};--bg-soft:${BG_SOFT};--surface:${SURFACE};--surface-2:${SURFACE_2};
  --border:${BORDER};--border-strong:${BORDER_STRONG};
  --text-1:${TEXT_1};--text-2:${TEXT_2};--text-3:${TEXT_3};
  --accent:${ACCENT};--accent-2:${ACCENT_2};--accent-3:${ACCENT_3};
  --good:${GOOD};--warn:${WARN};--bad:${BAD};
  --grad:${GRAD};
  --grad-soft:${GRAD_SOFT};
  --radius:${RADIUS};--radius-sm:${RADIUS_SM};--radius-lg:${RADIUS_LG};
  --shadow:${SHADOW};
  --shadow-lg:${SHADOW_LG};
  --font-sans:${FONT_SANS};
  --font-serif:'Playfair Display','Noto Serif SC',Georgia,serif;
  --font-mono:${FONT_MONO};
  --font-display:${FONT_DISPLAY};
  --letter-tight:-.03em;
  --letter-normal:-.01em;
}
CSSEOF

echo ""
echo "✅ Theme generated: $OUTFILE"
echo ""
echo "📋 Extraction Report:"
echo "   Background:    $BG $( [[ "$IS_DARK" == "true" ]] && echo "(dark)" || echo "(light)" )"
echo "   Text:          $TEXT_1"
echo "   Accent:        $ACCENT"
echo "   Radius:        $RADIUS"
echo "   Font (sans):   $FONT_SANS"
echo "   Font (mono):   $FONT_MONO"
echo ""
echo "🔧 To use this theme in a deck:"
echo "   <link rel=\"stylesheet\" id=\"theme-link\" href=\"../assets/themes/${NAME}.css\">"
echo ""
echo "💡 Edit $OUTFILE to fine-tune any values."
