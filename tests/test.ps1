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
    Check 'version'          { keys --version }                'keys 0.3'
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

    # --- control characters are stripped
    $esc = [char]27
    [System.IO.File]::WriteAllText((Join-Path $dir 'evil.txt'), "evil | x | $esc[31mred$esc[0m text`r`n")
    $got = (keys -l red | Out-String)
    if ($got -like '*red*' -and $got -notmatch $esc) { Ok } else { Bad 'control characters not stripped' }
    Remove-Item (Join-Path $dir 'evil.txt')

    # --- export
    Check 'export title'     { keys -x }                       '# Keyboard shortcuts'
    Check 'export module'    { keys -x }                       '## macos'
    Check 'export row'       { keys -x }                       "| $cmdQ | quit app |"
    $got = (keys -x k68 | Out-String)
    if ($got -like '*## k68*' -and $got -notlike '*## macos*' -and $got -notlike '*## empty*') { Ok } else { Bad "export filter`n$got" }
    [System.IO.File]::WriteAllText((Join-Path $dir 'bt.txt'), "macos | x`` | cycle windows`n")
    # -like treats the backtick as an escape character, so compare with Contains
    if ((keys -x cycle | Out-String).Contains('| x\` | cycle windows |')) { Ok } else { Bad 'export escapes backticks' }
    Remove-Item (Join-Path $dir 'bt.txt')
    Check 'export nothing'   { keys -x zzz-nothing }           'nothing to export'

    # --- editor: flags work, the value is never run as code
    $env:EDITOR = 'echo --wait'
    Check 'edit with flags'  { keys -e k68 }                   '--wait'
    $pwned = Join-Path $tmp 'pwned'
    $env:EDITOR = "echo `$(New-Item -ItemType File -Path '$pwned')"
    keys -e k68 | Out-Null
    if (-not (Test-Path $pwned)) { Ok } else { Bad 'EDITOR value was executed as code' }
    Remove-Item Env:EDITOR

    # --- fzf header and colors (stub fzf; Linux and macOS only)
    if ($IsLinux -or $IsMacOS) {
        $bin = Join-Path $tmp 'bin'
        New-Item -ItemType Directory -Path $bin | Out-Null
        $stub = Join-Path $bin 'fzf'
        Set-Content -LiteralPath $stub -Value "#!/bin/sh`nfor a; do case `"`$a`" in --header=*) echo `"header=`${a#--header=}`";; --ansi) echo ansi=on;; esac; done`ncat" -Encoding ASCII
        chmod +x $stub
        $oldPath = $env:PATH
        $env:PATH = $bin + [System.IO.Path]::PathSeparator + $env:PATH
        $got = (keys | Out-String)
        if ($got -like '*header=modules: empty 0*k68 1*' -and $got -like '*ansi=on*' -and $got -notmatch $esc) { Ok } else { Bad "fzf header/colors`n$got" }
        $env:NO_COLOR = '1'
        $got = (keys | Out-String)
        if ($got -notlike '*ansi=on*') { Ok } else { Bad 'NO_COLOR did not turn colors off' }
        Remove-Item Env:NO_COLOR
        $env:PATH = $oldPath
    }

    # --- single-file mode (0.1 behaviour)
    $single = Join-Path (Join-Path $tmp 'single') 'shortcuts.txt'
    $env:KEYS_FILE = $single
    Check 'file: path'       { keys -p }                       $single
    Check 'file: missing'    { keys -l }                       'no shortcut file'
    Check 'file: add'        { keys -a vim ':wq' 'save and quit' } -Empty
    Check 'file: list'       { keys -l }                       'save and quit'
    Check 'file: export'     { keys -x }                       '## shortcuts'
    Check 'file: no folder'  { keys -l backtick }              -Empty
    if (-not (Test-Path (Join-Path $dir 'vim.txt'))) { Ok } else { Bad 'single-file add wrote a module' }
    Remove-Item Env:KEYS_FILE

    # --- example modules read cleanly
    $env:KEYS_DIR = Join-Path $root 'examples'
    Check 'example windows'  { keys -l 'Win+L' }               'lock screen'
    Check 'example k68'      { keys -l 'Fn+Win' }              'Win key'
    # expected counts are read from the files, so adding a line to an example never breaks the test
    $mods = (keys -m | Out-String)
    foreach ($f in Get-ChildItem -LiteralPath (Join-Path $root 'examples') -Filter '*.txt') {
        $n = @(Get-Content -LiteralPath $f.FullName -Encoding UTF8 | Where-Object { $_ -notmatch '^\s*#' -and $_ -notmatch '^\s*$' }).Count
        if ($mods -match ('(?m)^' + [regex]::Escape($f.BaseName) + '\s+' + $n + '\s*$')) { Ok } else { Bad "module count for $($f.BaseName): expected $n`n$mods" }
    }
}
finally {
    Remove-Item -Recurse -Force $tmp
}

Write-Host "pwsh: $script:pass passed, $script:fail failed"
if ($script:fail -gt 0) { exit 1 }
