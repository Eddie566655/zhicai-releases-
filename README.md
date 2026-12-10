# 知财 ZhiCai — Releases & OTA Update Repository

本仓库是 **知财 ZhiCai**（包名 `com.finance.fourcardledger`）的独立版本发布与 OTA 在线更新清单仓库，与 Android 源码仓库及 AI 代理仓库完全解耦。

## 在线更新清单地址 (OTA Endpoints)

在知财 App 中进入 **我的 → 关于知财 → 在线更新与版本检查**，填入对应渠道的 HTTPS 清单地址即可启用自动/手动在线更新：

| 渠道 | 说明 | 清单地址 (`update.json`) |
| :--- | :--- | :--- |
| **personal**（推荐自用） | 个人自用直发通道，签名与现存 vivo 版本兼容 | `https://raw.githubusercontent.com/chenhaolin637/zhicai-releases/main/channels/personal/update.json` |
| **beta**（候选测试） | RC / Beta 候选测试通道 | `https://raw.githubusercontent.com/chenhaolin637/zhicai-releases/main/channels/beta/update.json` |
| **default**（根目录别名） | 等同 `personal` 通道 | `https://raw.githubusercontent.com/chenhaolin637/zhicai-releases/main/update.json` |
| **stable**（稳定版） | 仅在真机完整验收后发布，拒绝 RC/Beta | `https://raw.githubusercontent.com/chenhaolin637/zhicai-releases/main/channels/stable/update.json`（待首个稳定版发布） |

## 仓库目录结构

```text
zhicai-releases/
├── update.json                                # 默认更新清单（personal 渠道）
├── channels/
│   ├── personal/update.json                   # 个人自用渠道清单
│   └── beta/update.json                       # 候选测试渠道清单
├── schemas/
│   └── update-manifest-1.0.json               # update.json 严格 JSON Schema v1.0
├── releases/
│   └── v3.0.4-rc1/
│       ├── RELEASE_NOTES.md                   # GitHub Release 更新说明
│       ├── ZhiCai-v3.0.4-rc1-personal.apk.sha256
│       └── upload-assets/                     # 本地待上传至 GitHub Release Assets 的 APK（已被 .gitignore 忽略）
├── scripts/
│   └── push-to-github.ps1                     # 一键推送本仓库至 GitHub 的辅助脚本
└── .github/workflows/
    └── validate-manifest.yml                  # 自动校验 update.json 格式与安全规则
```

## 首次上传到 GitHub 步骤

1. 在 GitHub 上新建仓库 `chenhaolin637/zhicai-releases`（建议先设为 **Public** 以便手机端免 Token 直接访问 `raw.githubusercontent.com` 与 Release 下载；如需 Private 请参见 `SECURITY.md`）。
2. 在本目录运行推送脚本（或手动执行 `git remote add origin ... && git push -u origin main --tags`）：
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/push-to-github.ps1 -RepoUrl "https://github.com/chenhaolin637/zhicai-releases.git"
   ```
3. 在 GitHub 仓库页面进入 **Releases → Draft a new release**：
   - Tag 选择 `v3.0.4-rc1`
   - Title 填写 `知财 v3.0.4-rc1 (Personal OTA)`
   - 正文复制 `releases/v3.0.4-rc1/RELEASE_NOTES.md`
   - 将本地 `releases/v3.0.4-rc1/upload-assets/ZhiCai-v3.0.4-rc1-personal.apk` 与 `releases/v3.0.4-rc1/ZhiCai-v3.0.4-rc1-personal.apk.sha256` 拖入附件区并发布。

## 安全与数据保护声明

- 本仓库仅分发更新清单与经验证的安装包，**绝不包含**任何个人财务数据、银行账单、API Key、代理令牌或签名密钥。
- 客户端下载安装前强制校验：HTTPS 白名单、精确文件大小、SHA-256、包名一致、`versionCode` 严格递增（禁止降级）及签名证书兼容性。
