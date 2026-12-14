# FreshRSS 扩展

放 FreshRSS 扩展目录（每个扩展一个 `xExtension-*` 文件夹），容器内挂载到
`/var/www/FreshRSS/extensions`。

安装后在 FreshRSS「设置 → 扩展」中启用。

计划使用：

- **Readability**：抓取文章全文
- 通知类扩展：接入企业微信 / Webhook（可选，见 `docs/wechat-push.md`）
