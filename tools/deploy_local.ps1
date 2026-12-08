param(
    [string]$Target = $env:ONEGEAR_ADDON_DIR,
    [ValidateSet("all", "forever", "retail", "classic_era", "tbc", "mop")]
    [string]$Flavor = "all"
)

$Source = Split-Path -Parent $PSScriptRoot
$Targets = @()

if ($Target) {
    $Targets += $Target
} else {
    $Candidates = @(
        @{ Name = "forever";     Path = "E:\Games\World of Warcraft\_forever_\Interface\AddOns\OneGear";     Root = "E:\Games\World of Warcraft\_forever_" },
        @{ Name = "retail";      Path = "E:\Games\World of Warcraft\_retail_\Interface\AddOns\OneGear";      Root = "E:\Games\World of Warcraft\_retail_" },
        @{ Name = "classic_era"; Path = "E:\Games\World of Warcraft\_classic_era_\Interface\AddOns\OneGear"; Root = "E:\Games\World of Warcraft\_classic_era_" },
        @{ Name = "tbc";         Path = "E:\Games\World of Warcraft\_anniversary_\Interface\AddOns\OneGear"; Root = "E:\Games\World of Warcraft\_anniversary_" },
        @{ Name = "tbc";         Path = "E:\Games\World of Warcraft\_classic_tbc_\Interface\AddOns\OneGear"; Root = "E:\Games\World of Warcraft\_classic_tbc_" },
        @{ Name = "mop";         Path = "E:\Games\World of Warcraft\_classic_\Interface\AddOns\OneGear";     Root = "E:\Games\World of Warcraft\_classic_" }
    )
    foreach ($c in $Candidates) {
        if (($Flavor -eq "all" -or $Flavor -eq $c.Name) -and (Test-Path $c.Root)) {
            $Targets += $c.Path
        }
    }
}

if ($Targets.Count -eq 0) {
    Write-Error "No matching WoW installation folders found."
    exit 1
}

foreach ($dest in $Targets) {
    Write-Host "Deploying OneGear runtime files..."
    Write-Host "  From: $Source"
    Write-Host "  To:   $dest"

    robocopy $Source $dest /MIR /COPY:DAT /R:1 /W:1 `
        /XD .git .github tools .release node_modules .vscode .idea `
        /XF .gitignore .pkgmeta README.md Logo_CurseForge.png

    if ($LASTEXITCODE -ge 8) {
        Write-Error "Deploy to $dest failed with robocopy exit code $LASTEXITCODE"
        exit $LASTEXITCODE
    }
}

Write-Host "Done. Run /reload in-game to test."
exit 0
