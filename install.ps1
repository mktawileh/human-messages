# Install the human-messages skill and add its config line to CLAUDE.md (Windows).
#
#   irm https://raw.githubusercontent.com/mktawileh/human-messages/main/install.ps1 | iex
#   .\install.ps1 -Project [-Dir C:\path] -Locale UK -Signoff "Cheers, Sam"
#   options: -Locale US|UK  -Tone casual-pro|casual|formal  -Length short|medium
#            -Signoff "..."  -Emoji no|light  -Setup  -NoSetup
#
# Re-running updates the skill and replaces the config line. An existing
# persona is kept unless you pass -Setup.
[CmdletBinding()]
param(
  [switch]$Project, [string]$Dir = "",
  [ValidateSet("US","UK")][string]$Locale = "US",
  [ValidateSet("casual-pro","casual","formal")][string]$Tone = "casual-pro",
  [ValidateSet("short","medium")][string]$Length = "short",
  [string]$Signoff = "",
  [ValidateSet("no","light")][string]$Emoji = "no",
  [switch]$Setup, [switch]$NoSetup
)
$ErrorActionPreference = "Stop"
$Repo = "https://github.com/mktawileh/human-messages"
$Utf8 = New-Object System.Text.UTF8Encoding($false)

# Skill source: next to this script, or a fresh download (irm | iex).
$Src = $null
if ($PSScriptRoot) { $c = Join-Path $PSScriptRoot "skills\human-messages"; if (Test-Path (Join-Path $c "SKILL.md")) { $Src = $c } }
$Tmp = $null
if (-not $Src) {
  $Tmp = Join-Path ([IO.Path]::GetTempPath()) ("hm-" + [guid]::NewGuid())
  New-Item -ItemType Directory -Path $Tmp | Out-Null
  $zip = Join-Path $Tmp "hm.zip"
  Invoke-WebRequest "$Repo/archive/refs/heads/main.zip" -OutFile $zip -UseBasicParsing
  Expand-Archive $zip -DestinationPath $Tmp
  $Src = Join-Path $Tmp "human-messages-main\skills\human-messages"
}

if ($Project) {
  $Root = if ($Dir) { $Dir } else { (Get-Location).Path }
  $Base = Join-Path $Root ".claude"; $Md = Join-Path $Root "CLAUDE.md"
} else {
  $Base = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME ".claude" }
  $Md = Join-Path $Base "CLAUDE.md"
}
$Skills = Join-Path $Base "skills"; $Dest = Join-Path $Skills "human-messages"
New-Item -ItemType Directory -Force -Path $Skills | Out-Null
if (Test-Path $Dest) { Remove-Item -Recurse -Force $Dest }
Copy-Item -Recurse $Src $Dest

# ---------------------------------------------------------------- persona
$PDir = Join-Path $Base "human-messages"; $Persona = Join-Path $PDir "persona.md"
$Interactive = [Environment]::UserInteractive -and -not [Console]::IsInputRedirected
$DoSetup = if ($Setup) { $true } elseif ($NoSetup) { $false } else { $Interactive -and -not (Test-Path $Persona) }
if ($DoSetup -and -not $Interactive) { Write-Host 'No terminal for the persona interview. Ask Claude: "set up my messaging persona".'; $DoSetup = $false }

function Ask($q, $d) { $s = if ($d) { "$q [$d]" } else { $q }; $r = Read-Host $s; if ([string]::IsNullOrWhiteSpace($r)) { $d } else { $r } }

if ($DoSetup) {
  Write-Host "`nLet's build your messaging persona. Press Enter to keep a default.`n"
  $name   = Ask "1. Your name" ""
  $role   = Ask "2. Your role" ""
  $Locale = (Ask "3. US or UK English" $Locale).ToUpper()
  $Tone   = Ask "4. Default vibe (casual / casual-pro / formal)" $Tone
  $greet  = Ask "5. How you open a message" "Hey {first},"
  $sc     = Ask "6. Sign-off in chat (or none)" "none"
  $dflt   = if ($Signoff) { $Signoff } elseif ($name) { "Best, $name" } else { "Best" }
  $se     = Ask "7. Sign-off in email" $dflt; $Signoff = $se
  $aud    = Ask "8. Formality per audience" "team=casual, clients=casual-pro, leadership=casual-pro"
  $uses   = Ask "9. Shortcuts/phrases you use (comma list)" "btw, lmk, all set, sounds good"
  $never  = Ask "10. Words you'd never say (comma list)" ""
  $Emoji  = Ask "11. Emoji (no / light)" $Emoji
  $quirks = Ask "12. Habits (e.g. lowercase in Slack, no '!')" ""
  Write-Host "13. Paste 2-3 real messages you've sent, one per line. Empty line to finish:"
  $samples = @(); while ($true) { $l = Read-Host; if ([string]::IsNullOrWhiteSpace($l)) { break }; $samples += "- $l" }
  New-Item -ItemType Directory -Force -Path $PDir | Out-Null
  $body = @(
    "# Messaging persona", "<!-- Your voice. Claude reads this before every message. Edit freely. -->", "",
    "name: $name", "role: $role", "locale: $Locale", "tone: $Tone", "emoji: $Emoji", "",
    "greeting: $greet", "signoff-chat: $sc", "signoff-email: $se", "",
    "audience: $aud", "uses: $uses", "never: $never", "quirks: $quirks", "", "samples:"
  ) + $samples
  [IO.File]::WriteAllText($Persona, (($body -join "`n") + "`n"), $Utf8)
  Write-Host "`nPersona saved -> $Persona"
}

# ---------------------------------------------------------------- CLAUDE.md
$Line = "human-messages: locale=$Locale tone=$Tone length=$Length emoji=$Emoji"
if ($Signoff) { $Line += " signoff=`"$Signoff`"" }
if (Test-Path $Persona) {
  $p = if ($Project) { ".claude/human-messages/persona.md" } else { $Persona -replace '\\','/' }
  $Line += " persona=$p"
}
$Block = @("<!-- human-messages:start -->", "## Messages",
  "Every message a person will read (chat, DM, email, client reply): use the human-messages skill.",
  $Line, "<!-- human-messages:end -->")

$out = New-Object System.Collections.Generic.List[string]; $skip = $false; $done = $false
if (Test-Path $Md) {
  foreach ($l in [IO.File]::ReadAllLines($Md)) {
    if ($l.StartsWith("<!-- human-messages:start -->")) { $out.AddRange([string[]]$Block); $skip = $true; $done = $true; continue }
    if ($l.StartsWith("<!-- human-messages:end -->")) { $skip = $false; continue }
    if (-not $skip) { $out.Add($l) }
  }
}
if (-not $done) { $out.Add(""); $out.AddRange([string[]]$Block) }
[IO.File]::WriteAllText($Md, (($out -join "`n") + "`n"), $Utf8)

if ($Tmp) { Remove-Item -Recurse -Force $Tmp }
Write-Host "Installed skill -> $Dest"
Write-Host "Config line     -> $Md"
Write-Host "  $Line"
if (-not (Test-Path $Persona)) { Write-Host 'Tip: ask Claude "set up my messaging persona" to build your voice.' }
if (-not (Get-Command py -ErrorAction SilentlyContinue) -and -not (Get-Command python -ErrorAction SilentlyContinue)) {
  Write-Host "Note: Python 3 not found. The skill still works; the draft checker needs Python (winget install Python.Python.3.12)."
}
