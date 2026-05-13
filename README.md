# gost-tunnel-hub

基于 `gost` 的 SSH 内网穿透实验。

## 拓扑

- **center compose**：公网中心节点
  - `gost` 自带 `sshd`
  - 对外只暴露统一 `http` 代理入口
  - 每个边缘节点还有自己的独立 HTTP 映射入口
- **edge compose**：2 个校园边缘节点 + 1 个校园内网服务
  - 边缘节点只开一个**本地 HTTP 代理端口**，不对宿主机暴露
  - 通过 `gost` 的 `rtcp + sshd` 把这个本地 HTTP 代理映射到中心
  - 中心统一入口再把流量负载均衡到两个边缘

## 原理链路

这套实验里，`gost` 只做一件事：**把“本来在边缘里才能访问到的校园服务”，通过一条 SSH 隧道搬到公网中心，再让公网客户端从中心访问。**

一次请求的路径是：

1. 你在公网机器上访问中心的 HTTP 代理，例如 `curl -x http://center:18080 http://campus-web:8080`
2. 请求先进入 **center 的 HTTP 代理服务**
3. 这个服务不是直接连校园网，而是先看自己的 **chain**
4. `chain` 里有两个候选节点：`edge-1` 和 `edge-2`
5. `selector` 会挑一个边缘节点做当前这次转发
6. 被选中的边缘节点，会把中心上的“远程映射端口”`20081` 或 `20082` 接到自己的**本地 HTTP 代理**
7. 这个远程端口背后，是边缘容器里的 `gost` 通过 **内置 SSH** 主动连上中心后建立的隧道
8. 本地 HTTP 代理再把流量转到自己网络里的 `campus-web:8080`
9. 最后响应沿原路返回到公网客户端

## 配置名怎么理解

刚接触 `gost` 时，可以把这些字段理解成下面这样：

| 字段 | 作用 |
|---|---|
| `services` | 这个 `gost` 要开哪些服务 |
| `listener` | 这个服务“从哪种协议收请求” |
| `handler` | 收到请求后“按什么逻辑处理” |
| `chain` | 这个服务要走哪条上游链路 |
| `hops` | 链路里的每一跳 |
| `nodes` | 这一跳里有哪些候选节点 |
| `selector` | 多个候选节点里选哪一个 |
| `connector` / `dialer` | 两端用什么协议把这一跳连起来 |
| `rtcp` | 远程 TCP 转发，把边缘上的服务映射到中心 |
| `sshd` | GOST 自带的 SSH 传输，不依赖宿主机 `sshd` |

## 这份实验里每个文件负责什么

| 文件 | 作用 |
|---|---|
| `compose/center/docker-compose.yml` | 启动公网中心 `gost` |
| `compose/center/gost/center.yaml` | 定义中心的 `sshd` 和统一 HTTP 入口 |
| `compose/edge/docker-compose.yml` | 启动两个边缘和校园内网服务 |
| `compose/edge/gost/edge-1.yaml` | 定义边缘 1 到中心的隧道和校园服务直转发 |
| `compose/edge/gost/edge-2.yaml` | 定义边缘 2 到中心的隧道和校园服务直转发 |
| `compose/edge/campus/index.html` | 模拟校园内网里的一个网页 |
| `scripts/up.sh` | 创建共享网络并启动两套 compose |
| `scripts/verify-experiment.sh` | 验证 HTTP 入口、边缘切换和重启恢复 |
| `scripts/down.sh` | 关闭两套 compose |

## 启动

```bash
./scripts/up.sh
```

## 验证

```bash
./scripts/verify-experiment.sh
```

验证内容包括：

- 单独访问 `edge-1` / `edge-2` 的 HTTP 入口
- 通过中心统一 `http` 代理入口访问校园内网
- 中心和单个边缘重启后，连接会自动恢复

## 关闭

```bash
./scripts/down.sh
```

## 端口

| 端口 | 说明 |
|---|---|
| 2222 | center `gost` sshd |
| 18080 | center 统一 `http` 代理 |
| 20081-20082 | 各 edge 独立 `http` 入口 |

## 备注

首次运行前会自动创建共享网络 `gost-hub-net`。

## 高可用说明

- 所有容器都配置了 `restart: unless-stopped`
- 边缘到中心的 SSH 连接启用了 keepalive 和重试
- 中心重新启动后，边缘会自动恢复隧道
- 单个边缘离线期间，中心统一入口仍可通过其他边缘继续提供访问
