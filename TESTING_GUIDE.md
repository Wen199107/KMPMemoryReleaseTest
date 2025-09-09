# Memory Leak 測試指南

## 測試準備

### 1. 環境檢查
- ✅ Xcode 15.0+
- ✅ macOS 支援 Kotlin/Native
- ✅ Java 17+ (用於 Gradle)

### 2. 專案編譯
```bash
# 1. 編譯 KMP Framework
cd /Users/wentseng/Developer/Playgrounds/KMPLeakTest
./build-kmp.sh

# 2. 開啟 Xcode 專案
open KMPLeakTest.xcodeproj
```

## 詳細測試步驟

### 測試 1: 基本 Memory Leak 檢測

#### 步驟 1: 建立基線
1. 在 Xcode 中執行應用到模擬器
2. 開啟 Memory Graph Debugger (Debug → Memory Graph Hierarchy)
3. 記錄初始記憶體狀態
4. 搜尋 `TestMachine` 和 `TestState` - 應該沒有找到

#### 步驟 2: 開始測試
1. 在應用中點擊 **"Start Test"**
2. 觀察日誌輸出：
   ```
   [HH:mm:ss.SSS] ✅ TestMachine created
   [HH:mm:ss.SSS] ✅ Subscribed to machineState Flow  
   [HH:mm:ss.SSS] 🚀 Started emitting test data
   ```
3. 等待接收 10-20 個狀態更新

#### 步驟 3: 檢查運行中的記憶體
1. 在 Memory Graph 中搜尋 `TestMachine`
2. 應該能找到 1 個 TestMachine 實例
3. 搜尋 `TestState` - 可能找到多個實例（正常）

#### 步驟 4: 停止測試
1. 點擊 **"Stop Test"**
2. 觀察日誌：
   ```
   [HH:mm:ss.SSS] 🛑 Stopped TestMachine emission
   [HH:mm:ss.SSS] ❌ Cancelled all Combine subscriptions
   [HH:mm:ss.SSS] ⚠️  Check Memory Graph now - TestMachine should be released
   ```

#### 步驟 5: 檢查記憶體洩漏
1. 等待 2-3 秒（讓 GC 有時間清理）
2. 重新擷取 Memory Graph
3. 搜尋 `TestMachine` - **應該找不到任何實例**
4. 搜尋 `TestState` - **應該顯著減少或完全沒有**

#### 步驟 6: 完全重置
1. 點擊 **"Reset & Clean"**
2. 觀察日誌：
   ```
   [HH:mm:ss.SSS] 🗑️ TestMachine cleaned up and nullified
   [HH:mm:ss.SSS] 🔄 Test reset completed
   ```

### 測試 2: 記憶體壓力測試

#### 步驟 1: 建立壓力
1. 點擊 **"Start Test"**
2. 點擊 **"Memory Pressure"** (可多次點擊)
3. 觀察記憶體使用量快速增長

#### 步驟 2: 檢查洩漏
1. 點擊 **"Stop Test"**
2. 等待 5-10 秒
3. 檢查 Memory Graph
4. 記憶體應該顯著下降

### 測試 3: 重複循環測試

執行多次 **Start → Stop → Reset** 循環：

```
循環 1: Start → (等待 10 狀態) → Stop → (檢查 Memory) → Reset
循環 2: Start → (等待 10 狀態) → Stop → (檢查 Memory) → Reset  
循環 3: Start → (等待 10 狀態) → Stop → (檢查 Memory) → Reset
```

每次循環後檢查：
- 記憶體是否回到基線水準？
- Kotlin 物件是否完全清理？

## 問題識別

### 🟢 正常情況 (無 Memory Leak)
- TestMachine 在 Stop 後被釋放
- TestState 物件數量顯著減少
- 記憶體使用量回到基線附近
- 重複測試不會累積記憶體

### 🔴 異常情況 (有 Memory Leak)
- TestMachine 在 Stop 後仍存在於 Memory Graph
- TestState 物件持續累積
- 記憶體使用量不下降
- 重複測試導致記憶體持續增長

### 🟡 可疑情況 (需進一步調查)
- TestMachine 延遲釋放（需等待更長時間）
- 部分 TestState 物件未釋放
- 記憶體下降但未完全回到基線

## 進階調試

### 使用 Instruments
1. Product → Profile
2. 選擇 "Leaks" 或 "Allocations" 模板
3. 執行相同的測試流程
4. 分析記憶體分配和釋放模式

### 啟用詳細日誌
在 Swift 代碼中可以加入更多日誌：

```swift
// 在 MemoryLeakTester.swift 中加入
deinit {
    print("🗑️ MemoryLeakTester deinit called")
}
```

### 強制 GC (僅供測試)
```swift
// 在測試後手動觸發
autoreleasepool {
    // 清理操作
}
```

## 結果記錄

建議記錄以下資訊：

```
測試日期: ____
Xcode 版本: ____
iOS 模擬器版本: ____
Kotlin 版本: 2.1.21
KMP NativeCoroutines 版本: 1.0.0-ALPHA-43

測試結果:
□ 測試 1: 基本洩漏檢測 - 通過/失敗
□ 測試 2: 記憶體壓力測試 - 通過/失敗  
□ 測試 3: 重複循環測試 - 通過/失敗

發現的問題:
- ____
- ____

Memory Graph 截圖: (附加截圖)
```

## 故障排除

### 找不到 Kotlin 物件
- 確保使用 Debug 版本
- 在 Xcode 中設定 "Debug Memory Graph" 選項
- 嘗試在物件創建後立即檢查

### 測試不穩定
- 增加等待時間
- 使用更大的資料集
- 多次重複測試確認結果

### Framework 載入失敗
- 重新編譯 KMP framework
- 檢查 framework search paths
- 確認 shared.framework 存在於正確位置
