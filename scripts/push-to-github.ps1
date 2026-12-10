param(
    [string]$RepoUrl = "https://github.com/Eddie566655/zhicai-releases-.git",
    [string]$Branch = "main"
)

$ErrorActionPreference = "Stop"

$existingOrigin = git remote | Where-Object { $_ -eq "origin" }
if ($existingOrigin) {
    git remote set-url origin $RepoUrl
} else {
    git remote add origin $RepoUrl
}

Write-Output "Pushing branch '$Branch' and tags to $RepoUrl..."
git push -u origin $Branch
git push origin --tags
Write-Output "Done! Next step: Create GitHub Release for tag v3.0.4-rc1 and attach releases/v3.0.4-rc1/upload-assets/ZhiCai-v3.0.4-rc1-personal.apk"
