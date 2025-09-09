# KMPLeakTest

一個專門用於測試 Kotlin Multiplatform (KMP) 與 Swift 整合時潛在記憶體洩漏問題的測試專案。

## 🎯 專案目的

測試 Kotlin 物件通過 KMPNativeCoroutinesCombine 傳遞至 Swift 後，儘管 Combine 已中斷訂閱，是否仍能從 Memory Graph 看到該物件存在的疑似 memory retention 問題。

## 🏗️ 專案架構

```
KMPLeakTest/
├── shared/                          # Kotlin Multiplatform 模組
│   ├── src/commonMain/kotlin/
│   │   └── com/example/leaktest/
│   │       ├── TestMachine.kt       # 主要測試機器
│   │       ├── TestState.kt         # 狀態資料類別
│   │       ├── TestEvent.kt         # 事件定義
│   │       └── TestStatus.kt        # 狀態枚舉
│   └── build.gradle.kts             # KMP 模組配置
├── KMPLeakTest/                     # iOS 應用
│   ├── MemoryLeakTester.swift       # 主要測試邏輯
│   ├── ContentView.swift            # SwiftUI 主視圖
│   └── KMPLeakTestApp.swift         # App 入口點
├── build.gradle.kts                 # 根專案配置
├── settings.gradle.kts              # Gradle 設定
└── gradle.properties               # Gradle 屬性
```

## 🔧 技術棧

### Kotlin Multiplatform (KMP)
- **Kotlin**: 2.1.21
- **Kotlinx Coroutines**: 異步流處理
- **Kotlinx Serialization**: 資料序列化
- **KMPNativeCoroutines**: Kotlin Flow 與 Swift Combine 橋接

### iOS
- **Swift**: 5.0+
- **SwiftUI**: 現代化 UI 框架
- **Combine**: 響應式程式設計
- **KMPNativeCoroutinesCombine**: Kotlin Flow 轉 Combine Publisher

## 🚀 快速開始

### 前置需求

- Xcode 16.0+
- Kotlin 2.1.21+
- Gradle 8.0+
- iOS Simulator (iPhone 16 Plus 18.2 推薦)

### 建置步驟

1. **Clone 專案**
   ```bash
   git clone <repository-url>
   cd KMPLeakTest
   ```

2. **建置 KMP 模組**
   ```bash
   ./gradlew :shared:assembleXCFramework
   ```

3. **開啟 iOS 專案**
   ```bash
   open KMPLeakTest.xcodeproj
   ```

4. **選擇目標設備**
   - 選擇 iPhone 16 Plus (18.2) 模擬器
   - 或其他可用的 iOS 模擬器

5. **建置並運行**
   - Cmd+R 或點擊 Run 按鈕
   - Xcode 會自動觸發 KMP 編譯

## 🧪 測試流程

### 基本記憶體洩漏測試

1. **啟動測試**
   - 點擊 "Start Test" 按鈕
   - 觀察狀態變化和日誌輸出

2. **停止測試**
   - 點擊 "Stop Test" 按鈕
   - 檢查清理日誌

3. **記憶體分析**
   - 在 Xcode 中打開 Memory Graph Debugger
   - 搜尋 `TestMachine` 或相關 Kotlin 物件
   - 檢查是否存在未釋放的物件

### 進階測試選項

- **Memory Pressure**: 創建記憶體壓力測試
- **Reset & Clean**: 完全重置並清理所有狀態
- **🧹 Force Memory Cleanup**: 強制記憶體回收
- **Clear**: 清除日誌輸出

## 📊 測試指標

### 正常情況下應該看到：
- ✅ TestMachine 在 Stop 後被正確釋放
- ✅ TestState 物件不再出現在 Memory Graph 中
- ✅ Combine 訂閱完全取消
- ✅ 所有 Kotlin 物件引用被清理

### 潛在問題指標：
- ❌ TestMachine 在 Stop 後仍存在於 Memory Graph
- ❌ TestState 物件持續累積
- ❌ Kotlin 物件無法被 GC 回收
- ❌ Swift 端持有未釋放的引用

## 🔍 關鍵類別說明

### TestMachine.kt
```kotlin
class TestMachine private constructor() {
    val machineState: Flow<TestState>  // 主要測試 Flow
    
    fun startEmitting(intervalMs: Long, dataSize: Int)  // 開始發送資料
    fun stopEmitting()                                  // 停止發送
    fun cleanup()                                       // 清理資源
}
```

### MemoryLeakTester.swift
```swift
class MemoryLeakTester: ObservableObject {
    private var testMachine: TestMachine?           // KMP 物件引用
    private var cancellables = Set<AnyCancellable>() // Combine 訂閱
    
    func startTest()           // 建立連接並開始測試
    func stopTest()            // 停止測試並清理引用
    func forceMemoryCleanup()  // 強制記憶體清理
}
```

## 🛠️ 自動建置整合

專案已配置自動建置整合：

- **Xcode Build Phase**: 每次 iOS 建置時自動編譯 KMP 模組
- **Framework 搜尋路徑**: 自動包含 KMP 產生的框架
- **依賴管理**: 透過 Swift Package Manager 管理 KMPNativeCoroutines

## 📝 日誌解讀

### 正常流程日誌：
```
[HH:mm:ss.SSS] ✅ TestMachine created
[HH:mm:ss.SSS] ✅ Subscribed to machineState Flow
[HH:mm:ss.SSS] 🚀 Started emitting test data
[HH:mm:ss.SSS] 📦 State[1]: test-id-1[Running] (heavy:1000, nested:100)
...
[HH:mm:ss.SSS] 🛑 Stopped TestMachine emission
[HH:mm:ss.SSS] 🚫 Cancelling 1 active subscriptions...
[HH:mm:ss.SSS] 🗑️ TestMachine cleaned up and nullified
[HH:mm:ss.SSS] ⚠️ Check Memory Graph now - All objects should be released
```

## 🐛 已知問題與解決方案

### 問題 1: Strong Reference
- **症狀**: TestMachine 在 stop 後仍存在
- **解決**: 確保在 `stopTest()` 中設置 `testMachine = nil`

### 問題 2: State Reference
- **症狀**: TestState 物件累積
- **解決**: 在 stop 時清理 `currentState = nil`

### 問題 3: 記憶體回收延遲
- **症狀**: 物件延遲釋放
- **解決**: 使用 `autoreleasepool` 強制回收

## 🔧 開發工具

### Memory Graph Debugger 使用
1. 在 Xcode 中運行應用
2. 點擊 Debug Navigator 中的記憶體圖標
3. 搜尋 `TestMachine` 或 `TestState`
4. 檢查物件引用鏈

### 日誌監控
- 所有測試日誌會同時輸出到 Xcode Console
- UI 中的日誌區域提供即時監控
- 使用 "Clear" 按鈕清理日誌

## 📈 效能考量

- **測試頻率**: 預設 1 秒間隔發送資料
- **資料大小**: 可調整的 heavy data 大小 (預設 1000 項目)
- **記憶體壓力**: 可透過 Memory Pressure 按鈕測試極限情況

## 🤝 貢獻指南

1. Fork 此專案
2. 創建功能分支 (`git checkout -b feature/amazing-feature`)
3. 提交變更 (`git commit -m 'Add some amazing feature'`)
4. 推送到分支 (`git push origin feature/amazing-feature`)
5. 開啟 Pull Request

## 📄 授權

此專案僅供學習和測試用途。

## 📞 支援

如有問題或建議，請開啟 Issue 或聯絡專案維護者。

---

**注意**: 此專案專門用於記憶體洩漏測試，不適用於生產環境。