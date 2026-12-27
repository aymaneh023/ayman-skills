# Links every skill in skills/ into each tool's skill folder (Windows junctions).
$targets = @("$HOME\.claude\skills", "$HOME\.codex\skills", "$HOME\.copilot\skills")
foreach ($skill in Get-ChildItem "$PSScriptRoot\skills" -Directory) {
    foreach ($root in $targets) {
        New-Item -ItemType Directory -Force $root | Out-Null
        $link = Join-Path $root $skill.Name
        if (Test-Path $link) {
            # Leave a real folder alone; it is not ours to replace.
            if ((Get-Item $link).LinkType -ne 'Junction') { Write-Warning "skip $link (exists, not a link)" }
            continue
        }
        New-Item -ItemType Junction -Path $link -Target $skill.FullName | Out-Null
        Write-Output "linked $link"
    }
}

# Vendor skills: clones the vendor repos into ~/dev/vendor (pulls nothing) and links the
# skills in vendor-links.txt into Claude Code. Skips a clone or link that exists.
$vendor = "$HOME\dev\vendor"
New-Item -ItemType Directory -Force $vendor | Out-Null
$repos = [ordered]@{
    "mattpocock-skills"         = "https://github.com/mattpocock/skills.git"
    "phassle-skills"            = "https://github.com/phassle/skills.git"
    "phassle-multi-code-review" = "https://github.com/phassle/multi-code-review.git"
    "ponytail"                  = "https://github.com/DietrichGebert/ponytail.git"
}
foreach ($name in $repos.Keys) {
    if (-not (Test-Path "$vendor\$name")) { git clone $repos[$name] "$vendor\$name" }
}
New-Item -ItemType Directory -Force "$HOME\.claude\skills" | Out-Null
foreach ($line in Get-Content "$PSScriptRoot\vendor-links.txt") {
    $parts = $line.Trim() -split '\s+', 2
    if ($parts.Count -lt 2) { continue }
    $target = Join-Path $vendor ($parts[1] -replace '/', '\')
    $link = "$HOME\.claude\skills\$($parts[0])"
    if (-not (Test-Path $target)) { Write-Warning "missing $target (vendor repo moved it?)"; continue }
    if (Test-Path $link) {
        if ((Get-Item $link).LinkType -ne 'Junction') { Write-Warning "skip $link (exists, not a link)" }
        continue
    }
    New-Item -ItemType Junction -Path $link -Target $target | Out-Null
    Write-Output "linked $link"
}

# Harness: copies CLAUDE.md, the status line and the hooks into ~/.claude (a file that
# differs is kept as <name>.bak-before-install first), then merges the settings.
# Needs jq on PATH (winget install jqlang.jq); the hooks and status line use it too.
$claude = "$HOME\.claude"
New-Item -ItemType Directory -Force "$claude\hooks" | Out-Null
function Copy-Harness($from, $to) {
    if ((Test-Path $to) -and ((Get-FileHash $from).Hash -eq (Get-FileHash $to).Hash)) { return }
    if (Test-Path $to) { Copy-Item $to "$to.bak-before-install" -Force }
    Copy-Item $from $to -Force
    Write-Output "copied $to"
}
Copy-Harness "$PSScriptRoot\harness\claude\CLAUDE.md" "$claude\CLAUDE.md"
Copy-Harness "$PSScriptRoot\harness\claude\statusline-command.sh" "$claude\statusline-command.sh"
foreach ($hook in Get-ChildItem "$PSScriptRoot\harness\claude\hooks" -Filter *.sh) {
    Copy-Harness $hook.FullName "$claude\hooks\$($hook.Name)"
}

# Settings: merge, never replace. See harness/merge-settings.jq for the rules.
if (-not (Get-Command jq -ErrorAction SilentlyContinue)) {
    Write-Warning "jq not found: settings not merged. Run: winget install jqlang.jq"
    return
}
$settings = "$claude\settings.json"
if (-not (Test-Path $settings)) { [IO.File]::WriteAllText($settings, '{}') }
$dir = $claude -replace '\\', '/'
$merged = jq -n --slurpfile cur $settings --slurpfile tpl "$PSScriptRoot\harness\claude\settings.json" `
    --slurpfile hooks "$PSScriptRoot\harness\claude\hooks.json" --arg dir $dir --arg os windows `
    -f "$PSScriptRoot\harness\merge-settings.jq"
if ($LASTEXITCODE -ne 0) { Write-Warning "jq failed: settings not merged"; return }
$old = (jq -S . $settings) -join "`n"
$new = ($merged | jq -S .) -join "`n"
if ($old -ne $new) {
    Copy-Item $settings "$settings.bak-before-install" -Force
    [IO.File]::WriteAllText($settings, ($merged -join "`n"), (New-Object Text.UTF8Encoding $false))
    Write-Output "merged $settings (old one in settings.json.bak-before-install)"
}
