#!/usr/bin/env python3
"""Lint a message draft against the human-messages rules.

Usage: python3 check.py [--locale US|UK] [--length short|medium] [--kind chat|email]
                        [--emoji no|light] [--persona persona.md] < draft.txt
A persona file adds its `never:` words to the banned list and supplies locale/emoji
defaults (explicit flags win).
Exit 0 = clean, 1 = findings (printed one per line).
"""
import argparse
import re
import sys

BANNED = [
    "i hope this message finds you well", "i hope this finds you well", "i wanted to reach out",
    "please don't hesitate", "please do not hesitate", "feel free to", "delve", "leverage",
    "utilize", "utilise", "seamless", "robust", "furthermore", "moreover", "additionally",
    "in order to", "rest assured", "i trust", "kindly", "certainly!", "great question",
    "it's worth noting", "it is worth noting", "navigate", "landscape", "elevate", "streamline",
    "game-changer", "game changer", "crucial", "pivotal", "comprehensive", "ensure",
    "facilitate", "as per", "here's a draft", "here is a draft",
]

UNCONTRACTED = [
    "do not", "does not", "did not", "cannot", "can not", "will not", "would not", "should not",
    "is not", "are not", "was not", "were not", "have not", "has not", "it is", "that is",
    "i am", "we are", "you are", "they are", "we will", "i will", "you will", "it will",
    "let us", "we have", "i have",
]

US_TO_UK = {
    "color": "colour", "favorite": "favourite", "organize": "organise", "organized": "organised",
    "center": "centre", "canceled": "cancelled", "analyze": "analyse", "realize": "realise",
    "prioritize": "prioritise", "behavior": "behaviour", "license": "licence", "catalog": "catalogue",
}
UK_ONLY_IDIOMS = ["cheers", "brilliant", "sorted", "bits and bobs", " ta.", "shout if"]

LIMITS = {"short": {"chat": 60, "email": 120}, "medium": {"chat": 120, "email": 240}}
EMOJI_RE = re.compile("[\U0001F300-\U0001FAFF\U00002600-\U000027BF]")


def words(text):
    return re.findall(r"[A-Za-z0-9'&+/@.-]+", text)


def read_persona(path):
    """Return {key: value} from the simple `key: value` lines of persona.md."""
    out = {}
    try:
        with open(path, encoding="utf-8-sig") as f:
            for line in f:
                m = re.match(r"^([a-z-]+):\s*(.+?)\s*$", line.strip())
                if m:
                    out[m.group(1)] = m.group(2)
    except OSError:
        pass
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--persona", default=None)
    ap.add_argument("--locale", default=None, choices=["US", "UK"])
    ap.add_argument("--length", default="short", choices=["short", "medium"])
    ap.add_argument("--kind", default=None, choices=["chat", "email"])
    ap.add_argument("--emoji", default=None, choices=["no", "light"])
    a = ap.parse_args()
    persona = read_persona(a.persona) if a.persona else {}
    a.locale = a.locale or (persona.get("locale", "US").upper() if persona.get("locale", "US").upper() in ("US", "UK") else "US")
    a.emoji = a.emoji or (persona.get("emoji", "no") if persona.get("emoji") in ("no", "light") else "no")
    never = [w.strip().lower() for w in persona.get("never", "").split(",") if w.strip()]

    # Windows consoles default to a legacy code page; read and print UTF-8 so
    # em dashes and emoji are detected the same on every OS.
    for stream in (sys.stdin, sys.stdout):
        try:
            stream.reconfigure(encoding="utf-8", errors="replace")
        except (AttributeError, ValueError):
            pass
    text = sys.stdin.read().strip()
    plain = re.sub(r"\b(e\.g|i\.e|etc|vs|approx)\.", r"\1", text, flags=re.I)
    if not text:
        print("empty draft")
        return 1
    low = " " + text.lower() + " "
    kind = a.kind or ("email" if re.search(r"^(subject:|dear |hi |hey |hello )", low.strip(), re.M) and len(text.splitlines()) > 6 else "chat")
    out = []

    if "—" in text or "–" in text:
        out.append("em/en dash found: use a comma, a period or '->'")
    if re.search(r"\S - \S", text):
        out.append("spaced hyphen used as a dash: use a comma or a period")
    if ";" in text:
        out.append("semicolon: split into two sentences")
    for b in BANNED:
        if b in low:
            out.append(f"AI phrase: '{b}'")
    for w in never:
        if w in low:
            out.append(f"persona says never: '{w}'")
    for u in UNCONTRACTED:
        if re.search(rf"\b{re.escape(u)}\b", low):
            out.append(f"use a contraction instead of '{u}'")
    if re.search(r"^\s*#{1,6} ", text, re.M) or "**" in text or re.search(r"^\s*\|.*\|\s*$", text, re.M):
        out.append("markdown heading/bold/table: plain text only")
    if text.count("!") > 1:
        out.append("more than one '!'")
    emojis = EMOJI_RE.findall(text)
    if a.emoji == "no" and emojis:
        out.append("emoji not allowed (emoji=no)")
    if a.emoji == "light" and len(emojis) > 1:
        out.append("max 1 emoji (emoji=light)")

    for us, uk in US_TO_UK.items():
        if a.locale == "US" and re.search(rf"\b{uk}\b", low):
            out.append(f"US spelling: '{uk}' -> '{us}'")
        if a.locale == "UK" and re.search(rf"\b{us}\b", low):
            out.append(f"UK spelling: '{us}' -> '{uk}'")
    if a.locale == "US":
        for i in UK_ONLY_IDIOMS:
            if i in low:
                out.append(f"UK idiom in a US message: '{i.strip()}'")

    body_lines = [l for l in text.splitlines()
                  if not re.match(r"^\s*(subject:|best|thanks|cheers|regards)", l.lower())
                  and not re.match(r"\s*([-*]|\d+[.)])\s", l)]
    sentences = re.split(r"(?<=[.!?])\s+|\n+", re.sub(r"\b(e\.g|i\.e|etc|vs|approx)\.", r"\1", "\n".join(body_lines), flags=re.I))
    for s in sentences:
        n = len(words(s))
        if n > 20 and not s.strip().startswith(("-", "1", "2", "3", "4", "5")):
            out.append(f"sentence over 20 words ({n}): '{s.strip()[:50]}...'")
    for para in re.split(r"\n\s*\n", plain):
        lines = [l for l in para.splitlines() if l.strip() and not re.match(r"\s*([-*]|\d+[.)])\s", l)]
        if len(re.findall(r"[.!?](\s|$)", " ".join(lines))) > 3:
            out.append("paragraph over 3 sentences: split or cut")

    limit = LIMITS[a.length][kind]
    total = len(words(text))
    if total > limit:
        out.append(f"too long for {a.length} {kind}: {total} words (max {limit}), cut it")

    for line in out:
        print(line)
    if not out:
        print(f"ok ({kind}, {total} words)")
    return 1 if out else 0


if __name__ == "__main__":
    sys.exit(main())
