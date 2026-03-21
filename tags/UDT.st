TYPE ST_Recipe :
STRUCT
    sRecipeName : STRING(32); // 配方名稱
    壓力值 : INT;             // 壓力設定值 (對應 Main.st 中的比對邏輯)
    溫度值 : INT;             // 溫度設定值 (範例)
    時間值 : INT;             // 時間設定值 (範例)
END_STRUCT
END_TYPE
