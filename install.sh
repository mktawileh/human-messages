#!/usr/bin/env bash
# Install the human-messages skill and add its config line to CLAUDE.md.
# macOS and Linux (bash 3.2+). Windows: use install.ps1.
#
#   ./install.sh                         # global: ~/.claude (or $CLAUDE_CONFIG_DIR)
#   ./install.sh --project [dir]         # one project: <dir>/.claude/skills + <dir>/CLAUDE.md
#   options: --locale US|UK  --tone casual-pro|casual|formal  --length short|medium
#            --signoff "Best, Sam"  --emoji no|light
#            --setup      always run the persona interview
#            --no-setup   skip it (default when there's no terminal)
#
# The interview builds persona.md, your messaging voice. Re-running updates the
# skill and replaces the config line (idempotent). An existing persona is kept
# unless you pass --setup.
set -euo pipefail

REPO="https://github.com/mktawileh/human-messages"
SCOPE=global; DIR=""; LOCALE=US; TONE=casual-pro; LENGTH=short; SIGNOFF=""; EMOJI=no; SETUP=auto
while [ $# -gt 0 ]; do
  case "$1" in
    --project) SCOPE=project; if [ $# -gt 1 ] && [ "${2#--}" = "$2" ]; then DIR="$2"; shift; fi ;;
    --global) SCOPE=global ;;
    --locale) LOCALE="$2"; shift ;;
    --tone) TONE="$2"; shift ;;
    --length) LENGTH="$2"; shift ;;
    --signoff) SIGNOFF="$2"; shift ;;
    --emoji) EMOJI="$2"; shift ;;
    --setup) SETUP=yes ;;
    --no-setup) SETUP=no ;;
    -h|--help) sed -n 2,15p "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

# Where the skill source is: next to this script, or a fresh clone (curl | bash).
SRC="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)/skills/human-messages"
if [ ! -f "$SRC/SKILL.md" ]; then
  TMP="$(mktemp -d 2>/dev/null || mktemp -d -t hm)"; trap 'rm -rf "$TMP"' EXIT
  if command -v git >/dev/null 2>&1; then
    git clone -q --depth 1 "$REPO" "$TMP/hm"
  else
    mkdir -p "$TMP/hm"
    curl -fsSL "$REPO/archive/refs/heads/main.tar.gz" | tar -xz -C "$TMP/hm" --strip-components=1
  fi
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

# ---------------------------------------------------------------- persona
PDIR="$BASE/human-messages"; PERSONA="$PDIR/persona.md"
TTY=""; { [ -r /dev/tty ] && : < /dev/tty; } 2>/dev/null && TTY=/dev/tty
if [ "$SETUP" = auto ]; then
  if [ -n "$TTY" ] && [ ! -f "$PERSONA" ]; then SETUP=yes; else SETUP=no; fi
fi
if [ "$SETUP" = yes ] && [ -z "$TTY" ]; then
  echo "No terminal for the persona interview. Ask Claude: \"set up my messaging persona\"." >&2; SETUP=no
fi

ask() { # ask "Question" "default" -> REPLY
  local q="$1" d="$2"; printf '%s%s: ' "$q" "${d:+ [$d]}" > "$TTY"
  IFS= read -r REPLY < "$TTY" || REPLY=""; [ -z "$REPLY" ] && REPLY="$d"; return 0
}

if [ "$SETUP" = yes ]; then
  echo; echo "Let's build your messaging persona. Press Enter to keep a default." > "$TTY"; echo > "$TTY"
  ask "1. Your name" ""; P_NAME="$REPLY"
  ask "2. Your role" ""; P_ROLE="$REPLY"
  ask "3. US or UK English" "$LOCALE"; LOCALE="$(echo "$REPLY" | tr a-z A-Z)"
  ask "4. Default vibe (casual / casual-pro / formal)" "$TONE"; TONE="$REPLY"
  ask "5. How you open a message" "Hey {first},"; P_GREET="$REPLY"
  ask "6. Sign-off in chat (or none)" "none"; P_SC="$REPLY"
  ask "7. Sign-off in email" "${SIGNOFF:-Best, ${P_NAME:-me}}"; P_SE="$REPLY"; SIGNOFF="$P_SE"
  ask "8. Formality per audience" "team=casual, clients=casual-pro, leadership=casual-pro"; P_AUD="$REPLY"
  ask "9. Shortcuts/phrases you use (comma list)" "btw, lmk, all set, sounds good"; P_USES="$REPLY"
  ask "10. Words you'd never say (comma list)" ""; P_NEVER="$REPLY"
  ask "11. Emoji (no / light)" "$EMOJI"; EMOJI="$REPLY"
  ask "12. Habits (e.g. lowercase in Slack, no '!')" ""; P_QUIRKS="$REPLY"
  echo "13. Paste 2-3 real messages you've sent, one per line. Empty line to finish:" > "$TTY"
  P_SAMPLES=""
  while IFS= read -r l < "$TTY"; do [ -z "$l" ] && break; P_SAMPLES="$P_SAMPLES- $l"$'\n'; done
  mkdir -p "$PDIR"
  {
    echo "# Messaging persona"
    echo "<!-- Your voice. Claude reads this before every message. Edit freely. -->"
    echo
    echo "name: ${P_NAME}"
    echo "role: ${P_ROLE}"
    echo "locale: ${LOCALE}"
    echo "tone: ${TONE}"
    echo "emoji: ${EMOJI}"
    echo
    echo "greeting: ${P_GREET}"
    echo "signoff-chat: ${P_SC}"
    echo "signoff-email: ${P_SE}"
    echo
    echo "audience: ${P_AUD}"
    echo "uses: ${P_USES}"
    echo "never: ${P_NEVER}"
    echo "quirks: ${P_QUIRKS}"
    echo
    echo "samples:"
    printf '%s' "$P_SAMPLES"
  } > "$PERSONA"
  echo > "$TTY"; echo "Persona saved -> $PERSONA" > "$TTY"
fi

LINE="human-messages: locale=$LOCALE tone=$TONE length=$LENGTH emoji=$EMOJI"
[ -n "$SIGNOFF" ] && LINE="$LINE signoff=\"$SIGNOFF\""
if [ -f "$PERSONA" ]; then
  if [ "$SCOPE" = project ]; then LINE="$LINE persona=.claude/human-messages/persona.md"; else LINE="$LINE persona=$PERSONA"; fi
fi
BLOCK="<!-- human-messages:start -->
## Messages
Every message a person will read (chat, DM, email, client reply): use the human-messages skill.
$LINE
<!-- human-messages:end -->"

touch "$MD"
# Replace an existing block or append one. Pure bash: BSD awk (macOS) rejects
# multi-line -v values, so no awk here.
OUT="$MD.hm.tmp"; SKIP=0; DONE=0
: > "$OUT"
while IFS= read -r l || [ -n "$l" ]; do
  case "$l" in
    "<!-- human-messages:start -->"*) printf '%s\n' "$BLOCK" >> "$OUT"; SKIP=1; DONE=1; continue ;;
    "<!-- human-messages:end -->"*) SKIP=0; continue ;;
  esac
  [ "$SKIP" = 0 ] && printf '%s\n' "$l" >> "$OUT"
done < "$MD"
[ "$DONE" = 0 ] && printf '\n%s\n' "$BLOCK" >> "$OUT"
mv "$OUT" "$MD"

echo "Installed skill -> $BASE/skills/human-messages"
echo "Config line     -> $MD"
echo "  $LINE"
[ -f "$PERSONA" ] || echo "Tip: ask Claude \"set up my messaging persona\" to build your voice."
