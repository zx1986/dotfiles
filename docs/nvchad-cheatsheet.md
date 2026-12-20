# NvChad v2.5 常用快捷鍵速查表（Cheat Sheet）

這份速查表整理 `xProfile` 預設配置的 **NvChad v2.5** 與自訂外掛（`flash.nvim`、`vim-easy-align`、`conform.nvim`、`mason.nvim`、`nvim-treesitter`）常用按鍵，所有按鍵皆對照本機 NvChad v2.5 與 `dot_config/nvim/` 實際設定。

> [!IMPORTANT]
> 本設定的 Leader key 是 **`<Space>`（空白鍵）**（定義於 `~/.config/nvim/init.lua`），**不是 `,`**。
> 另外，NvChad starter 的 `lua/mappings.lua` 將 `;` 對應為 `:`，因此 `flash.nvim` 會略過 `;`，但會接管未被映射的 `,`。

---

## 一、基本約定與查詢內建 Cheat Sheet

| 快捷鍵 | 模式 | 說明 |
| --- | --- | --- |
| `<Space>` | — | **Leader key**（`<leader>`） |
| `;` | Normal | 進入指令模式（等同 `:`，來自 starter `lua/mappings.lua`） |
| `jk` | Insert | 退出 Insert 模式（等同 `<Esc>`） |
| `<Esc>` | Normal | 清除搜尋高亮（`:noh`） |
| `<C-s>` | Normal | 存檔（`:w`） |
| `<C-c>` | Normal | 複製整份檔案到系統剪貼簿（`:%y+`） |
| `<leader>n` | Normal | 切換絕對行號（`set nu!`） |
| `<leader>rn` | Normal | 切換相對行號（`dot_config/nvim/lua/options.lua` 預設開啟 `relativenumber = true`） |
| `<leader>ch` | Normal | 開關內建 `:NvCheatsheet` |
| `<leader>wK` | Normal | 顯示所有 WhichKey 快捷鍵 |
| `<leader>wk` | Normal | 查詢指定字首的 WhichKey 快捷鍵 |

---

## 二、Flash.nvim 快速移動

外掛定義於 `dot_config/nvim/lua/plugins/init.lua`，採用預設 `opts = {}`（啟用 `char` mode）。

| 快捷鍵 | 模式 | 說明 |
| --- | --- | --- |
| `s` | Normal / Visual / Operator | **Flash Jump**：輸入字元後依標籤跳轉到畫面任意位置 |
| `S` | Normal / Visual / Operator | **Flash Treesitter**：依 Treesitter 節點（函式、區塊、參數等）跳轉或選取 |
| `r` | Operator | **Remote Flash**：遠端執行操作（複製／刪除／修改），操作完游標留在原地 |
| `R` | Operator / Visual | **Treesitter Search**：跨範圍搜尋並選取 Treesitter 節點 |
| `<C-s>` | Command（`/`、`?` 搜尋時） | 切換是否顯示 Flash 跳轉標籤 |
| `f` / `F` / `t` / `T` / `,` | Normal / Visual / Operator | 增強版行內字元跳轉與反向重複（`;` 因已映射為 `:`，故不接管） |

### 實戰技巧

- **快速跳到畫面任意位置**：按 `s` → 輸入目標開頭 2 個字元 → 按螢幕上顯示的標籤字母。
- **選取／複製／刪除整個函式或區塊**：
  - `vS`：選取 Treesitter 節點
  - `yS`：複製整個節點（例如函式或 `if` 區塊）
  - `dS`：刪除整個節點
- **遠端操作不移位（不丟失目前游標位置）**：
  - `yr` → 輸入目標字元並按標籤 → 接 text object（如 `iw` 單字、`ip` 段落、`a"` 引號字串），即可遠端複製並回到原處。
  - 同理，`dr` 可遠端刪除、`cr` 可遠端修改。
- **搜尋模式結合標籤跳轉**：
  - 按 `/` 輸入關鍵字後，按 `<C-s>` 叫出 Flash 標籤，直接輸入標籤字母跳到該筆結果。

> [!TIP]
> 若你升級 Neovim 至 v0.13.0 後在按 `s` 或 `f`/`t`/`,` 時遇到 `search_match_lines: symbol not found`，請執行 `make update-nvim` 更新 `flash.nvim` 至支援 Neovim 0.13 `SearchState` 的版本。

---

## 三、Buffer、Tab 與視窗快速切換

在 NvChad 中，頂部狀態列（**Tabufline**）預設顯示的是 **Buffers（已開啟檔案）**，而不是 Vim 的 Tabpages；真正的 **Tabpage** 是獨立的工作區分頁，只在開啟多個 Tab 時顯示在 Tabufline 右側。

### Buffer 切換（最常用）

| 快捷鍵 | 模式 | 說明 |
| --- | --- | --- |
| `<Tab>` | Normal | 切換到下一個 Buffer |
| `<S-Tab>` | Normal | 切換到上一個 Buffer |
| `<leader>b` | Normal | 新增空白 Buffer（`:enew`） |
| `<leader>x` | Normal | 關閉目前 Buffer（不破壞視窗分割排版） |
| `<leader>fb` | Normal | 用 Telescope 模糊搜尋並切換 Buffer |
| `<C-^>` / `<C-6>` | Normal | 在目前與上一個 Buffer 間來回切換 |

### Tabpage 切換（獨立工作區）

| 快捷鍵 / 指令 | 說明 |
| --- | --- |
| `:tabnew` / `:tabe <file>` | 新增 Tab / 在新 Tab 開啟檔案 |
| `gt` | 切換到下一個 Tab |
| `{N}gt` | 直接跳到第 `N` 個 Tab（例：`2gt`） |
| `gT` | 切換到上一個 Tab |
| `:tabclose` | 關閉目前 Tab |
| `:tabonly` | 只保留目前 Tab，關閉其他 Tab |

### 視窗分割與移動（Window Splits）

| 快捷鍵 / 指令 | 模式 | 說明 |
| --- | --- | --- |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Normal | 往左／下／上／右切換分割視窗 |
| `:sp` / `<C-w>s` | Normal | 水平分割視窗 |
| `:vsp` / `<C-w>v` | Normal | 垂直分割視窗 |
| `<C-w>q` | Normal | 關閉目前分割視窗 |
| `<C-w>o` | Normal | 只保留目前分割視窗 |
| `<C-w>=` | Normal | 等分所有分割視窗大小 |

---

## 四、檔案樹（NvimTree）與模糊搜尋（Telescope）

### NvimTree 檔案樹

| 快捷鍵 | 說明 |
| --- | --- |
| `<C-n>` | 開關 NvimTree 側邊欄 |
| `<leader>e` | 聚焦到 NvimTree 視窗 |

進入 NvimTree 視窗後常用按鍵：

| 快捷鍵 | 說明 |
| --- | --- |
| `a` | 新增檔案或目錄（結尾加 `/` 為目錄） |
| `r` | 重新命名 |
| `d` | 刪除 |
| `x` / `c` / `p` | 剪下 / 複製 / 貼上 |
| `v` / `s` | 以垂直 / 水平分割開啟檔案 |
| `g?` | 查看 NvimTree 完整快捷鍵說明 |

### Telescope 模糊搜尋

| 快捷鍵 | 說明 |
| --- | --- |
| `<leader>ff` | 搜尋專案檔案 |
| `<leader>fa` | 搜尋全部檔案（包含隱藏檔與 `.gitignore` 忽略項目） |
| `<leader>fw` | 全專案文字搜尋（`live_grep`） |
| `<leader>fz` | 在目前 Buffer 內模糊搜尋 |
| `<leader>fo` | 搜尋最近開啟的檔案（`oldfiles`） |
| `<leader>fb` | 搜尋並切換已開啟的 Buffers |
| `<leader>gt` | 查看 Git 狀態（`git_status`） |
| `<leader>cm` | 瀏覽 Git commits |
| `<leader>fh` | 搜尋 Neovim 說明文件（`help_tags`） |
| `<leader>ma` | 搜尋 Marks |
| `<leader>th` | 切換 NvChad 主題 |

---

## 五、編輯、註解、格式化與對齊

| 快捷鍵 | 模式 | 說明 |
| --- | --- | --- |
| `<leader>/` | Normal / Visual | 切換註解（`gcc` / `gc`） |
| `<leader>fm` | Normal / Visual | 使用 `conform.nvim` 格式化檔案（支援 LSP fallback） |
| `ga` | Normal / Visual | 啟動 `vim-easy-align` 對齊工具 |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Insert | 在 Insert 模式下微調游標左／下／上／右 |
| `<C-b>` / `<C-e>` | Insert | 在 Insert 模式下跳到行首 / 行尾 |

### `vim-easy-align`（`ga`）對齊範例

- Visual 選取多行後：
  - `ga=`：依 `=` 對齊
  - `ga:`：依 `:` 對齊（適合 YAML／JSON）
  - `ga*|`：依所有 `|` 對齊（適合 Markdown 表格）
- Normal 模式不先選取：
  - `gaip=`：對齊目前整個段落的 `=`

---

## 六、LSP 與診斷

### NvChad `on_attach` 快捷鍵

| 快捷鍵 | 模式 | 說明 |
| --- | --- | --- |
| `gd` | Normal | 跳到定義（Go to definition） |
| `gD` | Normal | 跳到宣告（Go to declaration） |
| `<leader>D` | Normal | 跳到型別定義（Type definition） |
| `<leader>ra` | Normal | 變數重新命名（`NvRenamer`） |
| `<leader>ds` | Normal | 開啟診斷列表（Diagnostic loclist） |

### Neovim 0.11+ 內建 LSP／診斷快捷鍵

| 快捷鍵 | 模式 | 說明 |
| --- | --- | --- |
| `K` | Normal | 顯示 hover 文件 |
| `grr` | Normal | 列出所有參考（References） |
| `gra` | Normal / Visual | 執行 Code Action |
| `gri` | Normal | 跳到實作（Implementation） |
| `[d` / `]d` | Normal | 跳到上一個 / 下一個診斷訊息 |

---

## 七、內建終端機（NvChad Term）

| 快捷鍵 | 模式 | 說明 |
| --- | --- | --- |
| `<A-i>` | Normal / Terminal | 開關浮動終端機 |
| `<A-h>` | Normal / Terminal | 開關水平分割終端機 |
| `<A-v>` | Normal / Terminal | 開關垂直分割終端機 |
| `<leader>h` | Normal | 新增水平分割終端機 |
| `<leader>v` | Normal | 新增垂直分割終端機 |
| `<leader>pt` | Normal | 用 Telescope 選擇隱藏中的終端機 |
| `<C-x>` | Terminal | 退出終端機輸入模式，回到 Normal 模式 |

---

## 八、xProfile 維護與更新

| 指令 | 說明 |
| --- | --- |
| `make update` | 透過 `chezmoi apply` 同步 `dot_config/nvim/` 等設定檔至 `$HOME` |
| `make update-nvim` | 以 headless 模式執行 `Lazy! sync` 與 `MasonUpdate` 更新外掛與 registries |
| `:Lazy` | 開啟 Lazy.nvim 外掛管理介面 |
| `:Mason` | 開啟 Mason LSP／Formatter 管理介面 |
| `:checkhealth` | 檢查 Neovim 執行環境與外掛健康狀態 |
