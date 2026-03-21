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

    0: // --- 初始化狀態 (INIT / 啟動層級) ---
        // 1. 資料庫層級初始化 (僅在資料庫全空或損毀時執行，模擬 RETAIN 功能)
        IF arrRecipeList[1].sRecipeName = '' AND arrRecipeList[2].sRecipeName = '' THEN
            arrRecipeList[1].sRecipeName := 'Default_Apple';
            arrRecipeList[1].壓力值 := 100;
            arrRecipeList[2].sRecipeName := 'Default_Orange';
            arrRecipeList[2].壓力值 := 80;
            o_sStatus := 'Database Recovered.';
        END_IF;

        // 2. 運行參數安全初始化 (每次開機必執行)
        stCurrentRecipe.sRecipeName := 'NONE'; 
        stCurrentRecipe.壓力值 := 0;
        stCurrentRecipe.溫度值 := 0;
        stCurrentRecipe.時間值 := 0;
        
        nLastSelectedIdx := 0;
        i_nSelectedIdx := 0;
        bDataChanged := FALSE;
        o_bError := FALSE;
        o_sStatus := 'System Initialized - Safe Mode Ready.';
        
        systemInit := TRUE;
        nState := 1; // 進入待機

    1: // --- 待機狀態 (IDLE) ---
        IF fbStartSearchTrig.Q THEN
            o_bError := FALSE; 
            nState := 10; 
        ELSIF i_nSelectedIdx <> nLastSelectedIdx AND i_nSelectedIdx > 0 THEN
            nTargetRecipeIndex := arrFoundIndices[i_nSelectedIdx]; 
            nState := 20; 
        ELSIF fbSaveRecipeTrig.Q OR fbDeleteRecipeTrig.Q THEN
            nTargetRecipeIndex := arrFoundIndices[nLastSelectedIdx];
            nState := 30; 
        ELSIF fbAddRecipeTrig.Q THEN
            nState := 30; 
        END_IF;

    10: // --- 搜尋狀態 (SEARCH) ---
        o_nMatchCount := 0;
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
                        ELSE EXIT; END_IF;
                    END_IF;	
                END_IF;
            END_FOR;
        END_IF;
        
        o_bError := (o_nMatchCount = 0);
        o_sStatus := 'Search Processed.';
        nState := 50;

    20: // --- 讀取狀態 (LOAD) ---
        IF nTargetRecipeIndex >= 1 AND nTargetRecipeIndex <= 100 THEN
            stCurrentRecipe := arrRecipeList[nTargetRecipeIndex];
            nLastSelectedIdx := i_nSelectedIdx;
            o_sStatus := 'Load Successful.';
            nState := 40; 
        ELSE
            o_bError := TRUE;
            nState := 50;
        END_IF;

    30: // --- 資料操作 (SAVE/ADD/DELETE) ---
        IF fbSaveRecipeTrig.Q AND nTargetRecipeIndex > 0 THEN
            arrRecipeList[nTargetRecipeIndex] := stCurrentRecipe;
            o_sStatus := 'Recipe Updated!';
        ELSIF fbAddRecipeTrig.Q THEN
            nTargetRecipeIndex := 0;
            FOR Index := 1 TO 100 DO
                IF arrRecipeList[Index].sRecipeName = '' THEN
                    nTargetRecipeIndex := Index; EXIT;
                END_IF;
            END_FOR;
            IF nTargetRecipeIndex > 0 THEN
                arrRecipeList[nTargetRecipeIndex] := stCurrentRecipe;
                o_sStatus := 'New Recipe Added!';
            ELSE
                o_sStatus := 'DB Full!';
                o_bError := TRUE;
            END_IF;
        ELSIF fbDeleteRecipeTrig.Q AND nTargetRecipeIndex > 0 THEN
            arrRecipeList[nTargetRecipeIndex].sRecipeName := '';
            o_sStatus := 'Recipe Deleted!';
        ELSE
            o_bError := TRUE;
        END_IF;
        nState := 50;

    40: // --- 比對狀態 (COMPARE) ---
        IF nTargetRecipeIndex > 0 THEN
            bDataChanged := (stCurrentRecipe.壓力值 <> arrRecipeList[nTargetRecipeIndex].壓力值);
        END_IF;
        nState := 50;

    50: // --- 顯示訊息與結束 (REPORT) ---
        IF o_bError THEN o_sStatus := 'Operation Error!'; END_IF;
        nState := 1; 

END_CASE;
