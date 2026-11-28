# Tests for keys.ps1. Run with: pwsh -NoProfile -File tests/test.ps1
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("keys-test-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
$dir = Join-Path $tmp 'keys'
$env:KEYS_DIR = $dir
Remove-Item Env:KEYS_FILE -ErrorAction SilentlyContinue
# Built from a code point so this file stays ASCII (Windows PowerShell 5.1 reads BOM-less scripts as ANSI)
$cmdQ = "$([char]0x2318)Q"

. (Join-Path $root 'keys.ps1')

$script:pass = 0
$script:fail = 0
function Ok { $script:pass++ }
function Bad([string]$Msg) { $script:fail++; Write-Host "FAIL $Msg" }
function Check([string]$Name, [scriptblock]$Code, [string]$Expect, [switch]$Empty) {
    $out = (& $Code 2>&1 | Out-String).Trim()
    $good = if ($Empty) { $out -eq '' } else { $out -like "*$Expect*" }
    if ($good) { Ok } else { Bad "$Name`n  output: $out" }
}

try {
    # --- basics
    Check 'help'             { keys -h }                       'usage:'
    Check 'version'          { keys --version }                'keys 0.2'
    Check 'path is folder'   { keys -p }                       $dir
    Check 'no modules'       { keys -l }                       'no modules in'
    Check 'unknown option'   { keys -z }                       'unknown option'
    Check 'add needs 3 args' { keys -a windows 'Win+L' }       'usage: keys -a'

    # --- add creates one module per app
    Check 'add macos'        { keys -a macos $cmdQ 'quit app' } -Empty
    Check 'add windows'      { keys -a windows 'Win+L' 'lock screen' } -Empty
    Check 'add k68'          { keys -a k68 'Fn+Esc' 'backtick' } -Empty
    foreach ($m in 'macos', 'windows', 'k68') {
        if (Test-Path -LiteralPath (Join-Path $dir "$m.txt")) { Ok } else { Bad "module file $m.txt not created" }
    }
    Check 'bad module name'  { keys -a '..\evil' 'x' 'y' }    'invalid module'
    Check 'hidden module'    { keys -a '.hidden' 'x' 'y' }    'invalid module'
    if (-not (Test-Path (Join-Path $tmp 'evil.txt'))) { Ok } else { Bad 'path traversal wrote outside the folder' }

    $want = "macos      | $cmdQ               | quit app"
    $got = (keys -l macos | Out-String).Trim()
    if ($got -eq $want) { Ok } else { Bad "add format`n  got:  $got`n  want: $want" }

    # File written by PowerShell must be UTF-8 without BOM, so the shell version reads the same bytes
    $bytes = [System.IO.File]::ReadAllBytes((Join-Path $dir 'macos.txt'))
    if (-not ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB)) { Ok } else { Bad 'file has a BOM' }

    # --- reading across modules
    Check 'list merges'      { keys -l }                       'lock screen'
    Check 'list filter'      { keys -l k68 }                   'Fn+Esc'
    Check 'list no match'    { keys -l nothing-here }          -Empty

    Set-Content -LiteralPath (Join-Path $dir 'empty.txt') -Value '# only a comment' -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $dir 'notes.md') -Value 'junk | ignored | not a module' -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $dir 'notes.txtx') -Value 'junk | ignored | wrong extension' -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $dir '.secret.txt') -Value 'junk | ignored | hidden' -Encoding ASCII
    Check 'non-txt ignored'  { keys -l junk }                  -Empty

    $got = (keys -m | Out-String).Trim() -replace "`r", ''
    $want = "empty            0`nk68              1`nmacos            1`nwindows          1"
    if ($got -eq $want) { Ok } else { Bad "modules output`n  got:`n$got`n  want:`n$want" }

    # --- single-file mode (0.1 behaviour)
    $single = Join-Path (Join-Path $tmp 'single') 'shortcuts.txt'
    $env:KEYS_FILE = $single
    Check 'file: path'       { keys -p }                       $single
    Check 'file: missing'    { keys -l }                       'no shortcut file'
    Check 'file: add'        { keys -a vim ':wq' 'save and quit' } -Empty
    Check 'file: list'       { keys -l }                       'save and quit'
    Check 'file: no folder'  { keys -l backtick }              -Empty
    if (-not (Test-Path (Join-Path $dir 'vim.txt'))) { Ok } else { Bad 'single-file add wrote a module' }
    Remove-Item Env:KEYS_FILE

    # --- example modules read cleanly
    $env:KEYS_DIR = Join-Path $root 'examples'
    Check 'example windows'  { keys -l 'Win+L' }               'lock screen'
    Check 'example k68'      { keys -l 'Fn+Win' }              'Win key'
    $mods = (keys -m | Out-String)
    if ($mods -match 'k68\s+23' -and $mods -match 'macos\s+18' -and $mods -match 'windows\s+15' -and $mods -match 'tmux\s+45') { Ok } else { Bad "example module counts`n$mods" }
}
finally {
    Remove-Item -Recurse -Force $tmp
}

Write-Host "pwsh: $script:pass passed, $script:fail failed"
if ($script:fail -gt 0) { exit 1 }
