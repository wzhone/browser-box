# Browser Box

一个跑在 Docker 里的远程浏览器桌面。



## TL;DR

```bash
docker run -d \
  --name browser-box \
  --restart unless-stopped \
  -p 127.0.0.1:8443:8443 \
  --shm-size=1g \
  --tmpfs /tmp:size=512m \
  -v browser-box:/home/browser \
  --security-opt no-new-privileges:true \
  --cap-drop ALL \
  ghcr.io/wzhone/browser-box:latest
```

打开 `https://127.0.0.1:8443`。

首次启动的登录密码用 `docker logs browser-box` 查看。



## 启动

```bash
docker run --rm -it \
  --name browser-box \
  -p 127.0.0.1:8443:8443 \
  --shm-size=1g \
  --tmpfs /tmp:size=512m \
  --tmpfs /home/browser/profile:size=512m \
  --security-opt no-new-privileges:true \
  --cap-drop ALL \
  ghcr.io/wzhone/browser-box:latest
```

打开：

```text
https://127.0.0.1:8443
```

第一次访问会看到自签名证书提示，继续访问即可。



## 登录

默认用户名是 `browser`。

如果没有指定密码，启动日志里会打印登录信息。

也可以启动时指定用户名和密码：

```bash
docker run --rm -it \
  --name browser-box \
  -p 127.0.0.1:8443:8443 \
  --shm-size=1g \
  --tmpfs /tmp:size=512m \
  --tmpfs /home/browser/profile:size=512m \
  --security-opt no-new-privileges:true \
  --cap-drop ALL \
  -e BASIC_AUTH_USER=browser \
  -e BASIC_AUTH_PASSWORD='change-me' \
  ghcr.io/wzhone/browser-box:latest
```



## 本地构建

```bash
docker build -t browser-box .
```



## 保留数据

默认启动命令把浏览器数据放在内存里，容器停止后会清掉。

如果想保留登录状态、Cookie、历史记录、下载内容和桌面配置，把启动命令里的这一行删掉：

```bash
--tmpfs /home/browser/profile:size=512m
```

换成：

```bash
-v browser-box-home:/home/browser
```



## 环境变量

常用：

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `BASIC_AUTH_USER` | `browser` | 登录用户名 |
| `BASIC_AUTH_PASSWORD` | 空 | 登录密码，留空时自动生成并打印到日志 |
| `START_URL` | `https://example.com` | Chromium 启动后打开的页面 |
| `WIDTH` | `1440` | 远程桌面初始宽度 |
| `HEIGHT` | `900` | 远程桌面初始高度 |
| `DEPTH` | `24` | 色深 |



## 桌面操作

右键点击空白桌面可以打开菜单，里面有：

- Terminal
- Chromium
