# KMPLeakTest 專案需求文件

## 專案目的
測試 Kotlin 物件通過 KMP KMPNativeCoroutinesCombine 傳遞至 Swift 後，儘管 Combine 已中斷，仍能從 Memory graph 看到該物件仍存在的疑似 memory retain 問題。

## 需求分析

### 1. 專案結構
- **基礎**：仿照 morpheus 專案結構創建最小化 KMP 專案
- **位置**：在 `/Users/wentseng/Developer/Playgrounds/KMPLeakTest` 下建立
- **模組**：
  - `shared/` - Kotlin Multiplatform 模組
  - `iosApp/` - iOS 應用 (現有)
  - `androidApp/` - Android 應用 (可選，用於對比測試)

### 2. 測試焦點
- **主要目標**：Flow 傳遞的物件 retention 問題
- **測試對象**：Machine 類型物件 (類似 AppMachine)
- **測試場景**：
  - 建立 Kotlin Flow 發送包含重資料的 Machine 物件
  - Swift 端使用 Combine 訂閱
  - 取消 Combine 訂閱
  - 檢查 Memory Graph 中 Kotlin 物件是否仍存在

### 3. 技術規格

#### Kotlin 端
- **版本**：Kotlin 2.1.21 (與 morpheus 一致)
- **KMP NativeCoroutines**：1.0.0-ALPHA-43
- **核心物件**：
  - `TestMachine` - 類似 AppMachine 的狀態機
  - `TestState` - 包含重資料的狀態物件
  - `TestEvent` - 事件物件

#### iOS 端
- **整合方式**：參考 morpheus 的 build phase 設定
- **消費方式**：KMPNativeCoroutinesCombine
- **測試工具**：Xcode Memory Graph Debugger

### 4. 實作細節

#### 4.1 Kotlin Shared Module
```kotlin
// TestMachine.kt - 主要測試類別
class TestMachine {
    @NativeCoroutines
    val testState: MutableSharedFlow<TestState> = MutableSharedFlow(replay = 1)
    
    fun startEmitting()
    fun stopEmitting()
    fun createHeavyData()
}

// TestState.kt - 狀態物件
data class TestState(
    val id: String,
    val heavyData: List<String>, // 模擬重資料
    val timestamp: Long,
    val machineRef: TestMachine? // 可能造成循環引用的物件
)
```

#### 4.2 iOS 整合
- 使用與 morpheus 相同的 build phase script
- KMP framework 自動編譯整合
- Combine 訂閱/取消測試場景

#### 4.3 測試場景
1. **正常流程**：訂閱 → 接收資料 → 取消訂閱
2. **Memory 檢查**：使用 Xcode Memory Graph 檢查 Kotlin 物件是否被正確釋放
3. **壓力測試**：大量資料傳輸後的記憶體狀況

### 5. 預期成果
- 重現 memory leak 問題
- 確認問題是否出現在：
  - Flow 本身
  - 傳遞的資料物件
  - KMP Bridge 層
  - Combine 整合層

### 6. 開發優先序
1. ✅ 建立基礎 KMP 專案結構
2. 🔄 實作 Kotlin TestMachine 和相關物件
3. ⏳ 設定 iOS build phase 整合
4. ⏳ 建立 Swift 測試場景
5. ⏳ 實作 Memory Graph 測試流程

## 參考資料
- morpheus 專案結構：`/Users/wentseng/Developer/91APP/morpheus`
- AppMachine 實作：`morpheus/shared/src/commonMain/kotlin/com/designcloud/app/morpheus/machine/infra/app/AppMachine.kt`
- iOS 專案設定：`morpheus/iosApp/iosApp.xcodeproj`
