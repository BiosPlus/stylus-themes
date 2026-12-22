#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SITES_DIR="$ROOT_DIR/sites"
DIST_DIR="$ROOT_DIR/dist"
USERCONTENT_OUT="$DIST_DIR/userContent.css"

# Resolve GitHub owner/repo from CI env, explicit env vars, or defaults
if [[ -n "${GITHUB_REPOSITORY:-}" && "$GITHUB_REPOSITORY" == */* ]]; then
  GITHUB_USER="${GITHUB_USER:-${GITHUB_REPOSITORY%%/*}}"
  REPO_NAME="${REPO_NAME:-${GITHUB_REPOSITORY#*/}}"
else
  GITHUB_USER="${GITHUB_USER:-BiosPlus}"
  REPO_NAME="${REPO_NAME:-stylus-themes}"
fi

VERSION="$(date -u +%Y.%m.%d.%H%M)"

mkdir -p "$DIST_DIR"
rm -f "$DIST_DIR"/*.user.css "$USERCONTENT_OUT"

# Collect site stylesheets in deterministic lexicographical order
shopt -s nullglob
LC_ALL=C
SITE_FILES=("$SITES_DIR"/*.css)
shopt -u nullglob

if [[ ${#SITE_FILES[@]} -eq 0 ]]; then
  echo "Error: No site stylesheets found in $SITES_DIR" >&2
  exit 1
fi

IFS=$'\n' read -r -d '' -a SORTED_FILES < <(
  printf '%s\n' "${SITE_FILES[@]}" | LC_ALL=C sort && printf '\0'
) || true

: > "$USERCONTENT_OUT"

COMPILED_SITES=()

for file in "${SORTED_FILES[@]}"; do
  filename="$(basename "$file")"
  domain="${filename%.css}"
  site_out="$DIST_DIR/${domain}.user.css"

  # Safety check 1: disallow @import
  if grep -Eiq '@import([[:space:]]|\(|"|'\'')' "$file"; then
    echo "Build failed: $filename contains disallowed @import rule." >&2
    rm -f "$DIST_DIR"/*.user.css "$USERCONTENT_OUT"
    exit 1
  fi

  # Safety check 2: disallow external http(s):// URLs inside url(...)
  if grep -Eiq 'url[[:space:]]*\([[:space:]]*["'\'']?[[:space:]]*https?://' "$file"; then
    echo "Build failed: $filename contains external http(s):// reference inside url()." >&2
    rm -f "$DIST_DIR"/*.user.css "$USERCONTENT_OUT"
    exit 1
  fi

  # Read line 1 to check for optional /* @document ... */ pragma
  first_line="$(head -n 1 "$file" | tr -d '\r')"
  document_expr=""
  skip_first_line=0

  if [[ "$first_line" =~ ^[[:space:]]*/\*[[:space:]]*@document[[:space:]]+(.+)[[:space:]]*\*/[[:space:]]*$ ]]; then
    document_expr="${BASH_REMATCH[1]}"
    document_expr="$(printf '%s' "$document_expr" | sed -E 's/[[:space:]]+$//')"
    skip_first_line=1
  else
    document_expr="domain(\"${domain}\")"
  fi

  # Write standalone Stylus UserCSS header for this site
  cat > "$site_out" <<EOF
/* ==UserStyle==
@name         OLED: ${domain}
@namespace    github.com/${GITHUB_USER}/${REPO_NAME}/${domain}
@version      ${VERSION}
@description  OLED-friendly true-black theme for ${domain}
@updateURL    https://${GITHUB_USER}.github.io/${REPO_NAME}/${domain}.user.css
@preprocessor default
==/UserStyle== */
EOF

  # Build wrapped @-moz-document block and emit to both site .user.css and Firefox userContent.css
  {
    printf '\n/* Source: sites/%s */\n' "$filename"
    printf '@-moz-document %s {\n' "$document_expr"
    if [[ "$skip_first_line" -eq 1 ]]; then
      tail -n +2 "$file" | tr -d '\r' | sed -E 's/^(.+)$/  \1/'
    else
      tr -d '\r' < "$file" | sed -E 's/^(.+)$/  \1/'
    fi
    printf '}\n'
  } | tee -a "$site_out" >> "$USERCONTENT_OUT"

  COMPILED_SITES+=("$domain")
done

# Trim leading blank line from headerless userContent.css
if [[ -s "$USERCONTENT_OUT" ]]; then
  tmp_file="$(mktemp)"
  sed '1{/^$/d;}' "$USERCONTENT_OUT" > "$tmp_file"
  mv "$tmp_file" "$USERCONTENT_OUT"
fi

echo "Built OLED Themes v${VERSION}"
echo "Compiled ${#COMPILED_SITES[@]} site(s):"
for site in "${COMPILED_SITES[@]}"; do
  echo "  - dist/${site}.user.css"
done
echo "Firefox fallback:"
echo "  - dist/userContent.css"
