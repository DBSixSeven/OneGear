param(
    [string]$Target = $env:ONEGEAR_ADDON_DIR
)

if (-not $Target) {
    $Target = "E:\Games\World of Warcraft\_forever_\Interface\AddOns\OneGear"
}

$Source = Split-Path -Parent $PSScriptRoot

Write-Host "Deploying OneGear runtime files..."
Write-Host "  From: $Source"
Write-Host "  To:   $Target"

robocopy $Source $Target /MIR /COPY:DAT /R:1 /W:1 `
    /XD .git .github tools .release node_modules .vscode .idea `
    /XF .gitignore .pkgmeta README.md Logo_CurseForge.png

if ($LASTEXITCODE -ge 8) {
    Write-Error "Deploy failed with robocopy exit code $LASTEXITCODE"
    exit $LASTEXITCODE
}

Write-Host "Done. Run /reload in-game to test."
exit 0
