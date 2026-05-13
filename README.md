# gost-tunnel-hub

基于 `gost` 的 SSH 内网穿透实验。

## 拓扑

- **center compose**：公网中心节点
  - `gost` 自带 `sshd`
  - 对外只暴露统一 `http` 代理入口
  - 每个边缘节点还有自己的独立 HTTP 入口
- **edge compose**：2 个校园边缘节点 + 1 个校园内网服务
  - 边缘节点只保留内部 HTTP 代理 hop，不再提供 SOCKS5
  - 通过 `gost` 的 `rtcp + sshd` 把 HTTP 入口映射到中心
  - 中心统一入口再把流量负载均衡到两个边缘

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
