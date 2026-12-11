<p align="center">
  <img src="assets/logo.png" alt="知财 ZhiCai Logo" width="96" height="96" />
</p>

<h1 align="center">知财 ZhiCai</h1>

<p align="center">
  <strong>本地优先 (Local-First) 原生 Android 个人财务管理与 AI 记账助手</strong><br/>
  确定性整数分核算 · 多来源账单联合去重 · 本地脱敏诊断 · 安全 OTA 在线更新
</p>

<p align="center">
  <a href="https://github.com/Eddie566655/zhicai-releases-/releases/tag/v3.0.4-rc2">最新测试版 v3.0.4-rc2</a> ·
  <a href="CHANGELOG.md">更新日志</a> ·
  <a href="docs/USER_GUIDE.md">使用指南</a> ·
  <a href="PRIVACY.md">隐私政策</a> ·
  <a href="SECURITY.md">安全策略</a> ·
  <a href="https://github.com/Eddie566655/zhicai-releases-/issues/new/choose">问题反馈</a>
</p>

---

## 产品简介

**知财 ZhiCai**（应用包名：`com.finance.fourcardledger`）是一款面向个人长期使用的原生 Android 财务管理 App（Kotlin + Jetpack Compose + Material 3 + Room）：

- **100% 确定性财务核算**：所有正式金额以整数「分」存储，余额、净资产、预算执行、现金流预测均由本地引擎确定性计算，绝不由大模型直接算账或直写数据库。
- **多来源账单联合导入与去重**：支持微信（CSV/XLSX）、支付宝、银行与信用卡账单联合导入、跨来源匹配与防重入账，完整保护历史流水。
- **AI 受控记账（L1–L4）**：支持文字/语音/离线中文 OCR 解析，所有入账变更均经本地草稿与用户明确确认后原子落库。
- **应用内自助诊断中心**：内置脱敏诊断与一键报告导出，不依赖 ADB 或开发者模式即可高效排查问题。
- **安全 OTA 在线更新**：客户端强制校验 HTTPS 白名单、精确文件大小、SHA-256、包名一致、`versionCode` 严格递增、签名兼容及 ECDSA P-256 清单数字签名协议。

---

## 界面预览

| 财务首页总览 | AI 对话记账助手 | 应用内自助诊断中心 |
| :---: | :---: | :---: |
| <img src="assets/screenshot-home.png" alt="首页总览" width="240" /> | <img src="assets/screenshot-ai.png" alt="AI 记账助手" width="240" /> | <img src="assets/screenshot-diagnostics.png" alt="自助诊断中心" width="240" /> |

*(以上截图均来自隔离测试环境，不包含任何真实个人财务数据)*

---

## 下载与更新渠道

### 最新版本下载

| 渠道 | 当前版本 | 适用人群 | 下载与清单地址 |
| :--- | :--- | :--- | :--- |
| **稳定版 (`stable`)** | *待首个正式版验收发布* | 追求长期稳定的正式用户 | 验收完成后发布至 `channels/stable/update.json`（绝不下发 RC/Beta） |
| **个人直发版 (`personal`)** | **v3.0.4-rc2** (`versionCode: 14`) | 个人自用 / 抢先体验 OTA | [下载 APK](https://github.com/Eddie566655/zhicai-releases-/releases/download/v3.0.4-rc2/ZhiCai-v3.0.4-rc2-personal.apk) · [SHA-256](https://github.com/Eddie566655/zhicai-releases-/releases/download/v3.0.4-rc2/ZhiCai-v3.0.4-rc2-personal.apk.sha256) |
| **候选测试版 (`beta`)** | **v3.0.4-rc1** (`versionCode: 13`) | 参与 RC/Beta 测试验收 | [GitHub Pre-release 页面](https://github.com/Eddie566655/zhicai-releases-/releases/tag/v3.0.4-rc1) |

### 应用内 OTA 清单地址 (Endpoints)

在知财 App 中进入 **我的 → 关于知财 → 检查更新**，配置对应渠道的 HTTPS 清单地址：

- **personal（推荐自用）**：`https://raw.githubusercontent.com/Eddie566655/zhicai-releases-/main/channels/personal/update.json`
- **beta（候选测试）**：`https://raw.githubusercontent.com/Eddie566655/zhicai-releases-/main/channels/beta/update.json`
- **default（根目录别名，等同 personal）**：`https://raw.githubusercontent.com/Eddie566655/zhicai-releases-/main/update.json`
- **stable（稳定版，待发布）**：`https://raw.githubusercontent.com/Eddie566655/zhicai-releases-/main/channels/stable/update.json`

---

## 系统要求与安装说明

- **最低系统要求**：Android 8.0（API 26）及以上，推荐 Android 11+。
- **覆盖升级保护**：直接覆盖安装新版即可，**无需卸载旧版**，本地 Room 账本、加密备份设置、DataStore 与 Android Keystore 中的 AI 配置均完整保留。
- **首次应用内更新权限**：在 vivo（OriginOS）/ 小米（HyperOS）等设备上首次通过应用内更新安装时，系统会引导开启「允许此来源安装应用」，授权后点击系统安装确认即可。
- 详细图文说明与排查步骤请见 [docs/USER_GUIDE.md](docs/USER_GUIDE.md)。

---

## 隐私与安全声明

- 本软件为**本地优先**应用，您的账本、流水、预算、债务与 AI 密钥仅存储在您的手机本地。
- 本公开仓库仅托管更新清单、Schema、发行文档与经校验的 Release 产物，**绝不包含** Android 源码、任何个人财务数据、银行账单、API Key、代理令牌或签名私钥。
- 详细隐私政策请参阅 [PRIVACY.md](PRIVACY.md)，OTA 安全与数字签名协议请参阅 [SECURITY.md](SECURITY.md) 与 [docs/OTA_PROTOCOL.md](docs/OTA_PROTOCOL.md)。

---

## 问题反馈

如遇到崩溃、账单导入异常或 OTA 更新问题，请通过 [GitHub Issues](https://github.com/Eddie566655/zhicai-releases-/issues/new/choose) 提交反馈。

> **隐私提醒**：切勿在公开 Issue 中粘贴真实财务余额、完整银行/微信/支付宝账单、DeepSeek API Key、代理令牌或未经脱敏的原始日志。请优先使用 App 内 **我的 → 帮助与诊断 → 问题反馈与诊断** 生成并预览脱敏报告后再按需摘录。
