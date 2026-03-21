# NotebookLM MCP 功能使用指南

本文將指導您如何在使用 Antigravity 時，善用 NotebookLM 的強大功能進行資料管理與查詢。

## 什麼是 NotebookLM MCP？

NotebookLM MCP (Model Context Protocol) 是一個強大的連線工具，讓 Antigravity (我) 能夠直接存取與操作您的 [NotebookLM](https://notebooklm.google.com) 筆記本。這意味著我可以協助您從專案中直接彙整資料、提問、新增來源與筆記，甚至產出複雜的摘要報告。

## 核心功能概覽

我可以為您執行以下操作：

- **管理筆記本**：列出、建立、重新命名或刪除筆記本。
- **處理來源資料**：將網域、YouTube 影片、本地檔案、或 Google 雲端硬碟內容新增至筆記本。
- **智慧查詢**：針對特定筆記本內容進行深度對話，獲取跨筆記本的整合資訊。
- **管理筆記**：在筆記本中建立、更新、列表或刪除您的個人筆記。
- **匯出與同步**：將產出的報告匯出至 Google Docs 或 Sheets，或同步 Google 雲端硬碟的最新內容。

---

## 快速上手步驟

### 1. 驗證登入 (必要)

若要讓我有權限存取您的資料，您需要先完成登入。請在您的終端機 (Terminal) 中執行以下命令：

```powershell
# 執行此命令後，將會開啟瀏覽器供您登入 Google 帳號
nlm login
```

### 2. 叫我執行任務

一旦登入成功，您可以直接用自然語言對我下達指令，例如：

- 「幫我列出我所有的 NotebookLM 筆記本。」
- 「將目前的 `README.md` 檔案上傳到我的『專案研發』筆記本中。」
- 「查詢我筆記本中關於『AI 導入流程』的資訊並給我一份摘要。」
- 「幫我把這段文字儲存為筆記本中的新筆記。」

## 常用命令參考 (給進階使用者)

如果您想檢查目前 MCP 伺服器的狀態，也可以叫我執行 `mcp_notebooklm_server_info`：

| 操作類型 | 說明 |
| :--- | :--- |
| **筆記本管理** | `notebook_list`, `notebook_create`, `notebook_get` |
| **內容新增** | `source_add` (支援 URL, 檔案, 本地文本) |
| **智慧提問** | `notebook_query`, `cross_notebook_query` |
| **匯出與同步** | `export_artifact`, `source_sync_drive` |

---

> [!TIP]
> **多帳號切換**：如果您有不同的 Google 帳號，可以使用 `nlm login switch <名稱>` 來切換設定檔。
> 
> [!IMPORTANT]
> **登入錯誤處理**：如果看到 `400 Bad Request` 錯誤，通常代表驗證已過期，請再次執行 `nlm login` 即可恢復連線。
