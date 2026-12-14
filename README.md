# MyRSS

自建 RSS 服务：**RSSHub** 负责把没有 RSS 的网站转成订阅源，**FreshRSS** 负责订阅与阅读，**Redis** 做 RSSHub 缓存，**PostgreSQL** 存 FreshRSS 数据。

当前阶段：**内网跑通**。域名 + HTTPS 的公网部署见 `docs/deployment.md`。

## 组件与端口

| 组件 | 宿主端口 | 说明 |
| --- | --- | --- |
| RSSHub | 1200 | 生成 RSS 订阅源 |
| FreshRSS | 8080 | Web 阅读器 / 订阅管理 |
| Redis | 不暴露 | RSSHub 路由缓存 |
| PostgreSQL | 不暴露 | FreshRSS 数据库 |

## 快速开始

### 1. 准备

- Windows：安装 Docker Desktop 并启动
- Linux / VPS：安装 `docker` 与 `docker compose` 插件

### 2. 配置

```bash
cp .env.example .env
```

然后修改 `.env` 里的数据库密码和管理员密码。仓库已自带一份可用的 `.env`（仅内网测试用），正式使用前请更换。

### 3. 启动

```bash
docker compose up -d
docker compose ps
```

> 国内网络拉取镜像失败时，先按 `docs/deployment.md` 的「4.2.1」配置 Docker 镜像加速器。

### 4. 访问

- RSSHub：`http://<本机内网IP>:1200`
- FreshRSS：`http://<本机内网IP>:8080`

首次打开 FreshRSS 时，容器已按 `.env` 自动完成安装并创建管理员，直接用 `.env` 中的 `ADMIN_USER` / `ADMIN_PASSWORD` 登录；若出现安装向导，数据库主机填 `postgres`。

> 用 `ipconfig` 查看本机内网 IPv4，例如 `192.168.1.10`。手机、平板与电脑在同一局域网即可访问。

### 5. 订阅

1. 在浏览器安装 **RSSHub Radar**，在目标网站一键发现/生成 RSS 地址；
2. 把生成的 `http://<本机内网IP>:1200/...` 地址加到 FreshRSS；
3. 旧订阅可通过 FreshRSS 的「订阅管理 → 导入/导出 OPML」迁移。

## 目录结构

```
MyRSS/
├── docker-compose.yml
├── .env.example
├── .env                  # 本地配置（不入库）
├── Caddyfile.example     # 公网部署时的反代示例
├── rsshub/
│   └── custom-routes/    # 自定义路由（P5 阶段）
├── freshrss/
│   └── extensions/       # FreshRSS 扩展（全文等）
├── scripts/
│   ├── backup.sh
│   └── update.sh
└── docs/
    ├── deployment.md     # 完整执行方案与运维
    └── wechat-push.md    # 推送到微信的方案
```

## 文档

- [`docs/deployment.md`](docs/deployment.md)：内网部署、验证、公网上线、备份与排错
- [`docs/wechat-push.md`](docs/wechat-push.md)：推送微信的可行方案（企业微信 / 第三方）

## 常用命令

```bash
docker compose up -d          # 启动
docker compose ps             # 状态
docker compose logs -f rsshub # 看日志
docker compose restart freshrss
docker compose down           # 停止（保留数据）
docker compose down -v        # 停止并删除数据卷（危险）
```
