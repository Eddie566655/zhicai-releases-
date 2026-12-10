# 知财 ZhiCai — OTA 在线更新安全协议与签名规范 (v1.0)

本文档定义知财 Android 客户端（`com.finance.fourcardledger`）与公开 OTA 发行仓库（`Eddie566655/zhicai-releases-`）之间的更新清单格式、数字签名机制、密钥轮换策略与安全校验链。

## 1. 客户端 8 层安全校验链

客户端在下载与安装任何更新包前，按顺序强制执行以下校验，任一项不通过即阻断安装并写入脱敏诊断记录：

1. **受信任 HTTPS 源白名单**：清单地址与下载地址均必须为 `https://`，严禁关闭 TLS 校验；默认白名单包含 `github.com`、`api.github.com`、`raw.githubusercontent.com`、`objects.githubusercontent.com`、`releases.githubusercontent.com`、`release-assets.githubusercontent.com`。
2. **全链路重定向校验**：下载与拉取清单时逐跳检查 HTTP 重定向链（`response.priorResponse`），防止重定向劫持至不受信任域名。
3. **清单 Schema 与数字签名校验**：校验 `schemaVersion == "1.0"`、必填字段、非占位 URL，以及 `manifestSignature`（详见第 2 节）。
4. **包名与渠道隔离**：强制 `manifest.packageName == 当前应用包名`；`.qa` 隔离测试包严禁进入正式渠道；`stable` 渠道严禁接收 `rc`/`beta`/`alpha` 候选版本。
5. **严格版本递增（防降级）**：使用整数 `versionCode` 严格判断（`manifest.versionCode > currentVersionCode`），禁止降级覆盖安装，保护 Room 数据库无损前向迁移。
6. **精确文件大小与 SHA-256 摘要**：校验本地临时文件精确字节数 `fileSizeBytes` 与完整 64 位小写 `SHA-256`。
7. **APK 物理结构与内部清单**：校验合法 ZIP 结构（含 `AndroidManifest.xml`），并通过 Android `PackageManager.getPackageArchiveInfo` 复核 APK 内部真实 `packageName` 与 `versionCode`。
8. **签名证书兼容校验**：比对新 APK 与当前已安装应用的 `GET_SIGNING_CERTIFICATES` SHA-256 指纹；若不兼容则立即中止并提示先加密备份，**绝不诱导用户卸载旧版**。

## 2. 清单数字签名协议 (`manifestSignature`)

SHA-256 仅能保证 APK 文件与 `update.json` 一致，不能单独防止仓库被篡改时同时替换 `update.json` 与 APK。因此客户端内置 **ECDSA P-256 + SHA-256 (`SHA256withECDSA`)** 清单验签机制（`ManifestSignatureVerifier`）。

### 2.1 字段格式
```text
ecdsa-p256-sha256:<keyId>:<base64DerSignature>
```
- `ecdsa-p256-sha256`：固定算法标识（NIST P-256 / `secp256r1` + `SHA256withECDSA`，DER 编码签名后 Base64）。
- `<keyId>`：公钥版本标识（如 `v1`、`v2`），用于支持无停机密钥轮换。
- `<base64DerSignature>`：对规范化载荷签名后的标准 Base64 字符串。

### 2.2 规范化序列化规则（Canonical Payload）
按以下固定字段字典序拼接为 UTF-8 字符串，使用 `\n`（LF）分隔，末尾无多余换行；`releaseNotes` 先将 `\r\n`/`\r` 归一为 `\n` 后取小写十六进制 SHA-256 摘要，避免多行文本转义歧义：

```text
appName=<appName.trim()>
channel=<channel.trim().lowercase()>
downloadUrl=<downloadUrl.trim()>
fileSizeBytes=<fileSizeBytes>
forceUpdate=<true|false>
minSdk=<minSdk>
packageName=<packageName.trim()>
publishedAt=<publishedAt.trim()>
releaseNotesSha256=<sha256_hex(normalized_releaseNotes)>
schemaVersion=<schemaVersion.trim()>
sha256=<sha256.trim().lowercase()>
versionCode=<versionCode>
versionName=<versionName.trim()>
```

### 2.3 分阶段灰度启用策略
- **阶段一（当前 `v3.0.4-rc2` 兼容期）**：
  - `requireSignature = false`：对旧版无签名清单（`manifestSignature = null`）保持向后兼容；
  - 一旦清单携带 `manifestSignature`，客户端**立即强制验签**，任何格式错误、未知 `keyId` 或字段篡改均直接拒绝。
- **阶段二（强制验签期）**：
  - 发布者在离线安全环境生成 ECDSA P-256 密钥对（私钥仅保存在离线/硬件安全环境或 GitHub Encrypted Secrets，严禁提交至任何仓库），将公钥写入客户端 `ManifestSignatureVerifier.EMBEDDED_PUBLIC_KEYS` 并发布兼容版；
  - 待活跃设备升级完毕后，在下一正式版将 `requireSignature` 切换为 `true`。

### 2.4 密钥轮换方案
1. 生成新密钥对 `v2`（保留离线安全存储）。
2. 在客户端中同时内置 `{"v1": "<pub1>", "v2": "<pub2>"}` 并发布过渡版本。
3. 发布端切换为使用 `v2` 私钥签发后续 `update.json`。
4. 确认旧设备完成升级后，在后续版本中移除 `v1` 公钥；若发生私钥疑似泄露，立即发布紧急版本移除对应 `keyId` 并切换新密钥。
