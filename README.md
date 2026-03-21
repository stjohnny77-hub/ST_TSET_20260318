# ST_TSET_20260318 專案

這是一個基於三菱 FX5U PLC 的 Structured Text (ST) 開發專案。

## 目錄結構
- **.cursorrules**: AI 助手行為與編程規範定義。
- **src/**: 存放所有的 ST 原始碼。
  - `Main.st`: 主程式邏輯。
  - `FB/`: 自定義功能塊。
  - `FUN/`: 自定義函式。
- **tags/**: 變數與標籤定義。
  - `Global_Labels.csv`: 全域標籤 (建議由 GX Works3 導出)。
  - `UDT.st`: 使用者定義資料類型。
- **docs/**: 技術文件與協議說明 (由 NotebookLM MCP 讀取)。

## 編程規範
請參考 [`.cursorrules`](./.cursorrules) 以獲取詳細的編碼標準與語系規範。

## 版本資訊
- 建立日期：2026-03-22
- 平台：Mitsubishi FX5U