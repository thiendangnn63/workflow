$ErrorActionPreference = 'Stop'

if ($args.Count -gt 1 -or ($args.Count -eq 1 -and $args[0] -notin @('--uninstall', '--junction-only', '--help'))) {
    throw 'Usage: install-skills [--uninstall | --junction-only | --help]'
}
if ($args -contains '--help') {
    Write-Host 'Usage: install-skills [--uninstall | --junction-only | --help]'
    Write-Host 'The default installs junctions and falls back to copying if a junction fails.'
    Write-Host '--junction-only disables copy fallback. --uninstall removes this checkout''s skill junctions.'
    return
}

$skillsRoot = Join-Path (Split-Path -Parent $PSScriptRoot) 'skills'
$destinations = [ordered]@{
    claude = Join-Path $env:USERPROFILE '.claude\skills'
    codex = Join-Path $env:USERPROFILE '.agents\skills'
}

function Test-SkillJunction($Entry, [string]$Source) {
    if ($null -eq $Entry -or $Entry.LinkType -ne 'Junction') {
        return $false
    }
    $target = [string]($Entry.Target | Select-Object -First 1)
    if (-not [IO.Path]::IsPathRooted($target)) {
        return $false
    }
    return [IO.Path]::GetFullPath($target).TrimEnd('\') -ieq [IO.Path]::GetFullPath($Source).TrimEnd('\')
}

function Get-SkillEntry([string]$Root, [string]$Name) {
    # Enumerating the parent also finds junctions whose targets no longer exist.
    Get-ChildItem -LiteralPath $Root -Force -Filter $Name | Where-Object Name -IEQ $Name
}

function Get-ExistingStatus($Entry, [string]$Source) {
    if (Test-SkillJunction $Entry $Source) {
        return 'already linked'
    }
    return 'skipped (destination already exists)'
}

function Install-SkillCopy([string]$Source, [string]$Destination, [string]$Root) {
    # Stage away from the final name. Directory.Move will fail if another installer claims it.
    $stagingName = '.boblo-copy-' + [Guid]::NewGuid().ToString('N')
    $staging = Join-Path $Root $stagingName
    $null = New-Item -ItemType Directory -Path $staging
    try {
        Get-ChildItem -LiteralPath $Source -Force | Copy-Item -Destination $staging -Recurse -Force
        [IO.Directory]::Move($staging, $Destination)
    } finally {
        $entry = Get-SkillEntry $Root $stagingName
        if ($entry -and $entry.PSIsContainer -and -not ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            Remove-Item -LiteralPath $entry.FullName -Recurse -Force
        }
    }
}

if ($args -contains '--uninstall') {
    foreach ($agent in $destinations.Keys) {
        $root = $destinations[$agent]
        if (-not (Test-Path -LiteralPath $root -PathType Container)) {
            continue
        }
        foreach ($entry in Get-ChildItem -LiteralPath $root -Force) {
            if (Test-SkillJunction $entry (Join-Path $skillsRoot $entry.Name)) {
                # Nonrecursive Windows directory deletion removes the junction itself.
                [IO.Directory]::Delete($entry.FullName, $false)
                Write-Host "$($entry.Name) -> ${agent}: removed junction"
            }
        }
    }
    return
}

$skills = @(Get-ChildItem -LiteralPath $skillsRoot -Directory -Force | Where-Object {
    Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') -PathType Leaf
} | Sort-Object Name)

if ($skills.Count -eq 0) {
    Write-Host 'No skill folders found.'
    return
}

foreach ($root in $destinations.Values) {
    if (-not (Test-Path -LiteralPath $root -PathType Container)) {
        $null = New-Item -ItemType Directory -Path $root
    }
}

$junctionOnly = $args -contains '--junction-only'
$failed = $false
for ($i = 0; $i -lt $skills.Count; $i++) {
    $skill = $skills[$i]
    foreach ($agent in $destinations.Keys) {
        $root = $destinations[$agent]
        $destination = Join-Path $root $skill.Name
        $progress = "[$($i + 1)/$($skills.Count)] $($skill.Name) -> ${agent}:"
        $entry = Get-SkillEntry $root $skill.Name
        if ($null -ne $entry) {
            Write-Host "$progress $(Get-ExistingStatus $entry $skill.FullName)"
            continue
        }
        try {
            $null = New-Item -ItemType Junction -Path $destination -Target $skill.FullName
            Write-Host "$progress linked"
        } catch {
            $junctionError = $_.Exception.Message
            $entry = Get-SkillEntry $root $skill.Name
            if ($null -ne $entry) {
                Write-Host "$progress $(Get-ExistingStatus $entry $skill.FullName)"
            } elseif ($junctionOnly) {
                Write-Warning "$progress junction failed ($junctionError)"
                $failed = $true
            } else {
                try {
                    Install-SkillCopy $skill.FullName $destination $root
                    Write-Host "$progress copied (junction failed: $junctionError)"
                } catch {
                    $entry = Get-SkillEntry $root $skill.Name
                    if ($null -ne $entry) {
                        Write-Host "$progress $(Get-ExistingStatus $entry $skill.FullName)"
                    } else {
                        Write-Warning "$progress junction failed ($junctionError), and copy failed ($($_.Exception.Message))"
                        $failed = $true
                    }
                }
            }
        }
    }
}
if ($failed) {
    exit 1
}
