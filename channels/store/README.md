# `store` 应用商店合规渠道说明

`store` 渠道面向 Google Play / 国内主流应用商店发行：

- 客户端由 Gradle `storeRelease` 变体构建（`BuildConfig.IS_STORE_DISTRIBUTION = true`）。
- **严禁包含 `REQUEST_INSTALL_PACKAGES` 权限**，且不提供应用内自下载/自安装 APK 能力，统一由对应应用商店接管更新。
- 本渠道不通过 `update.json` 下发外部 APK 下载链接。
