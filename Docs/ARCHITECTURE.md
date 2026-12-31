# Architecture

本檔提供源碼反向路由、執行期入口、權威歸屬與部署身份；機制／API 細節由 [FEATURE_INDEX](FEATURE_INDEX.md) 定位，版本與驗收狀態見 [1.7_COMPAT](1.7_COMPAT.md)。

## 檔案職責

### 核心分類管線

| 檔案 | 職責 |
|---|---|
| [FoodClassifier.cs](../Source/FoodClassifier.cs) | 分類與偏好匹配入口，整合靜態分析、食材分析、FoodType 與兜底規則 |
| [FoodDefAnalyzer.cs](../Source/FoodDefAnalyzer.cs) | ThingDef 靜態分類分析與快取 |
| [FoodDefAnalysis.cs](../Source/FoodDefAnalysis.cs) | ThingDef 分析結果資料 |
| [FoodIngredientAnalyzer.cs](../Source/FoodIngredientAnalyzer.cs) | 食材層分析，掃描 CompIngredients |
| [FoodIngredientProfile.cs](../Source/FoodIngredientProfile.cs) | 食材掃描摘要 |
| [FoodClassificationNormalizer.cs](../Source/FoodClassificationNormalizer.cs) | 分類正規化與互斥衝突處理 |
| [FoodClassificationResult.cs](../Source/FoodClassificationResult.cs) | 最終分類結果與來源標記 |
| [FoodPreferenceMatch.cs](../Source/FoodPreferenceMatch.cs) | 偏好匹配結果與滿足程度 |
| [FoodCategoryExtension.cs](../Source/FoodCategoryExtension.cs) | ThingDef 分類 ModExtension |
| [FoodCategoryKeywordDef.cs](../Source/FoodCategoryKeywordDef.cs) | XML 關鍵字分類 Def |
| [FoodOverrideMapDef.cs](../Source/FoodOverrideMapDef.cs) | 精確覆寫 Def 與映射資料 |
| [FoodCategoryRegistry.cs](../Source/FoodCategoryRegistry.cs) | 分類註冊、有效分類、設定過濾與 Def 快取 |
| [FoodSpecialCaseRules.cs](../Source/FoodSpecialCaseRules.cs) | 食物特例判斷 |
| [PFP_Utility.cs](../Source/PFP_Utility.cs) | 通用除錯、字串與分類輔助 |

契約入口：[分類流程](Mechanisms/02_FoodClassification.md#分類流程)、[分類優先級](Integration/01_FoodOverrideWorkflow.md#分類優先級)、[分類擴充](Integration/02_FoodCategoryExtension.md)。

### Pawn 偏好、狀態與事件

| 檔案 | 職責 |
|---|---|
| [CompFoodPreference.cs](../Source/CompFoodPreference.cs) | Pawn 偏好初始化、抽選、偏好池、存檔與舊存檔相容 |
| [FoodPreferencePawnEligibility.cs](../Source/FoodPreferencePawnEligibility.cs) | Pawn 使用偏好系統的資格判定 |
| [FoodPreferenceSettingsSyncUtility.cs](../Source/FoodPreferenceSettingsSyncUtility.cs) | 設定變更時清除偏好池快取並同步 Pawn 偏好 |
| [GameComponent_PreferenceCategorySettings.cs](../Source/GameComponent_PreferenceCategorySettings.cs) | 讀檔時觸發設定與 Pawn 偏好同步 |
| [FoodPreferenceMessageUtility.cs](../Source/FoodPreferenceMessageUtility.cs) | 偏好設定通知入口 |
| [HediffComp_PickyEating.cs](../Source/HediffComp_PickyEating.cs) | 挑食 Hediff 計數、嚴重度、恢復與存檔遷移 |
| [PickyEatingUtility.cs](../Source/PickyEatingUtility.cs) | 挑食 Hediff 建立、取得與清理 |
| [PreferenceDeprivationUtility.cs](../Source/PreferenceDeprivationUtility.cs) | 偏好剝奪狀態管理、挑食通知與閾值判斷 |
| [PreferenceDeprivationMentalStateUtility.cs](../Source/PreferenceDeprivationMentalStateUtility.cs) | 剝奪精神狀態觸發 |
| [HediffComp_PreferenceDeprivation.cs](../Source/HediffComp_PreferenceDeprivation.cs) | 剝奪 Hediff 行為與顯示 |
| [IncidentWorker_PreferenceDeprivation.cs](../Source/IncidentWorker_PreferenceDeprivation.cs) | 偏好剝奪事件判斷與執行 |
| [ThoughtWorker_PreferenceDeprivation_NoRecentPreferred.cs](../Source/ThoughtWorker_PreferenceDeprivation_NoRecentPreferred.cs) | 長時間未吃偏好食物的 ThoughtWorker 判定 |
| [JobGiver_BingePreferredFood.cs](../Source/JobGiver_BingePreferredFood.cs) | 偏好暴食的進食目標選擇 |
| [PFP_MentalStateDefOf.cs](../Source/PFP_MentalStateDefOf.cs) | 精神狀態 Def 引用 |
| [InteractionWorker_FoodPreferenceShare.cs](../Source/InteractionWorker_FoodPreferenceShare.cs) | 食物偏好社交分享及選中權重 |

契約入口：[偏好核心](Mechanisms/01_FoodPreferenceCore.md)、[挑食狀態](Mechanisms/04_PickyEating.md#狀態資料)、[偏好剝奪](Mechanisms/05_PreferenceDeprivation.md)、[社交分享](Mechanisms/06_SocialPreferenceShare.md)、[分類開關](Phases/Phase01/DEVLOG.md#phase01-preference-category-settings)。

### UI、遊戲入口與設定

| 檔案 | 職責 |
|---|---|
| [UI/FoodPreferenceSelector.cs](../Source/UI/FoodPreferenceSelector.cs) | 偏好下拉選單與按鈕選擇器 |
| [UI/Dialog_FoodPreferenceCategories.cs](../Source/UI/Dialog_FoodPreferenceCategories.cs) | 偏好分類與食物列表對話框 |
| [UI/Dialog_UnclassifiedFoods.cs](../Source/UI/Dialog_UnclassifiedFoods.cs) | 未分類食物對話框 |
| [UI/PawnColumnWorker_FoodPreference.cs](../Source/UI/PawnColumnWorker_FoodPreference.cs) | Assign 欄位偏好圖示、提示、互動及排序 |
| [FoodPreferenceClassificationDisplay.cs](../Source/FoodPreferenceClassificationDisplay.cs) | 食物資訊面板分類顯示 |
| [FoodPreferenceTextures.cs](../Source/FoodPreferenceTextures.cs) | 偏好圖示紋理載入與快取 |
| [FoodPreferenceFoodListProvider.cs](../Source/FoodPreferenceFoodListProvider.cs) | 偏好食物列表及未分類食物收集與快取 |
| [Patch_FoodUtilityThoughtsFromIngesting.cs](../Source/Patch_FoodUtilityThoughtsFromIngesting.cs) | 進食心情 Harmony 入口 |
| [Patch_ThingIngested.cs](../Source/Patch_ThingIngested.cs) | 攝食事件通知偏好 Comp 與狀態處理邏輯 |
| [Patch_CharacterCardUtility.cs](../Source/Patch_CharacterCardUtility.cs) | 角色卡偏好圖示入口 |
| [Patch_FoodPreferenceFoodInfoDisplay.cs](../Source/Patch_FoodPreferenceFoodInfoDisplay.cs) | 食物資訊顯示入口 |
| [Patch_PlayLogEntry_Interaction_FoodPreference.cs](../Source/Patch_PlayLogEntry_Interaction_FoodPreference.cs) | 互動日誌偏好占位符替換 |
| [PersonalFoodPreferencesSettings.cs](../Source/PersonalFoodPreferencesSettings.cs) | ModSettings 參數、分類開關及序列化 |
| [PersonalFoodPreferencesMod.cs](../Source/PersonalFoodPreferencesMod.cs) | Mod 入口、設定視窗及 Harmony／相容補丁註冊 |
| [DebugActions_PersonalFoodPreferences.cs](../Source/DebugActions_PersonalFoodPreferences.cs) | 開發者除錯入口 |

契約入口：[進食心情](Mechanisms/03_IngestionMoodEffects.md#觸發流程)、[UI 與玩家控制](Mechanisms/07_UIAndPlayerControls.md)。

### 相容層

| 檔案 | 職責 |
|---|---|
| [Compatibility/EdBPrepareCarefullyIntegration.cs](../Source/Compatibility/EdBPrepareCarefullyIntegration.cs) | EdB Prepare Carefully 偏好面板整合 |
| [Compatibility/EdBFoodPreferenceStore.cs](../Source/Compatibility/EdBFoodPreferenceStore.cs) | EdB 自訂資料內的偏好值讀寫 |
| [Compatibility/CharacterEditorIntegration.cs](../Source/Compatibility/CharacterEditorIntegration.cs) | Character Editor 偏好選擇器整合 |
| [Compatibility/PawnEditorIntegration.cs](../Source/Compatibility/PawnEditorIntegration.cs) | Pawn Editor 偏好控制列與分類圖示整合 |
| [Compatibility/RimHUDIntegration.cs](../Source/Compatibility/RimHUDIntegration.cs) | RimHUD 偏好圖示注入 |
| [Compatibility/RimTalkIntegration.cs](../Source/Compatibility/RimTalkIntegration.cs) | RimTalk soft compatibility 註冊及 context 注入 |
| [Compatibility/RimTalkContextPatchUtility.cs](../Source/Compatibility/RimTalkContextPatchUtility.cs) | Context 反射、Pawn 收集與文字追加 |
| [Compatibility/RimTalkFoodPreferenceContext.cs](../Source/Compatibility/RimTalkFoodPreferenceContext.cs) | 讀取 Pawn Comp 並提供偏好 context |
| [Compat_HAR/RaceCompatibilityDefs.cs](../Source/Compat_HAR/RaceCompatibilityDefs.cs) | 種族精確覆寫與自動偵測 Def 資料結構 |
| [Compat_HAR/RaceCompatibilityRegistry.cs](../Source/Compat_HAR/RaceCompatibilityRegistry.cs) | 種族偵測、Comp 附加、食物限制與專屬覆寫快取 |

契約入口：[種族限制](Integration/03_RaceFoodRestrictions.md)、[Character Editor](Integration/05_CharacterEditor.md)、[RimTalk](Integration/06_RimTalk.md)、[Pawn Editor](Phases/Phase02/DEVLOG.md#phase02-pawn-editor-food-preference-option)。

## 執行期入口與權威歸屬

| 時機／入口 | 主要責任與權威 |
|---|---|
| Mod 初始化 | `PersonalFoodPreferencesMod` 取得 ModSettings、安裝 Harmony 及可用相容層；種族 Registry 在啟動時建立種族規則與 Comp 附加資料 |
| 分類查詢（按需） | XML Def／ModExtension 提供規則；`FoodClassifier` 收口，`FoodDefAnalyzer` 快取靜態結果，食材層按 Thing 狀態分析 |
| Pawn 建立、Rare Tick、讀寫存檔 | `CompFoodPreference` 持有個體偏好及其存檔資料；挑食狀態以對應 HediffComp 為入口 |
| 設定變更、讀檔 | `PersonalFoodPreferencesSettings` 持有全局參數與分類開關；同步 Utility 清除快取並核對 Pawn Comp，GameComponent 負責讀檔觸發 |
| 攝食／心情查詢 | Patch 接原版事件或查詢，分類匹配與狀態邏輯由對應核心與 Comp 處理 |
| 事件、社交與 AI 選擇 | Incident／Interaction／Thought／JobGiver 依原版調用時機判定；參照對應機制文件 |
| UI／相容層（開窗、繪製或外部回調） | 透過現有偏好資料與選擇入口讀寫；列表／紋理快取不作個體偏好權威 |

## 建置與部署

- 專案身份：`BiscuitMiner.PersonalFoodPreferences`；唯一工程 [PersonalFoodPreferences.csproj](../Source/PersonalFoodPreferences.csproj)，`net472`，使用 1.6 參考組件，單一 DLL 支援 1.6／1.7。
- 建置依 AGENTS §2.1 使用使用者層級 dotnet；OutputPath 為 `1.6/Assemblies`，`SyncAssembliesTo17` 同步至 `1.7/Assemblies`。共用 XML 與舊版 DLL 相容邊界見 AGENTS §2.2。
- [LoadFolders.xml](../LoadFolders.xml) 定義對應版本與 `Common/` 載入路徑。開發產物位於本專案；實際本機部署目標預設為 `D:\Game\Steam\steamapps\common\RimWorld\Mods\PersonalFoodPreferences`。
- 一鍵入口：[Tools/deploy.ps1](../Tools/deploy.ps1)，`-Check` 僅比較、未驗證遊戲執行；一般部署須使用者授權修改專案外目錄，遊戲執行中不得建置／部署；`-Prune` 會刪除目標殘留檔，須明確授權。
- [Tools/check-docs.ps1](../Tools/check-docs.ps1) 為收尾機械門，檢查路由及文件／XML 一致性；實機驗收另依 AGENTS §9.2。
