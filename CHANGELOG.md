# 更新日志

记录 Mihomo-MetaCubeXD 在树莓派旁路由、安装脚本、镜像构建和发布流程上的变更。

## 未发布

### 变更

- 不再发布预构建镜像；安装脚本始终在部署目标机上从源码构建。
- 删除历史 GitHub Release 中的镜像附件；Release 页面和 tag 保留，仅提供更新说明。
- Release workflow 不再构建或上传交付包，只生成 release notes。
- 安装脚本内联 Docker 构建逻辑，删除 `scripts/build-local-image.sh`、`scripts/package-pi-image.sh` 和 `scripts/aio-ab-upgrade.sh`。
- 移除 `--image`、`--archive`、`--no-build`、`--platform`、`--no-cleanup`，只保留源码构建路径。
- 移除 A/B 升级和 `metacubexd-upgrade-recover.service`；安装时自动清理旧版残留。
- 构建固定限制为 2 个 CPU、2 GB 内存；Go、Node 和 pnpm 的内部并发同步限制。
- 修复树莓派 Docker 没有 buildx 时强制 BuildKit 导致构建失败的问题；自动回退 legacy builder，并保留 2 CPU / 2 GB 限制。
- 新增 `--cn` 一键使用国内 Docker、Alpine、Go 和 npm 镜像；Docker Hub 不可达时快速提示，不再等待构建超时。
- CI 移除 arm64 Pi 打包任务，amd64 构建改为 workflow 内联 buildx。
- README 更新为纯源码部署与手动回滚说明。
- README 补充 host DNS 手动切换/恢复命令，以及修改 LAN IP 和持久静态 IP 的方法。
- 默认写入 host shell 代理环境（`/etc/profile.d/metacubexd-proxy.sh`），新增 `--host-proxy` / `--no-host-proxy` 和 `metacubexd-host-proxy` 命令；仅影响支持代理环境变量的程序，不做透明代理。

## v1.275.2-mihomo-v1.19.27-r2.2（2026-12-01）

### 修复

- 订阅拉取超时从 30 秒放宽到 120 秒，慢速订阅源不再导入/刷新失败。
- 内核启动未在就绪窗口内响应时自动重试（最多 3 次），避免激活配置后内核停在 stopped。
- 导入订阅后自动为该分组选一条可用节点，不再默认停在死节点上。
- 镜像内置 `country.mmdb`，配置校验不再从 GitHub 下载地理库。
- 安装结束立即应用转发规则（FORWARD 放行、NAT、ICMP/UDP 绕过 TUN），不再等定时器首跳。
- 健康检查定时器在安装后立即锚定，重建 unit 后不会丢失下一次触发。
- 首次打开面板时对默认后端的静默探测最多重试 5 次，容器刚启动不再直接报“后端不可达”。

### 变更

- Clash API 密钥默认不再生成（`CLASH_SECRET` 为空即免鉴权），重装后浏览器不必重新填密钥；需要鉴权时显式设置 `CLASH_SECRET`。
- 宿主机 DNS 管理改为 opt-in（默认不改，仍可用 `--host-dns` 开启）。
- RustDesk 的 21115-21119 端口与 `rustdesk.com` 域名默认直连（vless/ws 节点不承载 UDP）。

## v1.275.2-mihomo-v1.19.27-r2.1（2026-11-25）

### 修复

- AIO Router 节点同步：源订阅自动刷新后立即热更新对应 mihomo provider，失败时才回退重启内核。
  - 修复订阅已从 15 个节点更新到 30 个，但 `📦` 分组仍显示旧节点、最长要等内核下一次 24 小时 tick 的问题。
  - 不再用较旧的 profile 副本覆盖内核已更新的 provider 缓存，避免节点回退和重置 24 小时刷新计时。
  - 无法解析的订阅内容保留上一次可用节点，不触发无意义的内核重启。

### 新增

- A/B 镜像升级：`aio-ab-upgrade.sh` + `metacubexd-upgrade-recover.service`。
  - 新镜像先进备用槽位，`mihomo -t` 和独立控制面预检通过后才切换。
  - 切换后 host 侧自检 90 秒：控制面、内核 PID、TUN、ip rule/table、DNS、代理、独立 netns 客户端、provider 数量、关键日志。
  - 连续失败或掉电重启时自动回滚到旧槽位和备份数据。
  - 升级脚本可 `--detach` 交给 systemd-run，SSH 断开不会中断升级。

## v1.275.2-mihomo-v1.19.27-r2（2026-11-20）

### 新增

- 宿主机 DNS 自动管理：新增 `metacubexd-host-dns.service` 和 `metacubexd-host-dns.timer`。
  - 容器健康时，把树莓派本机的 DNS 指向 `<LAN_IP>:53`。
  - mihomo 不健康时回退到主路由网关，避免宿主机完全无法解析。
  - timer 每分钟重新确认，网络配置被改回后可以自动恢复。
- 新增 `--no-host-dns`，允许关闭宿主机 DNS 自动管理；设置写入 `/opt/metacubexd/.env` 的 `HOST_DNS`，升级时保留。
- 新增 `--no-cleanup`，部署成功后保留安装包，便于排查。
- 安装脚本在 `--archive` 模式加载镜像前，自动校验包内 `SHA256SUMS`。
  - 校验失败会直接退出，不会执行 `docker load` 或重建容器。
  - 非 bundle 模式或没有 `SHA256SUMS` 时跳过校验。
- 部署成功且宿主机 DNS 验证通过后，自动删除镜像包、外层 bundle、安装脚本，以及旧版遗留的 SHA256 文件。
- 新增本更新日志。

### 修复

- 修复树莓派本机 DNS 仍走主路由，导致 `www.google.com` 被解析到污染 IP 的问题。
  - 修复前：树莓派本机解析到 `157.240.7.20` 等污染地址，`ping` 和直连 `curl` 失败。
  - 修复后：本机解析到 `198.18.x.x` 的 fake-ip，`curl` 经代理返回 `204`。
- 修复 Ubuntu `stonking` 源返回 400 导致 `apt-get update` 阻塞升级的问题。
  - 运行时依赖已存在时跳过 apt。
- 修复升级后旧镜像和安装包残留的问题。
- Release 不再发布外层 `.tar.gz.sha256`，避免额外下载项。

### 变更

- 保留包内 `SHA256SUMS`，用于校验安装脚本、镜像包和 README。
- 不再生成外层 `.sha256` 文件。
- CI 和 Release 只上传/发布 `dist/*.tar.gz`。
- 升级时保留 `/opt/metacubexd/.env` 和 `metacubexd-data` 数据卷。
- 升级前的镜像保存为 `metacubexd-server:pi.previous`，验证通过后可手动删除。

## 后续计划

### 可靠性

- [ ] host DNS 增加 DNS 探测、连续失败阈值和 networkd/NetworkManager dispatcher，减少切换延迟和抖动。
- [ ] 安装时校验 `LAN_IP` 是否属于 `LAN_IFACE`、是否等于默认网关，以及 `LAN_IP:53` 是否被占用。
- [ ] IPv6 旁路收口：明确关闭 IPv6，或补齐 IPv6 TUN、路由和防火墙规则。
- [ ] 检测 `LAN_IP` 变化并提示重新生成配置；文档强调 DHCP 保留或静态 IP。

### 安全

- [ ] 限制 8080/9090/7890 只允许 LAN 访问，避免 Dashboard 和代理端口暴露。
- [ ] 安装日志不再输出 `CLASH_SECRET`，改为提示从 `.env` 读取。
- [ ] 提供可选的 Dashboard 认证，或只允许通过 WireGuard/Tailscale 访问。

### 功能

- [ ] 增加 `sniffer`，从 TLS SNI 恢复域名，处理客户端使用自有 DNS 的情况。
- [ ] 分流规则增加 `GEOSITE,CN,DIRECT`，减少 DNS 解析结果导致的误判。
- [ ] 新增 `scripts/verify-pi.sh`，一键验证宿主机 DNS、TUN、容器、timer 和外部客户端。
- [ ] 增加构建资源限制（2 CPU / 2 GB）的自动化验证。

### 运维

- [ ] 限制 systemd journal 大小，避免长期写满 SD 卡。
- [ ] 增加温度、欠压和磁盘检查，例如 `vcgencmd get_throttled` 和 `thermal_zone0`。
- [ ] 做一次备份恢复演练，并补充恢复文档。
- [ ] 自动化清理旧镜像，同时保留最近一个可回滚版本。

### 发布与文档

- [ ] 合并当前分支后打新 tag，确认 release 只生成更新说明、不附带镜像。
- [ ] 在 README 中说明构建资源限制和构建失败排查。
- [ ] 补充 fake-ip `ping` 与真实连通性的区别，以及 `LAN_IP`、网关、DNS 的拓扑说明。
- [ ] 补充 host DNS、`--no-host-dns` 和回滚流程的排错文档。

## v1.275.2-mihomo-v1.19.27

- MetaCubeXD 1.275.2 + mihomo v1.19.27 树莓派交付包。
- AIO Router：受管基础配置、多订阅 provider、TUN、DNS 和分流规则自动生成。
- 支持 `--archive` 离线加载镜像，以及保留 `.env` 和数据卷的覆盖升级。
