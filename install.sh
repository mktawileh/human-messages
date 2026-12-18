#!/usr/bin/env bash
# Install the human-messages skill and add its config line to CLAUDE.md.
#
#   ./install.sh                         # global: ~/.claude (or $CLAUDE_CONFIG_DIR)
#   ./install.sh --project [dir]         # one project: <dir>/.claude/skills + <dir>/CLAUDE.md
#   options: --locale US|UK  --tone casual-pro|casual|formal  --length short|medium
#            --signoff "Best, Sam"  --emoji no|light
#
# Re-running updates the skill and replaces the config line (idempotent).
set -euo pipefail

REPO="https://github.com/mktawileh/human-messages"
SCOPE=global; DIR=""; LOCALE=US; TONE=casual-pro; LENGTH=short; SIGNOFF=""; EMOJI=no
while [ $# -gt 0 ]; do
  case "$1" in
    --project) SCOPE=project; if [ $# -gt 1 ] && [ "${2#--}" = "$2" ]; then DIR="$2"; shift; fi ;;
    --global) SCOPE=global ;;
    --locale) LOCALE="$2"; shift ;;
    --tone) TONE="$2"; shift ;;
    --length) LENGTH="$2"; shift ;;
    --signoff) SIGNOFF="$2"; shift ;;
    --emoji) EMOJI="$2"; shift ;;
    -h|--help) sed -n 2,9p "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

# Where the skill source is: next to this script, or a fresh clone (curl | bash).
SRC="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)/skills/human-messages"
if [ ! -f "$SRC/SKILL.md" ]; then
  TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
  git clone -q --depth 1 "$REPO" "$TMP/hm"
  SRC="$TMP/hm/skills/human-messages"
fi

if [ "$SCOPE" = global ]; then
  BASE="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"; MD="$BASE/CLAUDE.md"
else
  ROOT="${DIR:-$PWD}"; BASE="$ROOT/.claude"; MD="$ROOT/CLAUDE.md"
fi

mkdir -p "$BASE/skills"
rm -rf "$BASE/skills/human-messages"
cp -R "$SRC" "$BASE/skills/human-messages"

LINE="human-messages: locale=$LOCALE tone=$TONE length=$LENGTH emoji=$EMOJI"
[ -n "$SIGNOFF" ] && LINE="$LINE signoff=\"$SIGNOFF\""
BLOCK="<!-- human-messages:start -->
## Messages
Every message a person will read (chat, DM, email, client reply): use the human-messages skill.
$LINE
<!-- human-messages:end -->"

touch "$MD"
if grep -q "<!-- human-messages:start -->" "$MD"; then
  awk -v b="$BLOCK" '
    /<!-- human-messages:start -->/ {print b; skip=1; next}
    /<!-- human-messages:end -->/ {skip=0; next}
    !skip {print}' "$MD" > "$MD.tmp" && mv "$MD.tmp" "$MD"
else
  printf '\n%s\n' "$BLOCK" >> "$MD"
fi

echo "Installed skill -> $BASE/skills/human-messages"
echo "Config line     -> $MD"
echo "  $LINE"
