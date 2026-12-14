# 自定义路由

把 RSSHub 自定义路由文件放在这里，容器内挂载到 `/app/lib/routes/custom`。

- 新增/修改路由后执行：`docker compose restart rsshub`
- 访问格式：`http://<内网IP>:1200/<命名空间>/<路由>`
- 不同 RSSHub 版本对运行时加载的支持可能不同，落地前以官方 Custom Routes 文档为准

具体抓取目标待定。
