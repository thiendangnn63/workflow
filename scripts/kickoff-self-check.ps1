param([switch]$SkipTools)

$ErrorActionPreference = 'Stop'

function Assert($condition, $message) {
    if (!$condition) { throw $message }
}

$temp = (Get-Item -LiteralPath ([IO.Path]::GetTempPath())).FullName.TrimEnd('\', '/')
$root = Join-Path $temp ('boblo-kickoff-test-' + [guid]::NewGuid().ToString('N'))
$fresh = Join-Path $root 'fresh game'
$adopted = Join-Path $root 'adopted game'
$toolFlags = @()
if ($SkipTools) { $toolFlags = @('--no-install') }

try {
    $bash = (Get-Command bash -CommandType Application | Select-Object -First 1).Source
    $launcher = Join-Path $PSScriptRoot 'kickoff'
    & $bash $launcher 'Fresh Game' $fresh @toolFlags
    Assert ($LASTEXITCODE -eq 0) 'Git Bash kickoff failed.'
    Assert ((git -C $fresh symbolic-ref --short HEAD) -eq 'main') 'Fresh branch should be main.'
    Assert ((git -C $fresh config --local user.name) -eq 'thiendangnn63') 'Wrong local git name.'
    Assert ((git -C $fresh config --local user.email) -eq 'thiendangnn63@gmail.com') 'Wrong local git email.'
    Assert ((git -C $fresh remote get-url origin) -eq 'git@github.com-personal:thiendangnn63/fresh-game.git') 'Wrong default origin.'
    $project = Get-Content -Raw -LiteralPath (Join-Path $fresh 'default.project.json') | ConvertFrom-Json
    Assert ($project.name -eq 'Fresh Game') 'Wrong Rojo project name.'
    $state = Get-Content -Raw -LiteralPath (Join-Path $fresh '.workflow/STATE.md')
    Assert ($state -match '(?m)^# State: Fresh Game\r?$' -and $state -match '(?m)^- Kickoff date: \d{4}-\d{2}-\d{2}\r?$') 'Fresh State is missing its name or date.'
    Assert (!(Test-Path -LiteralPath (Join-Path $fresh '.workflow/UPDATE.md'))) 'Fresh game should not have an update brief.'
    if (!$SkipTools) {
        Assert (Test-Path -LiteralPath (Join-Path $fresh 'build/place.rbxl')) 'Fresh check did not build the place.'
    }

    $fixtures = @{
        'AGENTS.md' = 'Keep the adopted project instructions.'
        '.workflow/GDD.md' = 'Keep the existing design.'
        'build/place.rbxl' = 'Keep the existing built place.'
    }
    $hashes = @{}
    foreach ($path in $fixtures.Keys) {
        $file = Join-Path $adopted $path
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
        [IO.File]::WriteAllText($file, $fixtures[$path])
        $hashes[$file] = (Get-FileHash -LiteralPath $file).Hash
    }

    $script = Join-Path $PSScriptRoot 'kickoff.ps1'
    & powershell.exe -NoProfile -File $script 'Adopted Game' $adopted --no-install
    Assert ($LASTEXITCODE -ne 0) 'Fresh setup accepted a non-empty directory.'
    Assert (!(Test-Path -LiteralPath (Join-Path $adopted '.git'))) 'Refused setup initialized Git.'

    & powershell.exe -NoProfile -File $script 'Adopted Game' --target $adopted --repo 'existing-game' --adopt @toolFlags
    Assert ($LASTEXITCODE -eq 0) 'PowerShell adoption failed.'
    Assert ((git -C $adopted remote get-url origin) -eq 'git@github.com-personal:thiendangnn63/existing-game.git') 'Wrong explicit origin.'
    $statePath = Join-Path $adopted '.workflow/STATE.md'
    $state = Get-Content -Raw -LiteralPath $statePath
    Assert ($state -match 'baseline GDD and inventory' -and $state.Contains('skills/roblox-game-design/SKILL.md')) 'Adopted State is missing the baseline instructions.'
    $update = Get-Content -Raw -LiteralPath (Join-Path $adopted '.workflow/UPDATE.md')
    Assert ($update.Contains('Adopted Game / <Update name>')) 'Adopted update brief is missing its heading.'
    foreach ($file in $hashes.Keys) {
        Assert ((Get-FileHash -LiteralPath $file).Hash -eq $hashes[$file]) "Adoption changed $file."
    }

    $config = Join-Path $adopted '.git/config'
    $configHash = (Get-FileHash -LiteralPath $config).Hash
    $stateHash = (Get-FileHash -LiteralPath $statePath).Hash
    & powershell.exe -NoProfile -File $script 'Adopted Game' $adopted 'different-repo' --adopt --no-install
    Assert ($LASTEXITCODE -eq 0) 'Repeat adoption failed.'
    Assert ((Get-FileHash -LiteralPath $config).Hash -eq $configHash) 'Repeat adoption changed existing Git settings.'
    Assert ((Get-FileHash -LiteralPath $statePath).Hash -eq $stateHash) 'Repeat adoption changed existing State.'
    Write-Host 'Kickoff self-check passed.'
} finally {
    if (Test-Path -LiteralPath $root) {
        $entry = Get-Item -LiteralPath $root -Force
        if ($entry.PSIsContainer -and !($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) -and
            $entry.Parent.FullName -eq $temp -and $entry.Name -match '^boblo-kickoff-test-[0-9a-f]{32}$') {
            [IO.Directory]::Delete($entry.FullName, $true)
            Write-Host "Removed test directory $root."
        }
    }
}
