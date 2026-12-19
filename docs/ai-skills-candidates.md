# AI Skills 候選評估清單

記錄待評估、未來可能納入 [`.chezmoidata.yaml`](../.chezmoidata.yaml) 安裝清單的 AI Agent Skills / 工具（所有 GitHub 連結已查核補齊）。

> 註：目前清單中 **#1 Superpowers** 已安裝於 `.chezmoidata.yaml` 的 `antigravity.plugins`。

---

## 候選總表

| # | 名稱與 GitHub 連結 | 目前狀態 | 與現有工具重疊／定位 | 簡介 |
|---:|---|---|---|---|
| 1 | [Superpowers](https://github.com/obra/superpowers) | ✅ 已安裝 | `.chezmoidata.yaml` → `antigravity.plugins` | 為 AI 編程助手建立先設計、拆解任務與測試驅動（TDD）的完整工程開發規範。 |
| 2 | [Graphify](https://github.com/Graphify-Labs/graphify) | ⏳ 待評估 | 與 **CodeGraph** (`@colbymchenry/codegraph`) 重疊；差異在於 Graphify 涵蓋非程式碼文件與知識圖譜報告，評估時可比較互補性或取捨。 | 將程式碼庫與文件（含 SQL schema、config、PDF）轉換為結構化知識圖譜，強化 AI 編程工具對架構的理解。 |
| 3 | [Caveman](https://github.com/JuliusBrussee/caveman) | ⏳ 待評估 | 與 **Ponytail** 在「精簡回覆」上有部分重疊，需測試並存時是否衝突。 | 砍掉 AI 回覆中的客套話與贅字以極致節省 Token（含 Skill + local proxy），同時保留完整技術細節。 |
| 4 | [Agent-Reach](https://github.com/Panniantong/Agent-Reach) | ⏳ 待評估 | 獨立能力（無付費 API 外部社群／影音讀取） | 無需付費 API，透過單一 CLI 讓 Agent 讀取並搜尋各大社群與影音平台（Twitter/X、Reddit、YouTube、GitHub、Bilibili、小紅書等）。 |
| 5 | [OpenMontage](https://github.com/OpenMontageInc/OpenMontage) | ⏳ 待評估 | 獨立能力（自動化影片製作） | 輸入提示詞即可自動完成調研、腳本、配音、字幕與剪輯的開源影片生成系統。 |
| 6 | [Diagram Design](https://github.com/cathrynlavery/diagram-design) | ⏳ 待評估 | 與 **Archify** (`tt-a1i/archify`) 重疊；Archify 強於架構／流程圖與導覽影片，Diagram Design 強於多類型靜態設計圖表。 | 讓 AI 生成具備編輯級設計質感的 54 種專業圖表（HTML + SVG），並支援匯入主流繪圖工具。 |
| 7 | [Humanizer](https://github.com/blader/humanizer)<br>（繁中版參考：[Humanizer-zh-TW](https://github.com/kevintsai1202/Humanizer-zh-TW)） | ⏳ 待評估 | 獨立能力（去 AI 寫作痕跡） | 檢查並改寫 26 種常見 AI 寫作痕跡，讓英文文章更像真人撰寫。 |
| 8 | [CLI-Anything](https://github.com/HKUDS/CLI-Anything) | ⏳ 待評估 | 獨立能力（桌面軟體 CLI 化） | 將各類桌面軟體封裝成標準 CLI，讓 AI Agent 能直接透過命令列操作。 |
| 9 | [女媧 Skill](https://github.com/alchaincyf/nuwa-skill) | ⏳ 待評估 | 與 **#10 Distilly** 同屬人物思維蒸餾類（女媧偏公開名人調研）。 | 輸入任何名人姓名，自動調研並提煉其心智模型與決策邏輯成 AI 智囊。 |
| 10 | [Distilly](https://github.com/titanwings/distilly)<br>（原 Colleague Skill） | ⏳ 待評估 | 與 **#9 女媧 Skill** 同類（Distilly 偏個人／同事語料提煉）。 | 從聊天紀錄與文件提煉同事、伴侶或名人的思考與表達方式，轉為 Agent Skill。 |

---

## 評估檢核項目

納入安裝前建議依序確認：

- [ ] **安裝方式相容性**：是否支援 `npx skills`、`agy plugin` 或需額外 CLI / npm / pipx 套件安裝？
- [ ] **與現有工具是否衝突**：特別留意 Graphify ↔ CodeGraph、Caveman ↔ Ponytail、Diagram Design ↔ Archify 的職責切分與 prompt 干擾。
- [ ] **實際使用頻率**：是否屬日常高頻場景（避免載入過多低頻 skill 稀釋 context window）。
- [ ] **納入 `.chezmoidata.yaml` 的位置**：
  - Plugin 形式 → `antigravity.plugins`
  - Skill 形式 → `ai_tools.npx_skills`
  - 全域 CLI 套件 → `ai_tools.npm_globals` 或系統套件清單（`packages.darwin` / `packages.linux`）
