# AI Agent 日常開發實戰指引（Ponytail × Superpowers × Matt Skills）

這份指引整理你目前透過 `xProfile` 導入的三套核心工具（**Ponytail**、**Superpowers**、**Matt Pocock Skills**），搭配已常駐的 **CodeGraph**，對應你的三大主力場景：**Web 開發**、**SRE 工具優化**、**Logs 排查 Root Cause**。

---

## 一、三套工具的日常定位與分工

把三套工具當作「**煞車 × 輕量工具箱 × 重型自動駕駛**」，就不會彼此打架：

| 工具 | 核心角色 | 使用比例 | 一句話原則 |
|---|---|---:|---|
| **Ponytail** | **常駐煞車（控管程式碼肥大）** | 常駐 | 預設開 `full`，寫完或接手工具時砍掉多餘抽象、wrapper 與死碼。 |
| **Matt Skills** | **輕量單點戰術工具（快狠準）** | ~80% | 日常開發主力：隨叫隨用，不在 repo 留一堆暫存 spec/plan 檔。 |
| **Superpowers** | **重型端到端流水線** | ~20% | 只用於**跨多模組、需完整規格與 subagent 自動跑完**的大型任務；15 分鐘內的小改動別開它。 |

### 重疊技能怎麼選？（防選擇障礙）

| 環節 | 輕量快跑（日常 80%） | 重型嚴謹（大型／高風險 20%） |
|---|---|---|
| **對齊需求／設計** | `grill-me`（快速拷問，不落檔） | `/superpowers:brainstorming`（寫完整 spec + 審查） |
| **拆解與執行** | `to-tickets` → `implement` | `/superpowers:writing-plans` → `subagent-driven-development` |
| **找 Bug / Root Cause** | `triage` → `diagnosing-bugs` | `/superpowers:systematic-debugging`（嚴格證據驅動） |
| **TDD 寫測試** | `tdd`（單功能紅綠重構） | `/superpowers:test-driven-development`（嚴格刪掉先寫的實作碼） |
| **Code Review** | `/ponytail:ponytail-review`（抓過度設計＋品質）<br>`code-review`（對照標準與規格） | `/superpowers:requesting-code-review`（派獨立 Reviewer subagent） |

---

## 二、核心場景實戰工作流

### 場景 1：分析 Logs 找 Root Cause（事故排查／線上異常）
> **目標**：禁止 AI 看兩行 log 就「改改看試試」，強迫先驗證根因再做最小修復。

1. **先分流止血**：貼上錯誤 log、時間點與最近部署紀錄 → 叫 **`triage`**（釐清影響範圍、止血方案與檢查優先序）。
2. **追呼叫鏈**：有 `.codegraph/` 的 repo 會自動用 **CodeGraph** 從 log 裡的 function / error symbol 追完整 caller/callee。
3. **證據驅動追根因**：
   - 一般 Bug → **`diagnosing-bugs`**
   - 複雜狀態競爭／非同步／跨服務怪病 → **`/superpowers:systematic-debugging`**（硬規定：未找到實證確認根因前，禁止修改程式碼）。
4. **最小安全修復**：在 **Ponytail (`full`)** 下配 **`tdd`**（先寫出能重現該錯誤的失敗測試，再修共享根因，不順手重構無關程式碼）。
5. **換班／開新視窗交接**：排查太長要開新對話時 → 叫 **`handoff`**，把已確認事實、已排除假設與下一步線索存成乾淨交接檔。

---

### 場景 2：優化 SRE 工具（CLI、Shell/Python/Go 腳本、Makefile、Terraform / K8s）
> **目標**：擋住 AI 把 50 行實用腳本「優化」成 500 行沒人想維護的框架。

1. **接手老舊工具先全盤體檢**：跑 **`/ponytail:ponytail-audit`**
   - 直接列出排名報告：高負載／邊界會炸的地方、安全風險、缺測試的高風險路徑、以及**可直接刪除或合併的冗餘程式碼**。
2. **改寫或加功能前開 `/ponytail ultra`**：
   - `ultra` 會在動手前先質疑需求本身（「這個參數／套件真的需要嗎？用原生 stdlib 或系統指令一行能不能解？」）。
3. **腳本真的膨脹需要切模組時**：
   - 先叫 **`improve-codebase-architecture`** 或 **`codebase-design`** 切好深模組邊界，改完後必跑 **`/ponytail:ponytail-review`** 削掉多長出來的 wrapper。
4. **刻意留下的權宜限制**：
   - Ponytail 會在程式碼加上 `shortcut: <限制>, <何時升級>` 註解；事後隨時跑 **`/ponytail:ponytail-debt`** 就能列出完整技術債帳本。

---

### 場景 3：開發 Web 專案（API、資料模型、前端 UI）

- **中小型功能（1–4 檔案、半天內）→ Matt 輕量流**
  1. **`grill-me`**（若已有現成文件／PRD 則改用 **`grill-with-docs`**）：讓 AI 連續拷問邊界條件、權限與錯誤狀態，5 分鐘對齊設計。
  2. 牽涉資料表／狀態機／複雜 TypeScript 型別 → 補 **`domain-modeling`**；要快速試做確認手感 → **`prototype`**。
  3. **`tdd`** + **`implement`**（寫前端 HTML/CSS/JS 時，`agy` 內建的 `modern-web-guidance` 會自動對齊最新原生 Web 標準）。
  4. 提交前跑 **`/ponytail:ponytail-review`**（砍掉沒必要的第三方套件與過度包裝元件）。

- **大型跨模組功能（跨前後端、DB Migration、多子系統）→ Superpowers 完整流**
  1. **`/superpowers:brainstorming`**（完整設計與取捨）
  2. **`/superpowers:writing-plans`**（拆成 bite-sized 任務）
  3. 選 **Subagent-Driven Development** 自動完成實作與雙階段審查
  4. 開 PR 前補一刀 **`/ponytail:ponytail-review`**，合併前依需要清理暫存規格檔，用 **`/superpowers:finishing-a-development-branch`** 收尾。

---

### 場景 4：接手陌生 Repo / 跨對話維護
1. **快速看懂陌生專案**：**`wayfinder`**（導覽架構）＋ **`research`**（查官方文件／API 事實存檔）＋ **CodeGraph**。
2. **修複雜 Git 衝突**：**`resolving-merge-conflicts`**。
3. **保護新專案品質與 Git 安全**：**`setup-pre-commit`**（掛格式化／型別檢查／測試 hook）、**`git-guardrails-claude-code`**（擋危險 git 指令）。

---

## 三、五秒鐘速查表（依當下念頭直接找）

### A. 動手前：需求、設計與探索
| 你現在心裡想的是… | 直接呼叫 | 備註 |
|---|---|---|
| 「幫我拷問這個想法有沒有盲點（不想寫長 spec）」 | `grill-me` | 互動單題提問，最快對齊 |
| 「照這份 PRD / 文件拷問我細節」 | `grill-with-docs` | 針對現有文件做壓力測試 |
| 「這是大型功能，需要完整設計規格＋分步計劃」 | `/superpowers:brainstorming` | 後接 `writing-plans` |
| 「我想把想法轉成正式 Spec 或拆成小票」 | `to-spec` / `to-tickets` | 不走全套 Superpowers 時用 |
| 「資料模型、專有名詞、狀態切不清楚」 | `domain-modeling` | 整理 domain 邊界與 glossary |
| 「模組介面怎麼切才好測、不會越改越亂」 | `codebase-design` | 設計 deep modules |
| 「先做個拋棄式原型看看邏輯／UI 順不順」 | `prototype` | 快速驗證，不追求完美 |
| 「剛進陌生 repo，先帶我認路」 | `wayfinder` | 搭配 CodeGraph 效果最好 |
| 「幫我查清楚某個套件／API 官方文件事實」 | `research` | 整理高可信度一手資料 |

### B. 開發中：寫程式、重構與瘦身
| 你現在心裡想的是… | 直接呼叫 | 備註 |
|---|---|---|
| 「幫我照規格寫測試驅動實作」 | `tdd` → `implement` | 日常主力組合 |
| 「我要你幫我反駁不必要的需求，能一行絕不寫十行」 | `/ponytail ultra` | 優化 SRE 工具超好用 |
| 「先照我說的做就好，順便一句話告訴我有更小的做法」 | `/ponytail lite` | 趕時間但想保底 |
| 「暫時關掉極簡模式，回復正常」 | `/ponytail off` | 隨時用 `/ponytail` 恢復 |
| 「有 2 件以上完全獨立的事想同時跑」 | `/superpowers:dispatching-parallel-agents` | 平行 subagent 分工 |
| 「這個專案越長越亂，幫我找架構重構切入點」 | `improve-codebase-architecture` | 找深模組重整機會 |
| 「把測試裡一堆 `as` 型別斷言清掉」 | `migrate-to-shoehorn` | TypeScript 測試專用 |
| 「Git rebase / merge 衝突一團亂」 | `resolving-merge-conflicts` | 系統化逐檔解衝突 |

### C. 救火與查 Logs：事故排查與除錯
| 你現在心裡想的是… | 直接呼叫 | 備註 |
|---|---|---|
| 「線上爆錯／噴一堆 log，先幫我分流止血」 | `triage` | 事故第一時間用 |
| 「這個 bug 或效能變慢一直找不到原因」 | `diagnosing-bugs` | 輕量診斷迴圈 |
| 「怪病很難追，禁止猜測，一定要先拿出根因證據」 | `/superpowers:systematic-debugging` | 4 階段嚴格根因驗證 |
| 「改好了，但在宣稱完成前幫我拿真實測試證據確認」 | `/superpowers:verification-before-completion` | 禁止口頭宣稱通過 |

### D. 審查、健檢與收尾
| 你現在心裡想的是… | 直接呼叫 | 備註 |
|---|---|---|
| 「剛改完 diff，檢查有沒有過度設計、安全漏洞或冗餘」 | `/ponytail:ponytail-review` | 提交／開 PR 前必跑 |
| 「幫我整個 repo 大健檢：哪裡會炸、哪些能直接刪」 | `/ponytail:ponytail-audit` | 接手老專案／SRE 工具用 |
| 「對照程式碼規範＋原始需求雙軸審查這個分支」 | `code-review` | 平行跑 Standards + Spec 審查 |
| 「幫我收割程式碼裡所有 `shortcut:` 技術債註解」 | `/ponytail:ponytail-debt` | 產出技術債帳本 |
| 「派獨立 Senior Reviewer 幫整個分支把關」 | `/superpowers:requesting-code-review` | 合併前最後守門 |
| 「收到別人的 PR review 意見，幫我理性評估哪些該改」 | `/superpowers:receiving-code-review` | 避免盲從錯誤 review 建議 |
| 「全部做完了，幫我決定 merge / PR / 清理分支」 | `/superpowers:finishing-a-development-branch` | 分支收尾 |
| 「想看 Ponytail 幫我省了多少 code / 時間的基準」 | `/ponytail:ponytail-gain` / `/ponytail:ponytail-help` | 檢視參考卡 |

### E. 對話管理、新專案設定與學習
| 你現在心裡想的是… | 直接呼叫 | 備註 |
|---|---|---|
| 「這輪對話太長了，幫我寫交接檔開新視窗接續」 | `handoff` | 存到系統 `$TMPDIR` |
| 「想把這個專案加上 Prettier / 型別 / 測試 pre-commit」 | `setup-pre-commit` | Husky + lint-staged |
| 「幫我加 Git 防呆（擋 push / reset --hard / branch -D）」 | `git-guardrails-claude-code` | Claude Code hooks |
| 「想找有沒有現成社群 skill 可以裝」 | `find-skills` | `vercel-labs/skills` |
| 「我想自己寫一個新 skill」 | `writing-great-skills` 或 `/superpowers:writing-skills` | Skill 設計與驗證 |
| 「幫我講解這段概念／幫我出練習題」 | `teach` / `scaffold-exercises` | 學習與內訓用 |

---

## 四、五條日常避坑原則

1. **小改動別啟動 Superpowers 全家桶**：改 1–2 個檔就直接 `grill-me`（或直接做）＋ `/ponytail:ponytail-review`，省下 80% 時間與 token。
2. **查 Logs 永遠先 `triage` / `systematic-debugging`，絕不直接要求「幫我修掉」**：沒抓到根因就修，最容易把表徵壓下去卻留下更大的坑。
3. **每次大改或 subagent 跑完，最後補一刀 `/ponytail:ponytail-review`**：Superpowers 偏向完整與嚴謹，Ponytail 負責把多出來的樣板與防禦性過度抽象削回精簡，兩者一收一放最互補。
4. **一個對話只做一件事，變長就 `handoff`**：切換主題（例如從查 log 切去改另一個功能）時直接用 `handoff` 開新視窗，比硬撐在同一串對話準確率高很多。
5. **把重複發生的錯誤變成測試或 Lint，而不是加更多自然語言規則**：這正好對應 `docs/audit-agent-docs.md` 與 `docs/agent-architecture-playbook.md` 的共同核心原則。
