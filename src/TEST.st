(*
 * @專案名稱: ST_TSET_20260322
 * @程式描述: 配方管理邏輯 (Recipe Management Logic) - 測試版本
 * @作者: Antigravity AI
 *)

PROGRAM TEST
VAR
    (* 系統狀態與流程控制 *)
    系統初始化完成 : BOOL := FALSE;
    運行狀態 : INT := 0;          // 0:初始化, 1:待機, 10:搜尋, 20:載入, 30:資料操作, 40:比對, 50:訊息回報
    HMI_狀態訊息 : STRING(64);
    發生錯誤標誌 : BOOL;
    
    (* 搜尋功能變數 *)
    啟動搜尋指令 : BOOL;          // HMI 觸發
    搜尋關鍵字 : STRING(32);      // HMI 輸入
    搜尋匹配數量 : INT;
    匹配索引陣列 : ARRAY[1..50] OF INT;
    搜尋結果名稱陣列 : ARRAY[1..50] OF STRING(32);
    
    (* 配方資料庫與暫存 *)
    配方資料庫 : ARRAY[1..100] OF ST_Recipe;
    現有編輯配方 : ST_Recipe;
    
    (* 選取與載入變數 *)
    HMI_選擇序號 : INT;           // 1..50
    上次載入索引 : INT;
    目標操作索引 : INT;
    
    (* 操作按鈕 (HMI) *)
    儲存配方指令 : BOOL;
    新增配方指令 : BOOL;
    刪除配方指令 : BOOL;
    資料已變更標誌 : BOOL;
    
    (* 內部運算變數 *)
    迴圈索引 : INT;
    清除索引 : INT;
    關鍵字長度 : INT;
    名稱長度 : INT;
    搜尋位置 : INT;
    
    (* 觸發功能塊 *)
    fb搜尋觸發 : R_TRIG;
    fb儲存觸發 : R_TRIG;
    fb新增觸發 : R_TRIG;
    fb刪除觸發 : R_TRIG;
END_VAR

// 0. 更新功能塊觸發
fb搜尋觸發(CLK := 啟動搜尋指令);
fb儲存觸發(CLK := 儲存配方指令);
fb新增觸發(CLK := 新增配方指令);
fb刪除觸發(CLK := 刪除配方指令);

// 1. 狀態機核心邏輯
CASE 運行狀態 OF

    0: // --- 初始化狀態 (INIT) ---
        // 模擬資料庫恢復
        IF 配方資料庫[1].sRecipeName = '' AND 配方資料庫[2].sRecipeName = '' THEN
            配方資料庫[1].sRecipeName := '蘋果配方_預設';
            配方資料庫[1].壓力值 := 100;
            配方資料庫[2].sRecipeName := '橘子配方_預設';
            配方資料庫[2].壓力值 := 80;
            HMI_狀態訊息 := '資料庫已恢復預設值';
        END_IF;

        // 運行參數初始化
        現有編輯配方.sRecipeName := '未選取'; 
        現有編輯配方.壓力值 := 0;
        現有編輯配方.溫度值 := 0;
        現有編輯配方.時間值 := 0;
        
        上次載入索引 := 0;
        HMI_選擇序號 := 0;
        資料已變更標誌 := FALSE;
        發生錯誤標誌 := FALSE;
        HMI_狀態訊息 := '系統初始化完成，進入安全模式';
        
        系統初始化完成 := TRUE;
        運行狀態 := 1; // 進入待機

    1: // --- 待機狀態 (IDLE) ---
        IF fb搜尋觸發.Q THEN
            發生錯誤標誌 := FALSE; 
            運行狀態 := 10; 
        ELSIF HMI_選擇序號 <> 上次載入索引 AND HMI_選擇序號 > 0 THEN
            目標操作索引 := 匹配索引陣列[HMI_選擇序號]; 
            運行狀態 := 20; 
        ELSIF fb儲存觸發.Q OR fb刪除觸發.Q THEN
            目標操作索引 := 匹配索引陣列[上次載入索引];
            運行狀態 := 30; 
        ELSIF fb新增觸發.Q THEN
            運行狀態 := 30; 
        END_IF;

    10: // --- 搜尋狀態 (SEARCH) ---
        搜尋匹配數量 := 0;
        FOR 清除索引 := 1 TO 50 DO
            匹配索引陣列[清除索引] := 0; 
            搜尋結果名稱陣列[清除索引] := '';
        END_FOR;

        關鍵字長度 := LEN(搜尋關鍵字);
        IF 關鍵字長度 > 0 THEN
            FOR 迴圈索引 := 1 TO 100 DO
                名稱長度 := LEN(配方資料庫[迴圈索引].sRecipeName);
                IF 名稱長度 > 0 THEN
                    INSTR(TRUE, 搜尋關鍵字, 配方資料庫[迴圈索引].sRecipeName, 1, 搜尋位置);
                    IF 搜尋位置 > 0 THEN
                        搜尋匹配數量 := 搜尋匹配數量 + 1;
                        IF 搜尋匹配數量 <= 50 THEN
                            匹配索引陣列[搜尋匹配數量] := 迴圈索引;
                            搜尋結果名稱陣列[搜尋匹配數量] := 配方資料庫[迴圈索引].sRecipeName;
                        ELSE EXIT; END_IF;
                    END_IF;	
                END_IF;
            END_FOR;
        END_IF;
        
        發生錯誤標誌 := (搜尋匹配數量 = 0);
        HMI_狀態訊息 := '搜尋完成';
        運行狀態 := 50;

    20: // --- 讀取狀態 (LOAD) ---
        IF 目標操作索引 >= 1 AND 目標操作索引 <= 100 THEN
            現有編輯配方 := 配方資料庫[目標操作索引];
            上次載入索引 := HMI_選擇序號;
            HMI_狀態訊息 := '配方讀取成功';
            運行狀態 := 40; 
        ELSE
            發生錯誤標誌 := TRUE;
            運行狀態 := 50;
        END_IF;

    30: // --- 資料操作 (SAVE/ADD/DELETE) ---
        IF fb儲存觸發.Q AND 目標操作索引 > 0 THEN
            配方資料庫[目標操作索引] := 現有編輯配方;
            HMI_狀態訊息 := '配方儲存成功';
        ELSIF fb新增觸發.Q THEN
            目標操作索引 := 0;
            FOR 迴圈索引 := 1 TO 100 DO
                IF 配方資料庫[迴圈索引].sRecipeName = '' THEN
                    目標操作索引 := 迴圈索引; EXIT;
                END_IF;
            END_FOR;
            IF 目標操作索引 > 0 THEN
                配方資料庫[目標操作索引] := 現有編輯配方;
                HMI_狀態訊息 := '新配方已新增';
            ELSE
                HMI_狀態訊息 := '資料庫已滿';
                發生錯誤標誌 := TRUE;
            END_IF;
        ELSIF fb刪除觸發.Q AND 目標操作索引 > 0 THEN
            配方資料庫[目標操作索引].sRecipeName := '';
            HMI_狀態訊息 := '配方已刪除';
        ELSE
            發生錯誤標誌 := TRUE;
        END_IF;
        運行狀態 := 50;

    40: // --- 比對狀態 (COMPARE) ---
        IF 目標操作索引 > 0 THEN
            資料已變更標誌 := (現有編輯配方.壓力值 <> 配方資料庫[目標操作索引].壓力值);
        END_IF;
        運行狀態 := 50;

    50: // --- 顯示訊息與結束 (REPORT) ---
        IF 發生錯誤標誌 THEN HMI_狀態訊息 := '操作失敗，請檢查設定'; END_IF;
        運行狀態 := 1; 

END_CASE;
