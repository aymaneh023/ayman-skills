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
