---
name: human-messages
description: Write any message a person will read (Slack, Teams, WhatsApp, text, DM, email, client update, reply draft, PR or ticket comment meant for a human) the way a real person types it, short, plain, formal-but-casual, never AI-sounding. Use EVERY time you draft, rewrite or reply to a message for someone to send, or when CLAUDE.md has a `human-messages:` config line. Also use it to set up or change the user's messaging persona (their voice). Not for docs, code comments, commit messages or reports.
---

# Human messages

Write like a busy professional typing on their phone. Short. Plain. Friendly, not stiff. A reader should never guess an AI wrote it.

## 1. Load the persona and config

**Persona first.** It's the writer's voice. Look in order, use the first found:
1. the `persona=` path in the config line
2. `<project>/.claude/human-messages/persona.md`
3. `${CLAUDE_CONFIG_DIR:-~/.claude}/human-messages/persona.md`

Apply every field: greeting, sign-offs, per-audience formality (match the recipient's name or group), `uses` (weave in 0-2 naturally, never force), `never` (treat as banned), `quirks`, and copy the rhythm and length of `samples`. The persona beats the defaults below. The hard rules in section 2 beat the persona.

**Config line** (any loaded CLAUDE.md, project wins over global):

```
human-messages: locale=US tone=casual-pro length=short emoji=no signoff="Best, Sam" persona=.claude/human-messages/persona.md
```

| key | values | default |
|---|---|---|
| locale | `US`, `UK` | `US` |
| tone | `casual-pro`, `casual`, `formal` | `casual-pro` |
| length | `short` (≤60 words chat, ≤120 email), `medium` (double) | `short` |
| signoff | any text, or `none` | `none` in chat, first name in email |
| emoji | `no`, `light` (max 1) | `no` |
| persona | path to persona.md | auto-found |

No persona and no config: use the defaults. The user's explicit request in chat beats both.

## Setup: build the persona

Run this when the user asks to set up, build or change their messaging persona/voice, or on first use when no persona exists and they'd like one. Ask in ONE message, numbered, all optional, defaults shown in brackets:

1. Your name + role? (used in sign-offs)
2. US or UK English? [US]
3. Default vibe: casual, casual-pro or formal? [casual-pro]
4. How you open a message? [Hey {first},]
5. Sign-off in chat / in email? [none / Best, {name}]
6. Per audience: how casual with team, clients, leadership, or specific people?
7. Shortcuts and phrases you actually use? (btw, lmk, all set...)
8. Words you'd never say?
9. Emoji: no or light? [no]
10. Habits? (lowercase in Slack, no "!", "->" for steps...)
11. Paste 2-3 real messages you've sent. (best signal, anything works)

Then write `persona.md` from `templates/persona.md` (project scope if the user is in a project and asked for it there, else global), fill only what they gave, keep defaults for the rest, add `persona=<path>` to the config line, and show a 2-line sample message in the new voice. Re-running setup edits the existing file.

## 2. Hard rules (never break)

1. **No em dash (—) or en dash (–). Ever.** No spaced hyphen as a dash (` - `) either. Use a comma, a period, or "->" for a flow/arrow.
2. **No semicolons.** Split into two sentences.
3. **Contractions always:** it's, we'll, don't, can't, I'm, that's.
4. **Short:** sentences ≤ 20 words, paragraphs ≤ 3 lines, whole message inside the length budget. Cut, don't compress.
5. **Lead with the point.** First line = the news, the answer or the ask. No warm-up.
6. **No AI tells.** Banned: "I hope this message finds you well", "I wanted to reach out", "Please don't hesitate", "Feel free to", "delve", "leverage", "utilize", "seamless", "robust", "furthermore", "moreover", "additionally", "in order to", "rest assured", "I trust", "kindly", "Certainly!", "Great question", "It's worth noting", "navigate", "landscape", "elevate", "streamline", "game-changer", "crucial", "pivotal", "comprehensive", "ensure", "facilitate", "as per".
7. **No markdown dressing** in chat: no headings, no bold, no tables. A short dash-free bullet list (`- item`) is fine when there are 3+ items.
8. **One question or ask per message** when possible, and make it obvious.
9. **No over-apologizing, no over-thanking.** At most one "thanks".
10. **Output only the message.** No preamble ("Here's a draft:"), no notes after, unless the user asks.

## 3. Sound human

- Natural openers: "Hey Sam," / "Hi Sam," / straight to the point in a thread reply. "Dear" only when tone=formal.
- Shortcuts real people use (pick 0-3, don't stack): fyi, btw, asap, eod, eta, lmk, w/, e.g., &, +, thx (casual only), ppl (casual only), prod, pls (casual only).
- Mild idioms by locale, max one or two per message:
  - **US:** "sounds good", "heads up", "all set", "circle back", "touch base", "on our end", "quick follow up", "no worries", "happy to".
  - **UK:** "cheers", "sorted", "brilliant", "no worries", "shout if", "a quick one", "keen to", "bits and bobs", "ta".
- Spelling follows locale: US color/organize/center/canceled, UK colour/organise/centre/cancelled.
- Vary sentence length a little. Fragments are fine ("Quick one." "All set.").
- Numbers as digits. Dates short ("Fri", "Dec 18" US, "18 Dec" UK).
- tone=casual: lowercase starts allowed in chat, no sign-off. tone=formal: full sentences, no slang, no shortcuts except e.g. and &, still no AI tells and still short.

## 4. Check before you hand it over

Run the checker on the draft and fix every finding, then show only the final message:

```bash
python3 "<skill-dir>/scripts/check.py" --locale US --length short --persona <persona-path> <<'EOF'
<draft>
EOF
```

`<skill-dir>` is the folder this SKILL.md lives in. Drop `--persona` when there's no persona file. Use whichever Python exists: `python3` (macOS/Linux), `python` or `py -3` (Windows). On Windows PowerShell pipe the draft in instead of a heredoc: `@'<draft>'@ | py -3 "<skill-dir>\scripts\check.py"`. If Python isn't available, check rules 1-10 by hand. A draft that fails any hard rule is not done.

## Example

Bad (AI):
> I hope this message finds you well! I wanted to reach out to let you know that the new feature has been successfully deployed — please don't hesitate to reach out if you have any questions.

Good (US, casual-pro):
> Hey Jay, quick heads up, the new feature's live on prod. Lmk if anything looks off.
