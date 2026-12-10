$ErrorActionPreference = 'Stop'

$usage = 'Usage: kickoff <game-name> [target-directory] [repo-name] [--adopt] [--no-install] [--target <directory>] [--repo <name>]'
$workflowRoot = Split-Path -Parent $PSScriptRoot
$templates = Join-Path $workflowRoot 'templates'
$skeleton = Join-Path $templates 'project-skeleton'
$utf8 = [System.Text.UTF8Encoding]::new($false)

function Get-Entry($path) {
    Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
}

function Test-ReparsePoint($entry) {
    ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
}

function New-ProjectFile($source, $destination, $contents) {
    if (Get-Entry $destination) {
        Write-Host "  Skip existing $destination"
        return
    }

    if ($null -eq $contents) {
        [IO.File]::Copy($source, $destination, $false)
        return
    }

    # CreateNew also protects a file that appeared after the existence check.
    $file = [IO.File]::Open($destination, [IO.FileMode]::CreateNew)
    try {
        $bytes = $utf8.GetBytes($contents)
        $file.Write($bytes, 0, $bytes.Length)
    } finally {
        $file.Dispose()
    }
}

function Copy-ProjectTree($source, $destination, [switch]$Snapshot, [switch]$Root) {
    $existing = Get-Entry $destination
    if ($existing -and (!$existing.PSIsContainer -or (Test-ReparsePoint $existing))) {
        Write-Host "  Skip existing $destination (directory and its contents)"
        return
    }
    [void][IO.Directory]::CreateDirectory($destination)

    foreach ($entry in Get-ChildItem -LiteralPath $source -Force) {
        if ($Snapshot -and $entry.Name -eq '.git') { continue }
        if (Test-ReparsePoint $entry) {
            throw "Cannot copy the linked path $($entry.FullName). Use --no-install to adopt without running checks."
        }
        $output = Join-Path $destination $entry.Name
        if ($entry.PSIsContainer) {
            Copy-ProjectTree $entry.FullName $output -Snapshot:$Snapshot
        } else {
            $contents = $null
            if (!$Snapshot -and $Root -and $entry.Name -eq 'default.project.json') {
                $jsonName = ConvertTo-Json -InputObject $gameName -Compress
                $contents = [IO.File]::ReadAllText($entry.FullName).Replace('"name": "Game"', ('"name": ' + $jsonName))
            }
            New-ProjectFile $entry.FullName $output $contents
            if ($Snapshot -and $entry.IsReadOnly) {
                (Get-Item -LiteralPath $output -Force).IsReadOnly = $false
            }
        }
    }
}

function Invoke-Required($program, [string[]]$arguments) {
    & $program @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$program $($arguments -join ' ') exited with code $LASTEXITCODE."
    }
}

try {
    if ($args.Count -eq 1 -and $args[0] -in '-h', '--help') {
        Write-Host $usage
        exit 0
    }
    if ($args.Count -eq 0 -or [string]::IsNullOrWhiteSpace($args[0]) -or $args[0] -match '^[\s-]|[\r\n]') {
        throw "Specify a game name. $usage"
    }
    $gameName = $args[0]
    $adopt = $false
    $noInstall = $false
    $positionals = @()
    $options = @{}
    for ($index = 1; $index -lt $args.Count; $index++) {
        $argument = $args[$index]
        switch -CaseSensitive ($argument) {
            '--adopt' { $adopt = $true }
            '--no-install' { $noInstall = $true }
            { $_ -cin '--target', '--repo' } {
                $index++
                if ($index -ge $args.Count -or !$args[$index] -or $args[$index].StartsWith('--') -or $options.ContainsKey($argument)) {
                    throw "Specify one value for $argument. $usage"
                }
                $options[$argument] = $args[$index]
            }
            default {
                if ($argument.StartsWith('--')) { throw "Unknown option $argument. $usage" }
                $positionals += $argument
            }
        }
    }
    if ($positionals.Count -gt 2 -or ($positionals.Count -ge 1 -and $options.ContainsKey('--target')) -or
        ($positionals.Count -eq 2 -and $options.ContainsKey('--repo'))) { throw $usage }

    Write-Host '[1/7] validate target and options'
    $targetArgument = $positionals[0]
    if ($options.ContainsKey('--target')) { $targetArgument = $options['--target'] }
    if (!$targetArgument) {
        if ($gameName.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or
            $gameName -match '[. ]$|^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)') {
            throw 'This game name needs an explicit target directory.'
        }
        $boblo = Split-Path -Parent $workflowRoot
        $targetArgument = Join-Path $boblo $gameName
    }
    $target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($targetArgument)
    $target = [IO.Path]::GetFullPath($target)
    if ($target -eq [IO.Path]::GetPathRoot($target)) { throw 'Choose a target below the drive root.' }
    $target = $target.TrimEnd('\', '/')
    if ($target -eq $workflowRoot) { throw 'Choose a game directory outside the shared workflow root.' }
    if ($target -eq $templates -or $target.StartsWith("$templates\", [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Choose a target outside the templates directory.'
    }
    for ($parent = $target; $parent; $parent = [IO.Path]::GetDirectoryName($parent)) {
        $entry = Get-Entry $parent
        if ($entry -and (!$entry.PSIsContainer -or (Test-ReparsePoint $entry))) {
            throw "The target must be reached through ordinary directories. Check $parent."
        }
    }
    if ($adopt) {
        if (![IO.Directory]::Exists($target)) { throw "--adopt requires an existing directory: $target" }
    } elseif ([IO.Directory]::Exists($target) -and (Get-ChildItem -LiteralPath $target -Force | Select-Object -First 1)) {
        throw "Target is non-empty: $target. For an existing game, use --adopt."
    }

    $repoName = $positionals[1]
    if ($options.ContainsKey('--repo')) { $repoName = $options['--repo'] }
    if (!$repoName) { $repoName = ($gameName.ToLowerInvariant() -replace '[^a-z0-9._-]+', '-').Trim('.', '-', '_') }
    if ($repoName -notmatch '^[A-Za-z0-9._-]{1,100}$' -or $repoName -in '.', '..') {
        throw 'Specify a repo name of 1 to 100 letters, digits, dots, hyphens or underscores.'
    }
    $remote = "git@github.com-personal:thiendangnn63/$repoName.git"
    $existingGit = Get-Entry (Join-Path $target '.git')
    if (!$existingGit) {
        if ($env:GIT_DIR -or $env:GIT_WORK_TREE -or $env:GIT_COMMON_DIR) {
            throw 'Unset GIT_DIR, GIT_WORK_TREE and GIT_COMMON_DIR before initializing the target repo.'
        }
        $git = (Get-Command git -CommandType Application | Select-Object -First 1).Source
    }
    if (!$noInstall) { [void](Get-Command rokit -CommandType Application) }
    $workflowFiles = [ordered]@{
        'STATE.md' = 'STATE.template.md'
        'GDD.md' = 'GDD.template.md'
        'TEST_CHECKLIST.md' = 'TEST_CHECKLIST.template.md'
        'POLISH_CHECKLIST.md' = 'POLISH_CHECKLIST.md'
        'RELEASE_CHECKLIST.md' = 'RELEASE_CHECKLIST.md'
    }
    if ($adopt) { $workflowFiles['UPDATE.md'] = 'UPDATE.template.md' }
    foreach ($name in $workflowFiles.Values) {
        if (![IO.File]::Exists((Join-Path $templates $name))) { throw "Missing template $name in $templates." }
    }

    Write-Host "[2/7] copy project skeleton to $target"
    Copy-ProjectTree $skeleton $target -Root

    Write-Host '[3/7] copy workflow templates'
    $workflow = Join-Path $target '.workflow'
    $entry = Get-Entry $workflow
    if ($entry -and (!$entry.PSIsContainer -or (Test-ReparsePoint $entry))) {
        foreach ($name in $workflowFiles.Keys) {
            Write-Host "  Skip .workflow/$name (existing $workflow blocks this path)"
        }
    } else {
        [void][IO.Directory]::CreateDirectory($workflow)
        foreach ($name in $workflowFiles.Keys) {
            $source = Join-Path $templates $workflowFiles[$name]
            $contents = [IO.File]::ReadAllText($source).Replace('<Game name>', $gameName)
            if ($name -eq 'STATE.md') {
                $date = [DateTime]::Now.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
                $contents = $contents -creplace '(?m)^## Now(\r?\n)', ('## Now$1- Kickoff date: ' + $date + '$1')
                if ($adopt) {
                    $contents = $contents -creplace '(?m)^- Current step:[^\r\n]*', '- Current step: Draft the baseline GDD and inventory the existing game using `skills/roblox-game-design/SKILL.md`.'
                }
            }
            New-ProjectFile $source (Join-Path $workflow $name) $contents
        }
    }

    Write-Host '[4/7] git init'
    if ($existingGit -or (Get-Entry (Join-Path $target '.git'))) {
        if (!$adopt) { throw 'Git metadata appeared in the target during setup.' }
        $existingGit = $true
        Write-Host '  Skip existing .git (preserving repository and branch)'
    } else {
        Invoke-Required $git @('-C', $target, 'init', '-b', 'main')
    }

    Write-Host '[5/7] configure local git identity and origin'
    if ($existingGit) {
        Write-Host '  Skip local user.name, user.email and origin (preserving existing Git metadata)'
    } else {
        Invoke-Required $git @('-C', $target, '--git-dir=.git', 'config', '--local', 'user.name', 'thiendangnn63')
        Invoke-Required $git @('-C', $target, '--git-dir=.git', 'config', '--local', 'user.email', 'thiendangnn63@gmail.com')
        Invoke-Required $git @('-C', $target, '--git-dir=.git', 'remote', 'add', 'origin', $remote)
    }

    if ($noInstall) {
        Write-Host '[6/7] skip rokit install (--no-install)'
        Write-Host '[7/7] skip lune run check (--no-install)'
    } else {
        Write-Host '[6/7] rokit install'
        $checkTarget = $target
        $snapshot = $null
        try {
            if ($adopt) {
                $temp = (Get-Item -LiteralPath ([IO.Path]::GetTempPath())).FullName.TrimEnd('\', '/')
                if ($temp -eq $target -or $temp.StartsWith("$target\", [StringComparison]::OrdinalIgnoreCase)) {
                    throw 'The disposable check copy would be inside the adopted directory. Choose a TEMP location outside it or use --no-install.'
                }
                $snapshot = Join-Path $temp ('boblo-kickoff-' + [guid]::NewGuid().ToString('N'))
                Write-Host '  Running tools in a disposable copy of the adopted game.'
                Copy-ProjectTree $target $snapshot -Snapshot -Root
                $checkTarget = $snapshot
            }
            Push-Location -LiteralPath $checkTarget
            try {
                Invoke-Required rokit @('install')
                Write-Host '[7/7] lune run check'
                Invoke-Required lune @('run', 'check')
            } finally {
                Pop-Location
            }
        } finally {
            if ($snapshot -and ($entry = Get-Entry $snapshot)) {
                if ($entry.PSIsContainer -and !(Test-ReparsePoint $entry) -and
                    $entry.Parent.FullName -eq $temp -and $entry.Name -match '^boblo-kickoff-[0-9a-f]{32}$') {
                    [IO.Directory]::Delete($entry.FullName, $true)
                }
            }
        }
    }

    Write-Host "`nNext steps in $target"
    if ($existingGit) {
        Write-Host "1. If the GitHub repository is new, create it empty as thiendangnn63/$repoName."
        Write-Host '2. Review git status and commit the intended workflow files.'
        Write-Host "3. Verify the local identity, branch and push remote before pushing to $remote."
    } else {
        Write-Host "1. Create an empty GitHub repository named thiendangnn63/$repoName."
        Write-Host '2. Review git status, then run git add --all and git commit -m "Initial project setup".'
        Write-Host '3. Run git push -u origin main.'
    }
} catch {
    [Console]::Error.WriteLine("kickoff: $($_.Exception.Message)")
    exit 1
}
