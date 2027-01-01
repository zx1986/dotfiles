# Pinggy 使用指南與適用情境（SSH Localhost Tunneling）

Pinggy 是一款透過標準 OpenSSH（`ssh`）在 port `443` 上建立反向隧道（reverse tunnel）的工具，**免安裝額外 binary、免註冊即可使用**，能快速將本機服務（`localhost`）暴露到公開網址。本文件整理它的適用情境、工具選型比較、常用指令與安全注意事項。

> [!TIP]
> 由於只需要內建的 `ssh` 用戶端，本 repo 不需要在 `.chezmoidata.yaml` 安裝任何套件；`docs/` 已列於 `.chezmoiignore`，不會被 `chezmoi apply` 複製到 `$HOME`。

---

## 一、適用情境與工具選型

### 推薦情境（✅）

- **Webhook 本機開發除錯**：串接 LINE Bot、Stripe、GitHub App 等外部服務時，搭配內建 Web Debugger（`localhost:4300`）即時檢視與重放 HTTP 請求。
- **快速 Demo／手機實機測試**：加上 `qr` 旗標在終端機印出 QR Code，手機掃描就能直接連到本機開發伺服器。
- **受限或臨時環境**：在容器、跳板機或無安裝權限的主機上，無法安裝 `ngrok`／`cloudflared` 時，可直接用內建 `ssh` 走 port `443` 穿透一般防火牆。
- **臨時 TCP／SSH 反向穿透**：短暫將本機 `22` 或資料庫 port 轉出給外部測試（建議同時限制存取與用完即關）。
- **免註冊即開即用**：只想臨時分享一次預覽連結，不想先申請帳號、設定 token 或 DNS。

### 不適用情境（❌）

- **正式環境／長期穩定服務**：免費版有 60 分鐘連線逾時與隨機子網域限制，重連後網址會變動。
- **企業高敏或合規內網**：免費 HTTP 隧道會在 Pinggy edge 終止 TLS；若法規或資安政策不允許第三方解密流量，請改用 `tls@` 端對端加密、公司 VPN 或 Tailscale。
- **Air-gapped 離線環境**：例如本 repo 中 `is_offline: true` 的無外網主機無法連線至 Pinggy 伺服器。

### 常見內網穿透工具比較

| 工具 | 安裝需求 | 帳號需求 | 支援協定 | 免費限制 | 最佳情境 |
| --- | --- | --- | --- | --- | --- |
| **Pinggy** | 免安裝（內建 `ssh`；UDP 需 CLI/Docker） | 免註冊（Pro 需帳號） | HTTP(S)、TCP、TLS、TLSTCP、UDP | 60 分鐘逾時、隨機子網域、不限流量、瀏覽器可能顯示提示頁 | 臨時測試、受限環境、免註冊快速分享 |
| **ngrok** | 需安裝 CLI | 需註冊取得 authtoken | HTTP(S)、TCP、TLS | 流量與同時連線受限、免費版有靜態網域額度限制 | 日常固定 Webhook 除錯與完整 Web Inspector |
| **Cloudflare Tunnel (`cloudflared`)** | 需安裝 `cloudflared` | 正式使用需綁定 Cloudflare 網域（quick tunnel 免帳號） | HTTP(S)、TCP、SSH、RDP 等 | 穩定度高，正式隧道需自有網域與 Cloudflare 帳號 | 長期對外服務、需要 Zero Trust／WAF 保護 |
| **Tailscale Funnel / 自建 VPS (`ssh -R`)** | 需安裝 Tailscale 或準備自有 VPS | 需 Tailscale 帳號或 VPS 權限 | HTTP(S)（Funnel）/ 任意 TCP（VPS） | 取決於 Tailscale 方案或 VPS 頻寬／費用 | 私有團隊互連、完全掌控流量終止點 |

---

## 二、快速上手（常用指令速查）

核心指令結構：

```sh
ssh -p 443 -R0:localhost:<local_port> [-L 4300:localhost:4300] [<flags>@]a.pinggy.io [<options>]
```

| 參數 | 說明 |
| --- | --- |
| `-p 443` | 連線至 Pinggy 的 `443` port，降低被公司或公用 Wi-Fi 防火牆阻擋的機率 |
| `-R0:localhost:<port>` | 建立反向轉發；`0` 代表由 Pinggy 自動分配公開網址／port |
| `-L4300:localhost:4300` | 轉發本機 `4300` port 以開啟內建 Web Debugger 介面 |
| `-o ServerAliveInterval=30` | 每 30 秒送出 keep-alive，降低閒置斷線機率 |
| `-t` / `-T` | 強制配置互動式 TUI（`-t`，加遠端參數時保留 QR／狀態畫面）或停用 TUI（`-T`，適合腳本） |
| `a.pinggy.io` / `free.pinggy.io` | Pinggy 公開伺服器位址（範例以 `a.pinggy.io` 為主，亦可改用 `free.pinggy.io`） |

### 常用範例

```sh
# 1. 基本 HTTP/HTTPS 隧道（暴露本機 3000 port）
ssh -p 443 -R0:localhost:3000 a.pinggy.io

# 2. 啟用 Web Debugger + 印出 QR Code（瀏覽器開啟 http://localhost:4300 檢視與重放請求）
ssh -p 443 -R0:localhost:3000 -L4300:localhost:4300 qr@a.pinggy.io

# 3. 加上 Keep-Alive 防止閒置斷線
ssh -p 443 -o ServerAliveInterval=30 -R0:localhost:3000 a.pinggy.io

# 4. 強制開啟互動 TUI（搭配後方遠端參數時常用）
ssh -p 443 -t -R0:localhost:3000 a.pinggy.io x:https

# 5. 非互動模式（適合背景執行、自動化腳本或 CI 測試）
ssh -p 443 -T -R0:localhost:3000 a.pinggy.io

# 6. TCP 隧道（範例：臨時暴露本機 SSH 22 port，使用完畢請立即關閉）
ssh -p 443 -R0:localhost:22 tcp@a.pinggy.io

# 7. TLS 端對端加密隧道（Pinggy 伺服器無法解密內容）
ssh -p 443 -R0:localhost:443 tls@a.pinggy.io

# 8. UDP 隧道（原生 OpenSSH 不支援 UDP 轉發，需透過 Pinggy CLI 或 Docker）
docker run -it pinggy/pinggy -p 443 -R0:localhost:8000 udp@a.pinggy.io
```

---

## 三、進階參數（存取控制、Header 修改與反向代理）

### Username 旗標（置於 `@a.pinggy.io` 前，可用 `+` 串接）

| 旗標 | 說明 | 範例 |
| --- | --- | --- |
| `http` | HTTP/HTTPS 隧道（預設值，可省略） | `http@a.pinggy.io` |
| `tcp` | 原始 TCP 隧道（資料庫、SSH 等） | `tcp@a.pinggy.io` |
| `tls` | TLS 端對端加密隧道（不經 edge 解密） | `tls@a.pinggy.io` |
| `tlstcp` | TLS-over-TCP 封裝隧道 | `tlstcp@a.pinggy.io` |
| `qr` | 在終端機顯示公開網址的 QR Code | `qr@a.pinggy.io` |
| `noqr` | 關閉 QR Code 顯示 | `noqr@a.pinggy.io` |
| `<TOKEN>` | 使用 Pinggy Pro 帳號 Token 啟用固定子網域／自訂網域 | `<TOKEN>@a.pinggy.io` |
| `<TOKEN>+force` | 強制踢掉使用同一個 Token 的舊隧道並接管連線 | `<TOKEN>+force@a.pinggy.io` |

### SSH 遠端參數（接在 host 後以空白分隔，保留互動介面時加 `-t`）

| 參數 | 說明 | 範例 |
| --- | --- | --- |
| `b:<user>:<pass>` | 啟用 HTTP Basic Auth（可重複指定多組帳密） | `b:demo:pass123` |
| `k:<token>` | 啟用 Bearer Token／Key 驗證 | `k:<TOKEN>` |
| `w:<IP/CIDR>` | IP 白名單，只允許特定 IP 或網段存取 | `w:203.0.113.0/24` |
| `x:https` | 強制將 HTTP 請求重導向至 HTTPS | `x:https` |
| `x:localServerTls` | 轉發至本機使用 HTTPS/TLS 的服務 | `x:localServerTls` |
| `a:<Header>:<Value>` | 新增請求 Header（不覆蓋既有同名 Header） | `a:X-Env:preview` |
| `u:<Header>:<Value>` | 覆寫請求 Header（常用於解決 Vite/Webpack `Invalid Host header`） | `u:Host:localhost:5173` |
| `r:<Header>` | 移除指定的請求 Header | `r:X-Custom-Debug` |
| `x:xff` | 附加 `X-Forwarded-For` Header | `x:xff` |
| `x:noreverseproxy` | 停用 Pinggy 預設注入的反向代理 Header | `x:noreverseproxy` |
| `x:passpreflight` | 放行 CORS preflight（`OPTIONS`）請求 | `x:passpreflight` |

### 實戰組合範例

```sh
# 前端開發預覽（Vite）：加 Basic Auth、強制 HTTPS、覆寫 Host 避免 Invalid Host header
ssh -p 443 -t -o ServerAliveInterval=30 -R0:localhost:5173 a.pinggy.io \
  b:demo:pass123 x:https u:Host:localhost:5173

# 內部測試 API：只允許公司出口 IP 網段存取，並開啟本機 Web Debugger
ssh -p 443 -t -R0:localhost:8080 -L4300:localhost:4300 a.pinggy.io \
  w:203.0.113.0/24 x:https x:passpreflight
```

---

## 四、免費版 vs Pro 版差異與安全注意事項

| 項目 | Free 免費版 | Pro 付費版 |
| --- | --- | --- |
| 隧道逾時 | **60 分鐘**後自動關閉 | 無時間限制 |
| 網址與網域 | 隨機子網域（重連即變更） | 固定子網域、自訂網域（自動 Let's Encrypt TLS） |
| 流量 | 不限流量 | 不限流量 |
| TCP / UDP port | 隨機分配 | 支援固定 port |
| 瀏覽器提示頁 | 可能顯示訪客提示頁面 | 無提示頁面 |

> [!WARNING]
> - 暴露任何敏感或開發中服務前，務必加上 `b:<user>:<pass>`、`k:<token>` 或 `w:<IP/CIDR>` 限制存取，並在測試結束後立即按 `Ctrl-C` 關閉隧道。
> - 切勿將真實的 Pinggy Token 或帳密提交到 git（範例一律使用佔位符如 `<TOKEN>`）。

> [!TIP]
> - 即使走 port `443`，具備 DPI（深度封包檢測）的企業防火牆仍可能識別並攔截其中的 SSH 協定流量。
> - 本 repo 管理的離線主機（`is_offline: true`）無對外網路，不適用 Pinggy；需要內網轉發時請使用內網反向代理或 SSH 跳板。

---

## 五、參考連結

- [Pinggy 官方網站](https://pinggy.io/)
- [Pinggy 官方文件](https://pinggy.io/docs/)
