# 部署执行方案

## 1. 目标与范围

- **当前阶段**：在局域网内用 Docker Compose 跑通 RSSHub + FreshRSS。
- **后续阶段**：迁移到 VPS，加域名、HTTPS，并做备份与监控。
- **不在本阶段**：自定义抓取内容、微信推送的最终接入（方案见 `wechat-push.md`）。

## 2. 架构

```
外部站点 ──► RSSHub(:1200) ──► Redis(缓存)
                  │
             RSS 订阅
                  ▼
            FreshRSS(:8080) ──► PostgreSQL
                  ▲
         浏览器 / 手机 / 第三方客户端
```

内网阶段两个服务各自映射宿主端口，直接按 IP 访问，不经过反向代理。

## 3. 前置条件

- Docker Desktop（Windows）或 Docker Engine + Compose 插件（Linux）
- 同一局域网内的电脑/手机
- 至少 2 GB 可用内存（RSSHub + Freshrss 全家桶）

## 4. 内网部署步骤

### 4.1 准备配置

```bash
cp .env.example .env
```

编辑 `.env`：

- `DB_PASSWORD`、`ADMIN_PASSWORD` 换成强密码
- 端口冲突时改 `RSSHUB_PORT` / `FRESHRSS_PORT`

### 4.2 启动

```bash
docker compose up -d
docker compose ps
```

四个容器应为 `running`：`myrss-redis`、`myrss-rsshub`、`myrss-postgres`、`myrss-freshrss`。

首次拉取镜像可能需要几分钟。

### 4.2.1 国内网络拉取镜像失败

若出现 `context deadline exceeded` 或 `registry-1.docker.io` 连接失败，给 Docker 配置镜像加速器。

Windows 编辑 `%USERPROFILE%\.docker\daemon.json`（Linux 为 `/etc/docker/daemon.json`）：

```json
{
  "registry-mirrors": [
    "https://docker.m.daocloud.io",
    "https://docker.1ms.run",
    "https://docker.xuanyuan.me",
    "https://docker.nju.edu.cn"
  ]
}
```

保存后重启 Docker Desktop / `systemctl restart docker`，用 `docker info` 确认 `Registry Mirrors` 已生效。

> 镜像站可能变动。若某个不可用，换用其他可用镜像站即可。

### 4.3 获取内网 IP

Windows：

```powershell
ipconfig
```

记下 IPv4，例如 `192.168.1.10`。

Linux：

```bash
ip addr
```

### 4.4 初始化 FreshRSS

容器首次启动时会根据 `docker-compose.yml` 中的 `FRESHRSS_INSTALL` / `FRESHRSS_USER`
自动完成安装并创建管理员（账号见 `.env` 的 `ADMIN_USER` / `ADMIN_PASSWORD`）。

浏览器打开：

```
http://<内网IP>:8080
```

直接用 `.env` 中的管理员账号登录即可。

若日志提示安装失败或出现安装向导（`/i/` 页面），按下表手动填写：

| 字段 | 值 |
| --- | --- |
| 数据库类型 | PostgreSQL |
| 主机 | `postgres` |
| 用户 | `.env` 的 `DB_USER` |
| 密码 | `.env` 的 `DB_PASSWORD` |
| 数据库 | `.env` 的 `DB_BASE` |

> 自动安装只在未安装时执行；已安装后重启不会覆盖数据。密码请避免空格和 shell 特殊字符。

安装完成后：

1. 设置 → 账户 → 关闭「允许注册」；
2. 设置 → 归档 → 按需调整文章保留策略（想长期归档就选永久保留或保留星标）；
3. 设置 → 读取 → 确认自动刷新（容器内 `CRON_MIN=*/20`）。

### 4.5 验证 RSSHub

打开：

```
http://<内网IP>:1200
```

能看到 RSSHub 首页即可。用 RSSHub Radar 选择任意站点生成一条路由做测试。

> 部分路由依赖无头浏览器，需要把镜像换成 `diygod/rsshub:chromium-browser`。

### 4.6 完成首条订阅

1. 在 FreshRSS「订阅管理 → 添加订阅」；
2. 填入 RSSHub 生成地址，例如 `http://192.168.1.10:1200/<路由>`；
3. 等待抓取，确认能读到文章。

若 FreshRSS 容器无法访问宿主内网 IP，可改用 Docker 内部地址：

```
http://rsshub:1200/<路由>
```

或 Windows/macOS 下的 `http://host.docker.internal:1200/<路由>`。

### 4.7 Windows 防火墙

其他设备访问不了时，放行入站端口：

```powershell
New-NetFirewallRule -DisplayName "MyRSS RSSHub" -Direction Inbound -Protocol TCP -LocalPort 1200 -Action Allow
New-NetFirewallRule -DisplayName "MyRSS FreshRSS" -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow
```

## 5. 功能配置

### 5.1 全文输出

在 `freshrss/extensions/` 放入 FreshRSS 的 **Readability** 扩展目录（通常为 `xExtension-Readability`），然后在 FreshRSS「设置 → 扩展」启用。启用后可在阅读时抓取原文全文。

替代方案：接入 FiveFilters Full-Text RSS 服务。

### 5.2 内容过滤

FreshRSS 单个订阅的「过滤动作」支持按标题、正文、作者、标签做正则匹配，可执行：

- 保留 / 屏蔽
- 标记已读
- 加星标
- 打标签

常用场景：屏蔽广告关键词、只保留含特定关键词的文章。

### 5.3 搜索与归档

- 数据库用 PostgreSQL，FreshRSS 自带全文搜索；
- 全局搜索框可搜标题与正文；
- 归档策略在「设置 → 归档」调整，长期归档需配合备份。

### 5.4 OPML 导入导出

「订阅管理 → 导入/导出」：

- 导入：迁移已有阅读器的 OPML；
- 导出：定期备份订阅列表。

### 5.5 自定义路由（P5，待你确定抓取目标）

1. 在 `rsshub/custom-routes/` 新建路由文件；
2. 重启 RSSHub：`docker compose restart rsshub`；
3. 访问 `http://<内网IP>:1200/<命名空间>/<路由>`。

> 不同 RSSHub 版本对运行时自定义路由的加载方式可能不同。落地时以官方 Custom Routes 文档为准；若当前镜像不支持热加载，则改为构建自定义镜像或使用 fork。

### 5.6 微信推送

见 [`wechat-push.md`](wechat-push.md)。推荐企业微信（官方、稳定、免费），个人微信无官方推送 API。

## 6. 日常运维

```bash
docker compose ps                 # 状态
docker compose logs -f rsshub     # RSSHub 日志
docker compose logs -f freshrss   # FreshRSS 日志
docker compose restart rsshub     # 重启单个服务
docker compose down               # 停止，保留数据
```

### 备份

```bash
bash scripts/backup.sh            # 输出到 ./backups
```

建议加入计划任务（Linux 用 cron，Windows 用任务计划程序）。

### 更新

```bash
bash scripts/update.sh
```

更新前先备份。生产环境建议固定镜像 tag，避免 `latest` 意外变更。

## 7. 迁移到 VPS（公网）

1. VPS 安装 Docker + Compose，开放 80/443；
2. 域名 A 记录指向 VPS；
3. 增加 Caddy 服务，参考 `Caddyfile.example`；
4. 关闭 1200/8080 的公网暴露，只保留 80/443；
5. RSSHub 启用 `ACCESS_KEY`，FreshRSS 关闭公开注册；
6. 迁移数据：拷贝 `data/freshrss`、`pg-data` 卷或使用 `pg_dump` + 备份文件恢复；
7. 配置证书自动续签与定时备份。

## 8. 故障排查

| 现象 | 排查 |
| --- | --- |
| 容器反复重启 | `docker compose logs <服务>` 看报错，多为密码/端口冲突 |
| FreshRSS 连不上数据库 | `DB_HOST` 必须是 `postgres`，密码与 `.env` 一致 |
| RSSHub 路由 500 | 该路由可能依赖代理或 chromium 镜像 |
| FreshRSS 抓不到 RSSHub | 换用 `rsshub:1200` 或 `host.docker.internal:1200` |
| 其他设备打不开 | 检查防火墙、确认在同一网段、IP 是否正确 |
| 磁盘增长快 | 调整文章归档策略，清理 `data/` 与旧备份 |
