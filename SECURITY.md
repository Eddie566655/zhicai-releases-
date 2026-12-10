# 安全与发行策略 (SECURITY.md)

## 1. 客户端安全校验链
知财客户端（`com.finance.fourcardledger`）在安装任何 OTA 更新前强制执行以下校验，任一项不通过即阻断安装：
1. **受信任 HTTPS 源**：仅允许 `github.com` / `githubusercontent.com` 及用户显式配置的 HTTPS 地址，禁止关闭 TLS 校验，重定向目标同样校验白名单。
2. **文件完整性**：校验精确字节数 `fileSizeBytes`、完整 `SHA-256` 摘要及 APK ZIP 结构（含 `AndroidManifest.xml`）。
3. **身份与防降级**：校验 APK 内部 `packageName == com.finance.fourcardledger` 且 `versionCode > 当前版本`，拒绝 `.qa` 测试包混入正式渠道、拒绝降级安装。
4. **签名证书兼容**：通过 Android `PackageManager.GET_SIGNING_CERTIFICATES` 比对当前已安装应用签名；若签名不兼容则阻断安装并提示先完成加密备份，**绝不诱导卸载旧版**。

## 2. 隐私与凭据红线
- 严禁在仓库、Release 附件或 APK 中嵌入 `LLM_API_KEY`、`CLIENT_ACCESS_TOKEN`、GitHub PAT、签名 Keystore 或个人账本/账单数据。
- 若本仓库设为私有（Private），请勿在 App 中硬编码 GitHub Token；可通过手机浏览器登录 GitHub 后手动下载，或使用带时效的 HTTPS 签名下载链接。
