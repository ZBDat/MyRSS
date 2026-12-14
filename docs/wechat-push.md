# 推送到微信：可行性方案

## 结论

**个人微信没有官方开放的消息推送 API。** 想要稳定地把 RSS 新文章推到手机上，推荐走 **企业微信（WeCom）**；第三方服务可以应急，个人微信机器人有封号风险，不建议。

## 方案对比

| 方案 | 稳定性 | 成本 | 说明 |
| --- | --- | --- | --- |
| 企业微信群机器人 Webhook | 高 | 免费 | 最简单，建个只有自己的群即可 |
| 企业微信自建应用 | 高 | 免费 | 更可控，可按 userid 定向推送 |
| Server酱 / PushPlus / WxPusher | 中 | 免费额度 + 付费 | 借微信服务号推送，依赖第三方 |
| 个人微信机器人（hook/wechaty） | 低 | - | 违反微信条款，有封号风险，不推荐 |

> 企业微信可以在设置里开启「微信插件」，消息可以直接在微信里收到，不需要额外装 App。

---

## 方案 A：企业微信群机器人（推荐先试）

1. 注册企业微信（个人可注册，创建仅自己的企业）；
2. 建一个群（可只有自己），群设置 → 群机器人 → 添加；
3. 复制 Webhook 地址，形如：
   `https://qyapi.weixin.qq.com/cgi-bin/webhook/send?key=xxxxxxxx`
4. 测试：

```bash
curl 'https://qyapi.weixin.qq.com/cgi-bin/webhook/send?key=YOUR_KEY' \
  -H 'Content-Type: application/json' \
  -d '{"msgtype":"text","text":{"content":"MyRSS 测试消息"}}'
```

支持 `text`、`markdown`、`news` 等消息类型，可带标题和链接。

---

## 方案 B：企业微信自建应用

1. 企业微信管理后台 → 应用管理 → 自建 → 创建应用；
2. 记录 `corpid`、应用 `secret`、`agentid`；
3. 获取 access_token：

```bash
curl 'https://qyapi.weixin.qq.com/cgi-bin/gettoken?corpid=CORPID&corpsecret=SECRET'
```

4. 发送消息：

```bash
curl 'https://qyapi.weixin.qq.com/cgi-bin/message/send?access_token=TOKEN' \
  -H 'Content-Type: application/json' \
  -d '{"touser":"YOUR_USERID","msgtype":"text","agentid":AGENTID,"text":{"content":"MyRSS 有新文章"}}'
```

> `access_token` 有效期约 2 小时，脚本里要做缓存/刷新。

---

## 方案 C：第三方服务（应急）

| 服务 | 接口 | 备注 |
| --- | --- | --- |
| Server酱³ | `https://sctapi.ftqq.com/<SendKey>.send?title=...&desp=...` | 免费额度有限 |
| PushPlus | `https://www.pushplus.plus/send?token=...&title=...&content=...` | 有免费额度 |
| WxPusher | 按其 API 文档 | 需关注其公众号 |

这些服务本质上都是通过微信服务号给你发模板消息，公众号可能被折叠，到达率不如企业微信。

---

## 如何接到 FreshRSS

有两条路：

### 路线 1：FreshRSS 通知扩展（简单）

在 `freshrss/extensions/` 安装支持 Webhook / 通知的扩展，在 FreshRSS「设置 → 扩展」中配置企业微信 Webhook。是否可用取决于所选扩展，安装前先确认其支持的渠道。

### 路线 2：自建轮询脚本（可控，推荐）

用 FreshRSS 的 Google Reader API 定时拉取新文章，再调用企业微信接口推送：

```
定时任务 ──► FreshRSS API(拿未读/新文章) ──► 企业微信 Webhook
```

后续可在 `scripts/` 增加：

- `push/freshrss-client.*`：登录并拉取新文章
- `push/wecom.*`：发送企业微信消息
- 用 cron / 任务计划程序每 5–10 分钟跑一次
- 本地记录已推送的文章 ID，避免重复

这样不依赖 FreshRSS 扩展生态，逻辑透明、可随时调整。

---

## 安全提醒

- Webhook key、`secret`、`access_token` 不要提交到 git，放 `.env` 或独立配置文件；
- 群机器人 key 泄露后可被任何人发消息，泄露后立即重置；
- 公网部署时只把推送脚本放在服务端，不要在客户端暴露密钥。
