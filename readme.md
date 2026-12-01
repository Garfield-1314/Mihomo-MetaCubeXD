# Mihomo-MetaCubeXD

在 Debian/Ubuntu 目标机上从本仓库源码构建并部署 MetaCubeXD AIO（Dashboard + Control Agent + mihomo）。
不发布预构建镜像；GitHub Releases 只提供更新说明。

## 快速开始

```bash
git clone https://github.com/Garfield-1314/Mihomo-MetaCubeXD.git
cd Mihomo-MetaCubeXD
git submodule update --init --recursive
git -C mihomo checkout v1.19.27

sudo bash install-mihomo-bypass-router.sh \
  --lan-ip 192.168.5.100 --lan-cidr 192.168.5.0/24
```

## 前置条件

- Debian/Ubuntu，root 权限
- x86_64 或 arm64；树莓派必须是 64 位系统
- 首次构建需要联网；建议至少 3 GB 可用磁盘、2 GB 内存
- 构建固定限制为 2 个 CPU、2 GB 内存；没有 buildx 时自动回退 legacy builder
- 所有部署都在目标机现场构建，不支持导入预构建镜像

## 国内网络

```bash
sudo bash install-mihomo-bypass-router.sh --cn \
  --lan-ip 192.168.5.100 --lan-cidr 192.168.5.0/24
```

`--cn` 会设置：

- `BASE_REGISTRY=docker.m.daocloud.io`
- `APK_MIRROR=https://mirrors.aliyun.com`
- `GOPROXY=https://goproxy.cn,direct`
- `NPM_REGISTRY=https://registry.npmmirror.com`

也可以显式传环境变量：

```bash
sudo env \
  BASE_REGISTRY=docker.m.daocloud.io \
  APK_MIRROR=https://mirrors.aliyun.com \
  GOPROXY=https://goproxy.cn,direct \
  NPM_REGISTRY=https://registry.npmmirror.com \
  bash install-mihomo-bypass-router.sh \
    --lan-ip 192.168.5.100 --lan-cidr 192.168.5.0/24
```

默认 `BASE_REGISTRY=docker.io` 时会先探测 Docker Hub；8 秒不可达直接退出。Docker 走代理但 `curl` 不走时，可设置 `SKIP_REGISTRY_CHECK=1` 跳过探测。

## 安装参数

| 参数 | 说明 |
| --- | --- |
| `--tag TAG` | 本地镜像 tag，默认 `metacubexd-server:local` |
| `--mihomo-tag TAG` | mihomo 版本，默认 `v1.19.27` |
| `--node-version VER` | Node 基础镜像版本，默认 `22` |
| `--go-version VER` | Go 基础镜像版本，默认 `1.26` |
| `--rebuild` | 禁用 Docker 层缓存 |
| `--cn` | 使用国内 Docker、Alpine、Go、npm 镜像 |
| `--lan-ip IP` | 树莓派 LAN IP |
| `--lan-cidr CIDR` | LAN 网段，例如 `192.168.5.0/24` |
| `--set-ip` | 写入持久静态 IP，重启后生效 |
| `--interface IFACE` | `--set-ip` 使用的网卡，默认自动检测 |
| `--gateway IP` | `--set-ip` 网关，默认当前默认路由 |
| `--dns IP` | `--set-ip` 静态 DNS，默认网关 |
| `--host-dns` | 安装并启用 host DNS timer，指向 mihomo |
| `--no-host-dns` | 关闭 host DNS 自动管理 |
| `--host-proxy` | 启用 host shell 代理环境（默认） |
| `--no-host-proxy` | 禁用并删除 host shell 代理环境 |
| `--disable-wifi` | `--set-ip` 时持久禁用 Wi-Fi |
| `--reboot` | 写完静态 IP 后重启 |
| `--help` | 显示全部参数 |

## 环境变量

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `APP_DIR` | `/opt/metacubexd` | 安装目录 |
| `IMAGE_TAG` | `metacubexd-server:local` | 镜像 tag |
| `MIHOMO_TAG` | `v1.19.27` | mihomo 版本 |
| `NODE_VERSION` | `22` | Node 基础镜像版本 |
| `GO_VERSION` | `1.26` | Go 基础镜像版本 |
| `BASE_REGISTRY` | `docker.io` | `golang` / `node` 基础镜像 registry |
| `APK_MIRROR` | 空 | Alpine 包镜像 |
| `GOPROXY` | `https://proxy.golang.org,direct` | Go module 代理 |
| `NPM_REGISTRY` | `https://registry.npmjs.org/` | pnpm / npm 包源 |
| `NUXT_FONTS_DISABLE_REMOTE` | `true` | 跳过 Google Fonts 元数据请求 |
| `SKIP_REGISTRY_CHECK` | `0` | 设为 `1` 跳过 Docker Hub 探测 |
| `LAN_IP` / `LAN_CIDR` | 自动检测 | LAN 地址和网段 |
| `LAN_IFACE` | 自动检测 | LAN 网卡 |
| `DATA_VOLUME` | `metacubexd-data` | 数据卷 |
| `TZ` | `Asia/Shanghai` | 时区 |
| `ROUTER_MODE` | `1` | 路由器模式 |
| `TUN_STACK` | `gvisor` | TUN 栈 |
| `HOST_DNS` | `0` | 宿主机 DNS 自动管理 |
| `HOST_PROXY` | `1` | 是否自动写入 host shell 代理环境 |

## 修改 LAN IP / 静态 IP

只修改安装配置：

```bash
sudo bash install-mihomo-bypass-router.sh \
  --lan-ip 192.168.5.100 --lan-cidr 192.168.5.0/24
```

写入持久静态 IP（重启后生效）：

```bash
sudo bash install-mihomo-bypass-router.sh \
  --lan-ip 192.168.5.100 --lan-cidr 192.168.5.0/24 \
  --set-ip --interface eth0 --gateway 192.168.5.1 --dns 192.168.5.1 \
  --disable-wifi
sudo reboot
```

修改后同步更新客户端的网关/DNS，以及下面的 host DNS 目标地址。安装脚本会重新构建镜像。

## Host DNS

默认 `HOST_DNS=0`，树莓派继续使用主路由 DNS，例如 `192.168.5.1`。

立即切换为 mihomo：

```bash
sudo resolvectl dns eth0 192.168.5.100
sudo resolvectl domain eth0 '~.'
sudo resolvectl flush-caches
```

验证：

```bash
resolvectl query www.google.com
# 应返回 198.18.x.x
```

如果 LAN IP 不是 `192.168.5.100`，替换成实际地址；如果网卡不是 `eth0`，替换成实际网卡名：

```bash
ip -4 route show default
```

恢复为主路由 DNS：

```bash
sudo resolvectl dns eth0 192.168.5.1
sudo resolvectl domain eth0 ''
sudo resolvectl flush-caches
```

持久化/自愈需要重新运行安装脚本并加 `--host-dns`（会重新构建镜像）：

```bash
sudo bash install-mihomo-bypass-router.sh --host-dns --cn \
  --lan-ip 192.168.5.100 --lan-cidr 192.168.5.0/24
```

`--host-dns` 会安装 `metacubexd-host-dns.service` 和 `metacubexd-host-dns.timer`，每分钟确认 DNS；mihomo 不健康时回退到主路由网关。`--no-host-dns` 可关闭自动管理，设置写入 `/opt/metacubexd/.env` 的 `HOST_DNS`。

## Host 代理（export）

默认启用。安装后写入 `/etc/profile.d/metacubexd-proxy.sh`，新登录 shell 自动带：

```bash
export http_proxy=http://127.0.0.1:7890
export https_proxy=http://127.0.0.1:7890
export all_proxy=socks5h://127.0.0.1:7890
export no_proxy=localhost,127.0.0.1,::1,<LAN_CIDR>
```

当前 shell 需要手动加载一次：

```bash
source /etc/profile.d/metacubexd-proxy.sh
```

管理：

```bash
sudo metacubexd-host-proxy on
sudo metacubexd-host-proxy off
sudo metacubexd-host-proxy status
```

已有部署尚未重装时，可以直接运行仓库里的脚本：

```bash
sudo bash scripts/host-proxy.sh on
```

安装时关闭：

```bash
sudo bash install-mihomo-bypass-router.sh --no-host-proxy
```

说明：

- 只影响读取代理环境变量的程序，例如 `curl`、`wget`、`git`、`npm`
- `apt`、Docker daemon 和系统级透明代理不受影响
- `sudo` 默认不继承这些变量，必要时使用 `sudo -E`
- 非登录 shell 和 systemd 服务不会读取 `/etc/profile.d`
- mihomo 不可用时，代理命令会失败；可执行 `sudo metacubexd-host-proxy off` 临时关闭
