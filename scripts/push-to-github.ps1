param(
    [string]$RepoUrl = "https://Eddie566655@github.com/Eddie566655/zhicai-releases-.git",
    [string]$Branch = "main",
    [string]$Proxy = ""
)

$ErrorActionPreference = "Stop"

git config --local credential.useHttpPath true

$existingOrigin = git remote | Where-Object { $_ -eq "origin" }
if ($existingOrigin) {
    git remote set-url origin $RepoUrl
} else {
    git remote add origin $RepoUrl
}

$gitProxyArgs = @()
if ($Proxy) {
    $gitProxyArgs = @("-c", "http.proxy=$Proxy", "-c", "https.proxy=$Proxy")
} else {
    $reg = Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -ErrorAction SilentlyContinue
    if ($reg -and $reg.ProxyEnable -eq 1 -and $reg.ProxyServer) {
        $sysProxy = $reg.ProxyServer
        if ($sysProxy -notmatch "^https?://") { $sysProxy = "http://$sysProxy" }
        Write-Output "Detected active Windows system proxy: $sysProxy"
        $gitProxyArgs = @("-c", "http.proxy=$sysProxy", "-c", "https.proxy=$sysProxy")
    }
}

Write-Output "Pushing branch '$Branch' and tags to $RepoUrl..."
& git @gitProxyArgs push -u origin $Branch
if ($LASTEXITCODE -ne 0) {
    throw "git push branch '$Branch' failed (exit code $LASTEXITCODE)."
}

& git @gitProxyArgs push origin --tags
if ($LASTEXITCODE -ne 0) {
    throw "git push tags failed (exit code $LASTEXITCODE)."
}

Write-Output "Done! Next step: Create GitHub Release for tag v3.0.4-rc1 and attach releases/v3.0.4-rc1/upload-assets/ZhiCai-v3.0.4-rc1-personal.apk"
