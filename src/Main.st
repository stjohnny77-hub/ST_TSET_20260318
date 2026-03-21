(*
 * @專案名稱: ST_TSET_20260322
 * @程式描述: 主程式邏輯 (Main Routine)
 * @作者: AI Assistant
 *)

PROGRAM Main
VAR
    (* 系統狀態與流程控制 *)
    systemInit : BOOL := FALSE; // 系統初始化完成標誌
    nState : INT := 0;          // 目前狀態 (0:INIT, 1:IDLE, 10:SEARCH, 20:LOAD, 30:OP, 40:COMPARE, 50:REPORT)
    o_sStatus : STRING(64);     // HMI 狀態顯示訊息
    o_bError : BOOL;            // 錯誤標誌
    
    (* 搜尋功能變數 *)
    i_bStartSearch : BOOL;      // 啟動搜尋按鈕 (HMI)
    i_sKeyword : STRING(32);    // 搜尋關鍵字 (HMI)
    o_nMatchCount : INT;        // 搜尋匹配數量
    arrFoundIndices : ARRAY[1..50] OF INT; // 存放匹配到的原始索引
    arrSearchResultNames : ARRAY[1..50] OF STRING(32); // 存放匹配到的名稱 (供下拉選單)
    
    (* 配方資料庫與暫存 *)
    arrRecipeList : ARRAY[1..100] OF ST_Recipe; // 配方資料庫 (100 筆)
    stCurrentRecipe : ST_Recipe;                // 當前載入/編輯中的配方
    
    (* 選取與載入變數 *)
    i_nSelectedIdx : INT;       // 下拉選單選擇的序號 (1..50)
    nLastSelectedIdx : INT;     // 最後一次載入的原始索引
    nTargetRecipeIndex : INT;   // 暫存目標索引
    
    (* 操作按鈕 (HMI) *)
    i_bSaveRecipe : BOOL;       // 儲存/更新按鈕
    i_bAddRecipe : BOOL;        // 新增配方按鈕
    i_bDeleteRecipe : BOOL;     // 刪除配方按鈕
    bDataChanged : BOOL;        // 資料變更標誌
    
    (* 內部迴圈與運算變數 *)
    nClearIdx : INT;
    Index : INT;
    nKeyLen : INT;
    nNameLen : INT;
    nFindPos : INT;
    
    (* 觸發功能塊 *)
    fbStartSearchTrig : R_TRIG;
    fbSaveRecipeTrig : R_TRIG;
    fbAddRecipeTrig : R_TRIG;
    fbDeleteRecipeTrig : R_TRIG;
END_VAR

// 0. 更新功能塊觸發
fbStartSearchTrig(CLK := i_bStartSearch);
fbSaveRecipeTrig(CLK := i_bSaveRecipe);
fbAddRecipeTrig(CLK := i_bAddRecipe);
fbDeleteRecipeTrig(CLK := i_bDeleteRecipe);

// 1. 狀態機核心邏輯
CASE nState OF

    0: // --- 初始化狀態 (INIT) ---
        IF NOT systemInit THEN
            // 建立測試配方資料
            arrRecipeList[1].sRecipeName := 'Apple_Juice_v1';
            arrRecipeList[1].壓力值 := 120;
            arrRecipeList[2].sRecipeName := 'Orange_Soda';
            arrRecipeList[2].壓力值 := 150;
            arrRecipeList[100].sRecipeName := 'Emergency_Backup'; // 測試邊界
            arrRecipeList[100].壓力值 := 200;
            systemInit := TRUE;
        END_IF;
        nState := 1; // 進入待機

    1: // --- 待機狀態 (IDLE) ---
        IF fbStartSearchTrig.Q THEN
            nState := 10; // 進入搜尋
        ELSIF i_nSelectedIdx <> nLastSelectedIdx AND i_nSelectedIdx > 0 THEN
            nState := 20; // 進入讀取
        ELSIF fbSaveRecipeTrig.Q OR fbAddRecipeTrig.Q OR fbDeleteRecipeTrig.Q THEN
            nState := 30; // 進入資料操作
        END_IF;

    10: // --- 搜尋狀態 (SEARCH) ---
        o_nMatchCount := 0;
        o_bError := FALSE;
        FOR nClearIdx := 1 TO 50 DO
            arrFoundIndices[nClearIdx] := 0; 
            arrSearchResultNames[nClearIdx] := '';
        END_FOR;

        nKeyLen := LEN(i_sKeyword);
        IF nKeyLen > 0 THEN
            FOR Index := 1 TO 100 DO
                nNameLen := LEN(arrRecipeList[Index].sRecipeName);
                IF nNameLen > 0 THEN
                    INSTR(TRUE, i_sKeyword, arrRecipeList[Index].sRecipeName, 1, nFindPos);
                    IF nFindPos > 0 THEN
                        o_nMatchCount := o_nMatchCount + 1;
                        IF o_nMatchCount <= 50 THEN
                            arrFoundIndices[o_nMatchCount] := Index;
                            arrSearchResultNames[o_nMatchCount] := arrRecipeList[Index].sRecipeName;
                        ELSE
                            EXIT; 
                        END_IF;
                    END_IF;	
                END_IF;
            END_FOR;
        END_IF;
        
        IF o_nMatchCount = 0 THEN o_bError := TRUE; END_IF;
        nState := 50; // 進入顯示訊息

    20: // --- 讀取狀態 (LOAD) ---
        IF i_nSelectedIdx > 0 AND i_nSelectedIdx <= 50 THEN
            nTargetRecipeIndex := arrFoundIndices[i_nSelectedIdx];
            IF nTargetRecipeIndex >= 1 AND nTargetRecipeIndex <= 100 THEN
                stCurrentRecipe := arrRecipeList[nTargetRecipeIndex];
                nLastSelectedIdx := i_nSelectedIdx;
                nState := 40; // 載入後自動比對
            ELSE
                o_bError := TRUE;
                nState := 50;
            END_IF;
        ELSE
            nState := 1;
        END_IF;

    30: // --- 資料操作 (SAVE/ADD/DELETE) ---
        IF fbSaveRecipeTrig.Q THEN
            // 修改/更新現有配方
            nTargetRecipeIndex := arrFoundIndices[nLastSelectedIdx];
            IF nTargetRecipeIndex > 0 THEN
                arrRecipeList[nTargetRecipeIndex] := stCurrentRecipe;
                o_sStatus := 'Recipe Updated!';
            ELSE
                o_bError := TRUE;
            END_IF;
            
        ELSIF fbAddRecipeTrig.Q THEN
            // 新增配方：搜尋第一個空位
            nTargetRecipeIndex := 0;
            FOR Index := 1 TO 100 DO
                IF arrRecipeList[Index].sRecipeName = '' THEN
                    nTargetRecipeIndex := Index;
                    EXIT;
                END_IF;
            END_FOR;
            
            IF nTargetRecipeIndex > 0 THEN
                arrRecipeList[nTargetRecipeIndex] := stCurrentRecipe;
                o_sStatus := 'New Recipe Added!';
            ELSE
                o_sStatus := 'DB Full!';
                o_bError := TRUE;
            END_IF;
            
        ELSIF fbDeleteRecipeTrig.Q THEN
            // 刪除目前選中的配方
            nTargetRecipeIndex := arrFoundIndices[nLastSelectedIdx];
            IF nTargetRecipeIndex > 0 THEN
                arrRecipeList[nTargetRecipeIndex].sRecipeName := ''; // 清空名稱即視為刪除
                o_sStatus := 'Recipe Deleted!';
            ELSE
                o_bError := TRUE;
            END_IF;
        END_IF;
        nState := 50;

    40: // --- 比對狀態 (COMPARE) ---
        nTargetRecipeIndex := arrFoundIndices[nLastSelectedIdx];
        IF nTargetRecipeIndex > 0 THEN
            IF stCurrentRecipe.壓力值 <> arrRecipeList[nTargetRecipeIndex].壓力值 THEN
                bDataChanged := TRUE;
            ELSE
                bDataChanged := FALSE;
            END_IF;
        END_IF;
        nState := 50;

    50: // --- 顯示訊息與結束 (REPORT) ---
        IF o_bError THEN
            o_sStatus := 'Error Occurred!';
        ELSIF nState = 10 THEN
            o_sStatus := 'Search Done.';
        ELSIF nState = 20 OR nState = 40 THEN
            o_sStatus := 'Load Successful.';
        END_IF;
        nState := 1; // 回到待機

END_CASE;
