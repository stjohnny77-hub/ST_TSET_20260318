(*
 * @專案名稱: ST_TSET_20260322
 * @程式描述: 主程式邏輯 (Main Routine)
 * @作者: AI Assistant
 *)

PROGRAM Main
VAR
    (* 系統狀態 *)
    systemInit : BOOL := FALSE; // 系統初始化完成標誌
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
    
    (* 儲存與監控 *)
    i_bSaveRecipe : BOOL;       // 儲存按鈕 (HMI)
    bDataChanged : BOOL;        // 資料變更標誌 (用於提醒儲存)
    
    (* 內部迴圈與運算變數 *)
    nClearIdx : INT;
    Index : INT;
    nKeyLen : INT;
    nNameLen : INT;
    nFindPos : INT;
    
    (* 觸發功能塊 *)
    fbStartSearchTrig : R_TRIG;
    fbSaveRecipeTrig : R_TRIG;
END_VAR

// 系統初始化邏輯
IF NOT systemInit THEN
    // 建立測試配方資料
    arrRecipeList[1].sRecipeName := 'Apple_Juice_v1';
    arrRecipeList[1].壓力值 := 120;
    arrRecipeList[2].sRecipeName := 'Orange_Soda';
    arrRecipeList[2].壓力值 := 150;
    arrRecipeList[3].sRecipeName := 'Banana_Milk';
    arrRecipeList[3].壓力值 := 80;
    
    systemInit := TRUE;
END_IF;

// 0. 更新功能塊
fbStartSearchTrig(CLK := i_bStartSearch);
fbSaveRecipeTrig(CLK := i_bSaveRecipe);

// 1. 使用上升緣觸發，確保按下按鈕只執行一次搜尋
IF fbStartSearchTrig.Q THEN
	// 2. 初始化搜尋結果
	o_nMatchCount := 0;
	o_bError := FALSE;
	o_sStatus := 'Searching...';
	
	FOR nClearIdx := 1 TO 50 DO
    	arrFoundIndices[nClearIdx] := 0; (* 清空上次結果 *)
		arrSearchResultNames[nClearIdx] := '';
	END_FOR;

	(* 檢查關鍵字是否為空，避免非法搜尋 *)
	nKeyLen:=LEN( i_sKeyword);
	IF nKeyLen > 0 THEN
    	// 4. 開始在 100 筆 Recipe 中搜尋
    	FOR Index := 1 TO 100 DO (* 假設原始資料有 100 筆 *)
        
      	 	// 檢查該筆 Recipe 名稱長度，避免無效比對
       	 	nNameLen:=LEN( arrRecipeList[Index].sRecipeName);
       		 IF nNameLen > 0 THEN
           		 // 執行模糊搜尋
            	INSTR(TRUE, i_sKeyword, arrRecipeList[Index].sRecipeName, 1, nFindPos);
            
            	// 5. 若找到關鍵字
            	IF nFindPos > 0 THEN
                	o_nMatchCount := o_nMatchCount + 1;
                
                	// 僅存入前 50 筆結果
                	IF o_nMatchCount <= 50 THEN
                   		arrFoundIndices[o_nMatchCount] := Index;
						// 同步搬移名稱給下拉選單使用
						arrSearchResultNames[o_nMatchCount] := arrRecipeList[Index].sRecipeName;
					ELSE
                    EXIT; (* 已經找滿 50 筆，直接跳出 FOR 迴圈 *)
                	END_IF;
            	END_IF;	
        	END_IF;
        
		END_FOR;
	END_IF;	
	
	// 6. 搜尋結束後的狀態處理
	IF o_nMatchCount = 0 THEN
		o_bError := TRUE;
		o_sStatus := 'No matches found!';
		ELSE
		o_sStatus := 'Search completed.';
	END_IF;

END_IF;


// 假設 i_nSelectedIdx 是人機下拉選單回傳的序號 (1..50)
// nLastSelectedIdx 是用來偵測變化的內部變數 (INT)
IF i_nSelectedIdx <> nLastSelectedIdx AND i_nSelectedIdx > 0 THEN
    
    // 透過選單序號取得搜尋結果中的原始索引
    nTargetRecipeIndex := arrFoundIndices[i_nSelectedIdx];
    IF nTargetRecipeIndex >= 1 AND nTargetRecipeIndex <= 100 THEN//確認索引有效     
        // 觸發上升緣讀取配方到當前暫存區
        stCurrentRecipe := arrRecipeList[nTargetRecipeIndex];   
        // 紀錄最後一次選擇，避免重複執行
        nLastSelectedIdx := i_nSelectedIdx;    
        // 可選：發送成功訊息
        o_sStatus := 'Recipe Updated!';
	ELSE
	// 攔截載入動作，跳回原本的序號
	i_nSelectedIdx := nLastSelectedIdx;
	o_sStatus := 'Warning: Auto Mode Active!';
	END_IF;
END_IF;

// 在讀取後，如果作業員在人機上手動修改了某個值 (例如壓力值)
// 我們可以比對「當前值」與「原始資料庫中的值」是否一致
IF stCurrentRecipe.壓力值 <> arrRecipeList[nLastSelectedIdx].壓力值 THEN
    bDataChanged := TRUE; // 在人機上讓「儲存」按鈕閃爍，提醒存檔
	ELSE
    bDataChanged := FALSE;
END_IF;


// --- 儲存邏輯區 ---
// 假設 i_bSaveRecipe 是人機上的「儲存變數」按鈕
// nLastSelectedIdx 是你目前正在生產/編輯的那組 Recipe 編號

IF fbSaveRecipeTrig.Q THEN
    
    // 1. 安全檢查：確保索引在有效範圍內
    IF nLastSelectedIdx >= 1 AND nLastSelectedIdx <= 100 THEN
        
        // 2. 執行儲存：將當前畫面上的值寫回資料庫
        // 注意：這會覆蓋掉舊的配方資料
        arrRecipeList[nLastSelectedIdx] := stCurrentRecipe;
        
        // 3. 狀態回饋
        o_sStatus := 'Recipe Saved Successfully!';

		ELSE
        // 如果沒有選中任何配方就按儲存
        o_sStatus := 'Save Failed: No Recipe Selected!';
    END_IF;
    
    // 4. 手動復歸儲存位元 (若人機按鈕為保持型)
    i_bSaveRecipe := FALSE;
END_IF;
