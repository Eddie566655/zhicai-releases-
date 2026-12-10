# GitHub `main` 分支保护与 Rulesets 配置建议（需仓库管理员手动操作）

由于 GitHub 分支保护规则与仓库安全设置必须由仓库管理员（`Eddie566655`）在 Web 控制台或具备 `repo:admin` 权限的环境中完成，请按以下清单配置：

## 1. 保护 `main` 分支（Settings → Rules → Rulesets → New branch ruleset）
- **Ruleset Name**: `Protect main OTA channel`
- **Enforcement status**: `Active`
- **Target branches**: `Default branch (main)`
- 建议勾选规则：
  - **Restrict deletions**：禁止删除 `main` 分支。
  - **Block force pushes**：禁止 `git push --force`，保证 `versionCode` 单调递增历史不可篡改。
  - **Require status checks to pass**：必选检查项添加 `validate`（来自 `.github/workflows/validate-manifest.yml`），确保任何不合法的 `update.json` 无法合入 `main`。
  - **Require linear history**（可选）：保持发布记录线性可追溯。

## 2. 保护版本标签（Tag Ruleset）
- **Target tags**: `v*`
- 勾选 **Restrict deletions** 与 **Block force pushes**，防止已发布版本标签（如 `v3.0.4-rc1`）被篡改或覆盖历史 APK。

## 3. 修正 `v3.0.4-rc1` 的 Pre-release 标识
- 当前远程审计发现 `v3.0.4-rc1` 在 GitHub Releases 中未勾选 **Set as a pre-release**。
- 请进入 `https://github.com/Eddie566655/zhicai-releases-/releases/edit/v3.0.4-rc1`，勾选 **Set as a pre-release** 并点击 **Update release**。

## 4. 可选：启用离线清单签名密钥
- 在安全本机使用 OpenSSL 生成 ECDSA P-256 密钥对（私钥严禁提交 Git）：
  ```bash
  openssl ecparam -name prime256v1 -genkey -noout -out zhicai-ota-v1.private.pem
  openssl ec -in zhicai-ota-v1.private.pem -pubout -out zhicai-ota-v1.public.pem
  ```
- 将公钥 Base64 写入客户端 `ManifestSignatureVerifier.EMBEDDED_PUBLIC_KEYS["v1"]`，私钥仅用于离线发布环境或 GitHub Actions Secret。
