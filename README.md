# Seltify

💧 基于 Vapor 框架开发的高效、现代化通知管理平台，支持多渠道实例、任务管理、管理员账户系统，前后端一体，支持 Docker 部署。

## 快速开始

要使用 Swift 包管理器构建项目，请在项目根目录下的终端运行以下命令：
```bash
swift build
```

要运行项目并启动服务器，请使用以下命令：
```bash
swift run
```

## Docker

```bash
docker run -d \
  -p 8080:8080 \
  -v $(pwd)/database:/app/database \
  --name seltify \
  rickkkk/seltify-app:latest
```
**默认帐户admin, 密码写在database/password.txt里**

## Todo

- ☑️ 微信应用通知
- ⬜️ Webhook 通知支持
- ⬜️ Telegram Bot 通知支持
- ⬜️ SMTP 邮件通知支持

