# human-messages

A Claude skill that writes messages the way people actually type them.

Short. Plain. Formal but casual. No em dashes, no "I hope this message finds you well", no AI tells. American or British.

```
Before: I hope this message finds you well! I wanted to reach out to let you know that the
        new feature has been successfully deployed — please don't hesitate to reach out.

After:  Hey Jay, quick heads up, the new feature's live on prod. Lmk if anything looks off.
```

It works for Slack, Teams, WhatsApp, texts, DMs, emails, client updates and replies. It doesn't touch docs, code comments or commit messages.

## Install

Works on macOS, Linux and Windows. Python 3 is only needed for the draft checker.

**macOS / Linux, all your projects (global):**

```bash
curl -fsSL https://raw.githubusercontent.com/mktawileh/human-messages/main/install.sh | bash
```

One project only (run from the project root):

```bash
curl -fsSL https://raw.githubusercontent.com/mktawileh/human-messages/main/install.sh | bash -s -- --project
```

**Windows (PowerShell), global:**

```powershell
irm https://raw.githubusercontent.com/mktawileh/human-messages/main/install.ps1 | iex
```

One project, or with options (download the script first):

```powershell
irm https://raw.githubusercontent.com/mktawileh/human-messages/main/install.ps1 -OutFile install.ps1
.\install.ps1 -Project -Locale UK -Signoff "Cheers, Sam"
```

PowerShell options mirror the bash ones: `-Project`, `-Dir`, `-Locale`, `-Tone`, `-Length`, `-Signoff`, `-Emoji`, `-Setup`, `-NoSetup`.

**As a Claude Code plugin:**

```
/plugin marketplace add mktawileh/human-messages
/plugin install human-messages@human-messages
```

The installer copies the skill into `.claude/skills/` and adds this block to your `CLAUDE.md`:

```
<!-- human-messages:start -->
## Messages
Every message a person will read (chat, DM, email, client reply): use the human-messages skill.
human-messages: locale=US tone=casual-pro length=short emoji=no
<!-- human-messages:end -->
```

The plugin route doesn't edit `CLAUDE.md`. Paste the block above yourself if you want the config.

## Your persona

The installer starts with a short interview (about a minute, every question optional) and saves your voice to `persona.md`:

```
name: Tawileh
locale: US
greeting: Hey {first},
signoff-email: Best, Tawileh
audience: team=casual, clients=casual-pro, leadership=casual-pro
uses: lmk, btw, all set
never: per my last email
quirks: no exclamation marks
samples:
- Hey Jay, fix is live on prod. Lmk if anything looks off.
- all set on my end
```

Claude reads it before every message: your greeting and sign-offs, how casual to be with each audience, the phrases you actually use, the ones you'd never say, and the rhythm of your real messages. The checker blocks your `never` words too.

- Global persona: `~/.claude/human-messages/persona.md`
- Project persona: `.claude/human-messages/persona.md` (commit it to share a team voice)

No terminal (CI, `curl | bash` without a TTY)? Skip it and ask Claude later: **"set up my messaging persona"**. Claude runs the same interview in chat and writes the file. Say it again anytime to change your voice, or just edit the file. Force the interview with `--setup`, skip it with `--no-setup`. A template lives at `skills/human-messages/templates/persona.md`.

The hard rules always win over the persona, so no persona can bring back em dashes.

## Configure

Pass options to the installer, or edit the line in `CLAUDE.md`. Re-running the installer replaces the line.

```bash
bash install.sh --locale UK --tone casual --signoff "Cheers, Sam"
```

| key | values | default |
|---|---|---|
| `locale` | `US`, `UK` | `US` |
| `tone` | `casual-pro`, `casual`, `formal` | `casual-pro` |
| `length` | `short` (60 words chat, 120 email), `medium` (double) | `short` |
| `signoff` | any text | none in chat |
| `emoji` | `no`, `light` (max 1) | `no` |
| `persona` | path to `persona.md` | found automatically |

## The rules

1. No em or en dashes, ever. Commas, periods or `->`.
2. No semicolons.
3. Contractions always.
4. Sentences up to 20 words, paragraphs up to 3 lines.
5. Lead with the point.
6. No AI phrases ("delve", "leverage", "seamless", "please don't hesitate"...).
7. No markdown headings, bold or tables in chat.
8. One clear ask.
9. One "thanks", max.
10. Output only the message.

Plus real shortcuts (fyi, btw, asap, lmk, eod, w/, &) and light US or UK idioms, matched to your locale's spelling.

## The checker

Claude runs `scripts/check.py` on every draft and fixes what it flags. You can use it too:

```bash
# Windows: "Hey, the build's green" | py -3 skills\human-messages\scripts\check.py
echo "Hey, the build's green — shipping now; will update." | python3 skills/human-messages/scripts/check.py
# em/en dash found: use a comma, a period or '->'
# semicolon: split into two sentences
```

Flags: `--locale US|UK`, `--length short|medium`, `--kind chat|email`, `--emoji no|light`, `--persona path/to/persona.md`. Exits 1 when something needs fixing.

## License

MIT
