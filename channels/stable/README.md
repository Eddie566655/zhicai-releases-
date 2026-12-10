# `stable` 稳定版渠道说明

`channels/stable/update.json` 仅用于发布**已通过完整真机验收（含 vivo 正式机人工验收、小米 QA 隔离回归、数据库无损迁移与真实账单校验）**的正式稳定版本。

- 严禁将 `rc`、`beta`、`alpha` 候选版本写入本渠道。
- 当前最新可用版本为候选测试版 `v3.0.4-rc1`，请前往 `channels/personal/update.json` 或 `channels/beta/update.json` 获取。
- 首个正式稳定版（如 `v3.0.4`）验收完成后，将由 `scripts/publish-release.ps1 -Channel stable` 自动生成本目录的 `update.json`。
