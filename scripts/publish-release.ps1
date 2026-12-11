<#
.SYNOPSIS
    ZhiCai (com.finance.fourcardledger) automated OTA release pipeline.
.DESCRIPTION
    Safely bridges the private Android source workspace (D:\code\Android) and the public
    OTA release repository (Eddie566655/zhicai-releases-).
    Default mode is DryRun (no remote mutation). Pass -Mode Prepare to build/verify/stage
    local drafts, or -Mode Publish -AuthorizePublish to create & publish via authenticated gh CLI.
#>
[CmdletBinding()]
param(
    [ValidateSet("DryRun", "Prepare", "Publish")]
    [string]$Mode = "DryRun",

    [ValidateSet("personal", "beta", "stable", "qa")]
    [string]$Channel = "personal",

    [string]$AndroidProjectDir = "D:\code\Android",
    [string]$ReleaseRepoDir = "",
    [string]$GitHubRepo = "Eddie566655/zhicai-releases-",
    [string]$ApkPath = "",
    [string]$ReleaseNotesFile = "",
    [switch]$SkipTests,
    [switch]$ForceUpdate,
    [switch]$AuthorizePublish
)

$ErrorActionPreference = "Stop"
if (-not $ReleaseRepoDir) {
    $ReleaseRepoDir = Split-Path -Parent $PSScriptRoot
}

function Write-Step([string]$Msg) {
    Write-Output "`n==> $Msg"
}

function Assert-CleanSecretScan([string]$TargetApk, [string]$RepoDir) {
    Write-Step "6. Scanning release repo & APK for forbidden secrets or user financial data"
    $secretPattern = '(sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY|AKIA[0-9A-Z]{16})'
    $textFiles = Get-ChildItem -Path $RepoDir -Recurse -File | Where-Object {
        $_.FullName -notlike '*\.git\*' -and $_.Extension -notin @('.apk', '.png', '.jpg', '.webp', '.zip')
    }
    foreach ($f in $textFiles) {
        $hit = Select-String -LiteralPath $f.FullName -Pattern $secretPattern -Quiet
        if ($hit) {
            throw "SECURITY BLOCK: Potential credential pattern detected in $($f.Name). Rotate the exposed credential immediately and abort release."
        }
    }
    $forbiddenRepoFiles = Get-ChildItem -Path $RepoDir -Recurse -File | Where-Object {
        $_.FullName -notlike '*\.git\*' -and
        $_.FullName -notlike '*\upload-assets\*' -and
        $_.Name -match '\.(jks|keystore|p12|pem|key|env|fclb|db|sqlite|kt|java|gradle|kts)$|keystore\.properties'
    }
    if ($forbiddenRepoFiles) {
        $names = ($forbiddenRepoFiles | Select-Object -ExpandProperty Name) -join ", "
        throw "SECURITY BLOCK: Forbidden source/secret/database files detected in release repo: $names"
    }

    if ($TargetApk -and (Test-Path -LiteralPath $TargetApk)) {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::OpenRead($TargetApk)
        try {
            $badEntries = $zip.Entries | Where-Object {
                $_.FullName -match '\.(jks|keystore|p12|pem|key|env|fclb|db|sqlite)$|keystore\.properties'
            }
            if ($badEntries) {
                throw "SECURITY BLOCK: Forbidden secret/database entry found inside APK."
            }
        } finally {
            $zip.Dispose()
        }
    }
    Write-Output "Secret & artifact hygiene scan passed (0 issues)."
}

# 1. Verify repository identity & separation
Write-Step "1. Verifying repository identity and strict source separation"
if (-not (Test-Path (Join-Path $ReleaseRepoDir ".git"))) {
    throw "ReleaseRepoDir is not a Git repository: $ReleaseRepoDir"
}
if ((Resolve-Path $ReleaseRepoDir).Path -eq (Resolve-Path $AndroidProjectDir).Path) {
    throw "SECURITY BLOCK: ReleaseRepoDir must NOT be the Android source project root!"
}
$originUrl = (git -C $ReleaseRepoDir remote get-url origin 2>$null)
if ($originUrl -and ($originUrl -notmatch [regex]::Escape($GitHubRepo))) {
    throw "Repository remote mismatch: expected '$GitHubRepo', got '$originUrl'"
}
Write-Output "Release repo verified: $ReleaseRepoDir -> $GitHubRepo (Mode=$Mode, Channel=$Channel)"

# Read version metadata from Android build.gradle.kts
$gradleFile = Join-Path $AndroidProjectDir "app\build.gradle.kts"
if (-not (Test-Path $gradleFile)) {
    throw "Cannot find Android build.gradle.kts at $gradleFile"
}
$gradleText = Get-Content -LiteralPath $gradleFile -Raw -Encoding UTF8
$versionCodeMatch = [regex]::Match($gradleText, 'versionCode\s*=\s*(\d+)')
$versionNameMatch = [regex]::Match($gradleText, 'versionName\s*=\s*"([^"]+)"')
$minSdkMatch = [regex]::Match($gradleText, 'minSdk\s*=\s*(\d+)')
if (-not $versionCodeMatch.Success -or -not $versionNameMatch.Success) {
    throw "Unable to parse versionCode/versionName from $gradleFile"
}
$versionCode = [int]$versionCodeMatch.Groups[1].Value
$versionName = $versionNameMatch.Groups[1].Value
$minSdk = if ($minSdkMatch.Success) { [int]$minSdkMatch.Groups[1].Value } else { 26 }
$tagName = "v$versionName"
$isPrerelease = ($versionName -match '(?i)(rc|beta|alpha)')
$expectedPackage = if ($Channel -eq "qa") { "com.finance.fourcardledger.qa" } else { "com.finance.fourcardledger" }

if ($Channel -eq "stable" -and $isPrerelease) {
    throw "CHANNEL GUARD: Prerelease version '$versionName' is strictly forbidden in the 'stable' channel."
}

# Verify monotonic versionCode against existing channel manifest
$channelManifestRel = "channels\$Channel\update.json"
$channelManifestPath = Join-Path $ReleaseRepoDir $channelManifestRel
if (Test-Path $channelManifestPath) {
    $prevManifest = Get-Content -LiteralPath $channelManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($versionCode -le [int]$prevManifest.versionCode) {
        Write-Warning "Current versionCode ($versionCode) is NOT greater than existing $Channel manifest versionCode ($($prevManifest.versionCode))."
        if ($Mode -eq "Publish") {
            throw "VERSION GUARD: versionCode must strictly increase (current=$versionCode, existing=$($prevManifest.versionCode))."
        }
    }
}
Write-Output "Target build: versionName=$versionName, versionCode=$versionCode, minSdk=$minSdk, tag=$tagName, prerelease=$isPrerelease, package=$expectedPackage"

# 2. Run financial, migration & regression tests
Write-Step "2. Running financial, migration, and OTA regression tests"
if ($Mode -eq "DryRun") {
    Write-Output "[DryRun] Would run: .\gradlew.bat testDirectQaUnitTest lintDirectDebug in $AndroidProjectDir"
} elseif (-not $SkipTests) {
    Push-Location $AndroidProjectDir
    try {
        & .\gradlew.bat testDirectQaUnitTest --console=plain
        if ($LASTEXITCODE -ne 0) { throw "Unit tests failed (exit $LASTEXITCODE)" }
    } finally {
        Pop-Location
    }
} else {
    Write-Warning "Tests skipped via -SkipTests (not recommended for production releases)."
}

# 3. Build or locate channel APK
Write-Step "3. Resolving channel APK ($Channel)"
$gradleTask = switch ($Channel) {
    "qa"       { "assembleDirectQa" }
    "stable"   { "assembleDirectRelease" }
    default    { "assembleDirectDebug" }
}
$defaultBuiltApk = switch ($Channel) {
    "qa"       { Join-Path $AndroidProjectDir "app\build\outputs\apk\direct\qa\app-direct-qa.apk" }
    "stable"   { Join-Path $AndroidProjectDir "app\build\outputs\apk\direct\release\app-direct-release.apk" }
    default    { Join-Path $AndroidProjectDir "app\build\outputs\apk\direct\debug\app-direct-debug.apk" }
}
if (-not $ApkPath) {
    $ApkPath = $defaultBuiltApk
    if ($Mode -ne "DryRun") {
        Push-Location $AndroidProjectDir
        try {
            & .\gradlew.bat $gradleTask --console=plain
            if ($LASTEXITCODE -ne 0) { throw "Gradle build $gradleTask failed (exit $LASTEXITCODE)" }
        } finally {
            Pop-Location
        }
    } else {
        Write-Output "[DryRun] Would build APK via .\gradlew.bat $gradleTask -> $ApkPath"
    }
}

# 4 & 5. Verify APK packageName, signature, versionCode, size & SHA-256
Write-Step "4-5. Verifying APK metadata, signature, exact size, and SHA-256"
$apkFileName = "ZhiCai-$tagName-$Channel.apk"
$shaFileName = "$apkFileName.sha256"
$fileSizeBytes = 0L
$sha256 = ""

if (Test-Path -LiteralPath $ApkPath) {
    $apkItem = Get-Item -LiteralPath $ApkPath
    $fileSizeBytes = $apkItem.Length
    $sha256 = (Get-FileHash -LiteralPath $ApkPath -Algorithm SHA256).Hash.ToLowerInvariant()
    Write-Output "APK found: $ApkPath ($fileSizeBytes bytes, SHA-256=$sha256)"

    # Verify APK signature via apksigner if available in Android SDK
    $sdkRoot = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } elseif ($env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT } else { "$env:LOCALAPPDATA\Android\Sdk" }
    $apksigner = Get-ChildItem -Path (Join-Path $sdkRoot "build-tools") -Filter "apksigner.bat" -Recurse -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
    $aapt2 = Get-ChildItem -Path (Join-Path $sdkRoot "build-tools") -Filter "aapt2.exe" -Recurse -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1

    if ($apksigner) {
        & $apksigner.FullName verify --print-certs $ApkPath | Select-Object -First 6
        if ($LASTEXITCODE -ne 0) { throw "APK signature verification failed!" }
    } else {
        Write-Warning "apksigner not found in SDK; skipped CLI signature dump."
    }

    if ($aapt2) {
        $badging = & $aapt2.FullName dump badging $ApkPath | Select-Object -First 5
        $pkgLine = ($badging | Where-Object { $_ -like "package:*" } | Select-Object -First 1)
        if ($pkgLine) {
            Write-Output "APK badging: $pkgLine"
            if ($pkgLine -notmatch "name='$([regex]::Escape($expectedPackage))'") {
                throw "APK packageName mismatch! Expected '$expectedPackage', badging: $pkgLine"
            }
            if ($pkgLine -notmatch "versionCode='$versionCode'") {
                throw "APK versionCode mismatch! Expected '$versionCode', badging: $pkgLine"
            }
        }
    }
} elseif ($Mode -eq "DryRun") {
    Write-Output "[DryRun] APK not built yet; skipping binary hash calculation."
} else {
    throw "Expected APK not found at: $ApkPath"
}

# 6. Secret & hygiene scan
Assert-CleanSecretScan -TargetApk $ApkPath -RepoDir $ReleaseRepoDir

# 7. Generate update.json & release draft files
Write-Step "7. Preparing release artifacts and update.json ($tagName)"
$releaseDir = Join-Path $ReleaseRepoDir "releases\$tagName"
$uploadAssetsDir = Join-Path $releaseDir "upload-assets"
$notesContent = if ($ReleaseNotesFile -and (Test-Path -LiteralPath $ReleaseNotesFile)) {
    Get-Content -LiteralPath $ReleaseNotesFile -Raw -Encoding UTF8
} else {
    "知财 $tagName ($Channel) 更新版本。包含 OTA 安全加固、财务引擎稳定性与诊断体验优化。"
}
$publishedAt = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
$downloadUrl = "https://github.com/$GitHubRepo/releases/download/$tagName/$apkFileName"

$manifestObj = [ordered]@{
    schemaVersion     = "1.0"
    appName           = "知财"
    packageName       = $expectedPackage
    versionName       = $versionName
    versionCode       = $versionCode
    minSdk            = $minSdk
    channel           = $Channel
    publishedAt       = $publishedAt
    downloadUrl       = $downloadUrl
    fileSizeBytes     = $fileSizeBytes
    sha256            = $sha256
    releaseNotes      = $notesContent.Trim()
    forceUpdate       = [bool]$ForceUpdate
    manifestSignature = $null
}

if ($Mode -eq "DryRun") {
    Write-Output "[DryRun] Planned manifest:"
    $manifestObj | ConvertTo-Json -Depth 4
    Write-Output "`nDryRun complete. Re-run with -Mode Prepare to stage local artifacts, or -Mode Publish -AuthorizePublish to publish via gh CLI."
    exit 0
}

New-Item -ItemType Directory -Force -Path $uploadAssetsDir | Out-Null
$stagedApk = Join-Path $uploadAssetsDir $apkFileName
$stagedSha = Join-Path $releaseDir $shaFileName
$stagedNotes = Join-Path $releaseDir "RELEASE_NOTES.md"
Copy-Item -LiteralPath $ApkPath -Destination $stagedApk -Force
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($stagedSha, "$sha256  $apkFileName", $utf8NoBom)
if (-not (Test-Path -LiteralPath $stagedNotes)) {
    [System.IO.File]::WriteAllText($stagedNotes, $notesContent, $utf8NoBom)
}
$manifestJson = ($manifestObj | ConvertTo-Json -Depth 4)
$stagedManifest = Join-Path $releaseDir "update.$Channel.draft.json"
[System.IO.File]::WriteAllText($stagedManifest, $manifestJson, $utf8NoBom)
Write-Output "Staged local release draft in: $releaseDir"

if ($Mode -eq "Prepare" -or -not $AuthorizePublish) {
    Write-Output "`nPrepare mode complete (no remote release published). Pass -Mode Publish -AuthorizePublish when ready to publish."
    exit 0
}

# 8-12. Publish via authenticated GitHub CLI (never overwrite existing release assets)
Write-Step "8-12. Publishing via GitHub CLI (gh)"
$ghCmd = Get-Command gh -ErrorAction SilentlyContinue
if (-not $ghCmd) {
    foreach ($candidate in @("C:\Program Files\GitHub CLI\gh.exe", "$env:LOCALAPPDATA\Programs\GitHub CLI\gh.exe")) {
        if (Test-Path $candidate) {
            $env:PATH = "$(Split-Path $candidate);$env:PATH"
            $ghCmd = Get-Command gh -ErrorAction SilentlyContinue
            break
        }
    }
}
if (-not $ghCmd) {
    throw "GitHub CLI (gh) is not installed. Install via 'winget install GitHub.cli' and run 'gh auth login'."
}
if (-not $env:HTTPS_PROXY) {
    $reg = Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -ErrorAction SilentlyContinue
    if ($reg -and $reg.ProxyEnable -eq 1 -and $reg.ProxyServer) {
        $sysProxy = $reg.ProxyServer
        if ($sysProxy -notmatch "^https?://") { $sysProxy = "http://$sysProxy" }
        $env:HTTPS_PROXY = $sysProxy
        $env:HTTP_PROXY = $sysProxy
    }
}
& gh auth status
if ($LASTEXITCODE -ne 0) {
    throw "GitHub CLI is not authenticated. Run 'gh auth login' first."
}

# Check if tag already exists on GitHub Releases (never overwrite historical APKs)
$prevEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"
$existingRel = & gh release view $tagName --repo $GitHubRepo --json tagName,assets 2>$null
$existingExit = $LASTEXITCODE
$ErrorActionPreference = $prevEap
if ($existingExit -eq 0 -and $existingRel) {
    $relData = $existingRel | ConvertFrom-Json
    if ($relData.assets | Where-Object { $_.name -eq $apkFileName }) {
        throw "IMMUTABILITY GUARD: Release '$tagName' already contains '$apkFileName'. Never overwrite historical published APKs; bump versionCode/versionName instead."
    }
}

$prereleaseFlag = if ($isPrerelease) { "--prerelease" } else { "" }
$createArgs = @("release", "create", $tagName, $stagedApk, $stagedSha, "--repo", $GitHubRepo, "--draft", "--title", "知财 $tagName ($Channel)", "--notes-file", $stagedNotes)
if ($prereleaseFlag) { $createArgs += $prereleaseFlag }

& gh @createArgs
if ($LASTEXITCODE -ne 0) { throw "gh release create failed (exit $LASTEXITCODE)" }

# Verify uploaded remote asset size before publishing
$draftInfo = (& gh release view $tagName --repo $GitHubRepo --json assets | ConvertFrom-Json)
$remoteApk = $draftInfo.assets | Where-Object { $_.name -eq $apkFileName } | Select-Object -First 1
if (-not $remoteApk -or [long]$remoteApk.size -ne $fileSizeBytes) {
    throw "Remote asset verification failed! Expected size $fileSizeBytes, remote=$($remoteApk.size)"
}
Write-Output "Remote asset verified: $($remoteApk.name) ($($remoteApk.size) bytes)"

# Publish draft release
& gh release edit $tagName --repo $GitHubRepo --draft=false
if ($LASTEXITCODE -ne 0) { throw "Failed to publish draft release $tagName" }

# Finally update channel manifest (and root update.json if personal) using UTF-8 without BOM
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $channelManifestPath) | Out-Null
[System.IO.File]::WriteAllText($channelManifestPath, $manifestJson, $utf8NoBom)
if ($Channel -eq "personal") {
    [System.IO.File]::WriteAllText((Join-Path $ReleaseRepoDir "update.json"), $manifestJson, $utf8NoBom)
}

Write-Output "Published $tagName and updated $channelManifestRel. Review 'git diff' in $ReleaseRepoDir and push 'main' + tag '$tagName'."
