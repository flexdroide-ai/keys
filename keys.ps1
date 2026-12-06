# keys: a tiny plain-text keyboard shortcut cheatsheet for your terminal.
# PowerShell version (Windows PowerShell 5.1 and PowerShell 7+).
# Dot-source it from your profile ($PROFILE):
#
#   . "$HOME\keys\keys.ps1"
#
# Shortcuts live in modules: every *.txt file in the keys folder is one module
# (macos.txt, windows.txt, k68.txt, tmux.txt...). One shortcut per line:
#
#   app | keys | action
#
# Folder: $env:KEYS_DIR, default ~\.config\keys
# Single-file mode (as in 0.1): set $env:KEYS_FILE and only that file is used.
# Colors in fzf: on by default; set $env:NO_COLOR=1 (or $env:KEYS_COLOR=0) to turn them off.

$script:KeysVersion = '0.3.1'

function Get-KeysDir {
    if ($env:KEYS_DIR) { return $env:KEYS_DIR }
    return (Join-Path (Join-Path $HOME '.config') 'keys')
}

function Get-KeysFiles {
    if ($env:KEYS_FILE) {
        if (Test-Path -LiteralPath $env:KEYS_FILE -PathType Leaf) { return @($env:KEYS_FILE) }
        return @()
    }
    $dir = Get-KeysDir
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) { return @() }
    # -Filter *.txt also matches longer extensions on Windows, so check the extension too
    @(Get-ChildItem -LiteralPath $dir -Filter '*.txt' -File |
        Where-Object { $_.Extension -eq '.txt' -and -not $_.Name.StartsWith('.') } |
        Sort-Object Name |
        ForEach-Object { $_.FullName })
}

function Get-KeysTarget([string]$Module) {
    if ($env:KEYS_FILE) { return $env:KEYS_FILE }
    if ($Module -notmatch '^[A-Za-z0-9_-][A-Za-z0-9._-]*$') {
        Write-Error "keys: invalid module name `"$Module`" (use letters, digits, . _ -)"
        return $null
    }
    return (Join-Path (Get-KeysDir) "$Module.txt")
}

function Get-KeysContent([string]$File) {
    # control characters (ANSI escapes...) are dropped so a module can't take over the terminal
    Get-Content -LiteralPath $File -Encoding UTF8 |
        Where-Object { $_ -notmatch '^\s*#' -and $_ -notmatch '^\s*$' } |
        ForEach-Object { $_ -replace '[\x00-\x08\x0B-\x1F\x7F]', '' }
}

function Test-KeysColor {
    return (-not $env:NO_COLOR) -and ($env:KEYS_COLOR -ne '0')
}

$script:Esc = [char]27

function Format-KeysColor([string]$Line) {
    # app column in cyan, separators dimmed
    $e = $script:Esc
    $Line = $Line -replace '^([^|]*)\|', ($e + '[36m$1' + $e + '[0m|')
    return ($Line -replace '\|', ($e + '[90m|' + $e + '[0m'))
}

function Get-KeysHeader {
    $dot = ' ' + [char]0x00B7 + ' '
    $parts = foreach ($f in @(Get-KeysFiles)) {
        '{0} {1}' -f [System.IO.Path]::GetFileNameWithoutExtension($f), @(Get-KeysContent $f).Count
    }
    return 'modules: ' + ($parts -join $dot)
}

function Open-KeysEditor([string]$File) {
    # the editor value is split on spaces ("code --wait" works) but never run as code
    $editor = if ($env:VISUAL) { $env:VISUAL } elseif ($env:EDITOR) { $env:EDITOR } else { 'notepad' }
    $parts = @($editor -split '\s+' | Where-Object { $_ })
    $rest = @(if ($parts.Count -gt 1) { $parts[1..($parts.Count - 1)] })
    & $parts[0] @rest $File
}

function Export-KeysMarkdown([string]$Query) {
    $files = @(Get-KeysFiles)
    if ($files.Count -eq 0) { Get-KeysLines; return }
    if (-not (@(Get-KeysLines | Where-Object { $_ -like "*$Query*" }).Count)) {
        Write-Error "keys: nothing to export for `"$Query`""
        return
    }
    '# Keyboard shortcuts'
    foreach ($f in $files) {
        $rows = foreach ($l in @(Get-KeysContent $f | Where-Object { $_ -like "*$Query*" })) {
            $l = $l -replace '`', '\`'
            $p = @($l -split '\|' | ForEach-Object { $_.Trim() })
            if ($p.Count -lt 3) { '|  | {0} |' -f $l.Trim() } else { '| {0} | {1} |' -f $p[1], $p[2] }
        }
        if (-not $rows) { continue }
        ''
        '## ' + [System.IO.Path]::GetFileNameWithoutExtension($f)
        ''
        '| Keys | Action |'
        '| --- | --- |'
        $rows
    }
}

function Get-KeysLines {
    $files = @(Get-KeysFiles)
    if ($files.Count -eq 0) {
        if ($env:KEYS_FILE) {
            Write-Error "keys: no shortcut file at $env:KEYS_FILE (create it with keys -e or keys -a)"
        }
        else {
            Write-Error "keys: no modules in $(Get-KeysDir) (add one with keys -a, or copy the examples there)"
        }
        return
    }
    foreach ($f in $files) { Get-KeysContent $f }
}

function Show-KeysModules {
    $files = @(Get-KeysFiles)
    if ($files.Count -eq 0) { Get-KeysLines; return }
    foreach ($f in $files) {
        $name = [System.IO.Path]::GetFileNameWithoutExtension($f)
        '{0,-16} {1}' -f $name, @(Get-KeysContent $f).Count
    }
}

function Select-KeysLine([string]$Query) {
    $lines = @(Get-KeysLines)
    if ($lines.Count -eq 0) { return }
    if (Get-Command fzf -ErrorAction SilentlyContinue) {
        # fzf needs UTF-8 on the pipe, or symbols like the Mac key glyphs get mangled
        $prevOut = $OutputEncoding
        $prevCon = [Console]::OutputEncoding
        try {
            $utf8 = New-Object System.Text.UTF8Encoding $false
            $global:OutputEncoding = $utf8
            [Console]::OutputEncoding = $utf8
            $header = Get-KeysHeader
            if (Test-KeysColor) {
                $picked = $lines | ForEach-Object { Format-KeysColor $_ } | fzf --ansi --no-sort --header="$header" --query="$Query"
                if ($picked) { $picked -replace ($script:Esc + '\[[0-9;]*m'), '' }
            }
            else {
                $lines | fzf --no-sort --header="$header" --query="$Query"
            }
        }
        finally {
            $global:OutputEncoding = $prevOut
            [Console]::OutputEncoding = $prevCon
        }
    }
    else {
        Write-Warning 'keys: fzf not found, showing a plain list'
        $lines | Where-Object { $_ -like "*$Query*" }
    }
}

function Show-KeysHelp {
    @'
keys: plain-text keyboard shortcut cheatsheet

usage:
  keys [text]                    fuzzy search all modules (fzf), optionally pre-filtered
  keys -l, --list [text]         print matching lines (no fzf)
  keys -c, --copy [text]         pick a line and copy it to the clipboard
  keys -x, --export [text]       print a Markdown cheatsheet (all modules, or matching lines)
  keys -a, --add APP KEYS ACTION append a line to the module APP (APP.txt)
  keys -e, --edit [module]       open a module in $env:EDITOR, default notepad (no module: the folder)
  keys -m, --modules             list modules and how many shortcuts each has
  keys -p, --path                print the keys folder (or $env:KEYS_FILE)
  keys -v, --version             print version
  keys -h, --help                show this help

modules: every *.txt file in $env:KEYS_DIR (default ~\.config\keys)
line format (one per line, # for comments):
  app | keys | action
single-file mode: set $env:KEYS_FILE to use only that file
colors: on in fzf; $env:NO_COLOR=1 or $env:KEYS_COLOR=0 turns them off
'@
}

function keys {
    $cmd = if ($args.Count -gt 0) { [string]$args[0] } else { '' }
    $rest = @(if ($args.Count -gt 1) { $args[1..($args.Count - 1)] })
    $query = ($rest -join ' ')

    switch -CaseSensitive ($cmd) {
        { $_ -in '-h', '--help' }    { Show-KeysHelp; return }
        { $_ -in '-v', '--version' } { "keys $script:KeysVersion"; return }
        { $_ -in '-p', '--path' }    { if ($env:KEYS_FILE) { $env:KEYS_FILE } else { Get-KeysDir }; return }
        { $_ -in '-m', '--modules' } { Show-KeysModules; return }
        { $_ -in '-e', '--edit' } {
            if ($rest.Count -gt 1) { Write-Error 'usage: keys -e [module]'; return }
            if ($rest.Count -eq 0 -and -not $env:KEYS_FILE) {
                # no module given: open the folder in Explorer (or the default file manager)
                $dir = Get-KeysDir
                New-Item -ItemType Directory -Force -Path $dir | Out-Null
                Invoke-Item -LiteralPath $dir
                return
            }
            $file = Get-KeysTarget ([string]$rest[0])
            if (-not $file) { return }
            New-Item -ItemType Directory -Force -Path (Split-Path $file) | Out-Null
            if (-not (Test-Path -LiteralPath $file)) { New-Item -ItemType File -Path $file | Out-Null }
            Open-KeysEditor $file
            return
        }
        { $_ -in '-a', '--add' } {
            if ($rest.Count -ne 3) {
                Write-Error 'usage: keys -a <app> <keys> <action>'
                return
            }
            $file = Get-KeysTarget ([string]$rest[0])
            if (-not $file) { return }
            New-Item -ItemType Directory -Force -Path (Split-Path $file) | Out-Null
            $line = '{0,-10} | {1,-16} | {2}' -f $rest[0], $rest[1], $rest[2]
            # UTF-8 without BOM, same bytes as the shell version
            [System.IO.File]::AppendAllText($file, $line + "`n", (New-Object System.Text.UTF8Encoding $false))
            return
        }
        { $_ -in '-l', '--list' } {
            Get-KeysLines | Where-Object { $_ -like "*$query*" }
            return
        }
        { $_ -in '-x', '--export' } {
            Export-KeysMarkdown $query
            return
        }
        { $_ -in '-c', '--copy' } {
            $line = Select-KeysLine $query
            if ($line) { Set-Clipboard -Value $line; "copied: $line" }
            return
        }
        { $_ -like '-*' } {
            Write-Error "keys: unknown option $cmd (try keys -h)"
            return
        }
        default {
            Select-KeysLine ((@($cmd) + $rest) -join ' ').Trim()
            return
        }
    }
}
