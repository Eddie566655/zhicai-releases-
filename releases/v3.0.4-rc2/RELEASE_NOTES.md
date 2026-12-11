# 知财 ZhiCai v3.0.4-rc2 (Personal OTA Candidate)

- **版本号**：`3.0.4-rc2` (`versionCode: 14`)
- **适用渠道**：`personal`（个人自用直发，支持从 `v3.0.4-rc1` 原地 OTA 覆盖升级，保留全部本地账本、DataStore 与 Android Keystore AI 配置）

## 本次修复与安全加固

1. **OTA 安全加固**：
   - 新增 ECDSA P-256 + SHA-256 清单数字签名校验器（`ManifestSignatureVerifier`），支持 `keyId` 密钥轮换与分阶段灰度启用。
   - 升级清单拉取与 APK 下载为**全重定向链逐跳白名单校验**，完整兼容 GitHub Release CDN (`release-assets.githubusercontent.com`)。
   - 提升移动网络下 OTA 检查超时容忍度（25s/30s）并增加 1 次自动超时重试。
2. **vivo 诊断报告 `RPT-7B0404A2` 修复**：
   - 修复已填写 HTTPS 代理地址并测试通过后，仍可能因遗留 `enabled=false` 提示「AI 代理未启用」的问题。
   - 增强多账户口语流水拆分：支持 `9块9` / `9块9毛5` 等阿拉伯元角分金额、识别「从建行卡倒了84块钱到工行卡」为内部转账，并对汇总首句自动去重。
   - 修复诊断中心 `DiagnosticRecorder` 版本号硬编码为 `3.0.3-rc1` 的问题，改为动态读取 `BuildConfig`。
3. **资产页债务归属修复 (`ZC-012`)**：
   - 编辑已有债务时始终展示「归属账户」选择器并持久化 `accountId`，资产页同步展示归属账户与债权方，方便修正债务关联账户（如改为工行卡）。

## 完整性校验
请核对随本 Release 附带的 `ZhiCai-v3.0.4-rc2-personal.apk.sha256` 文件；通过应用内 OTA 升级时，客户端将自动校验文件大小、SHA-256、包名、版本递增及签名兼容性。
