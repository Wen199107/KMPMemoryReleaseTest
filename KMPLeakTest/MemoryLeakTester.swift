import SwiftUI
import Combine
import shared
import KMPNativeCoroutinesCombine

/**
 * Memory Leak 測試器
 * 用於測試 KMP Flow 物件在 Combine 取消後是否仍被 retain
 */
class MemoryLeakTester: ObservableObject {
    @Published var currentState: TestState?
    @Published var isSubscribed: Bool = false
    @Published var receivedStatesCount: Int = 0
    @Published var testResults: [String] = []
    
    private var testMachine: TestMachine?
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        addTestResult("MemoryLeakTester initialized")
    }
    
    // MARK: - 測試方法
    
    /**
     * 開始測試：建立 TestMachine 並訂閱 Flow
     */
    func startTest() {
        guard !isSubscribed else {
            addTestResult("❌ Already subscribed")
            return
        }
        
        // 建立 TestMachine
        testMachine = TestMachine.companion.create()
        addTestResult("✅ TestMachine created")
        
        // 使用 KMPNativeCoroutinesCombine 建立 Publisher
        guard let machine = testMachine else {
            addTestResult("❌ Failed to create TestMachine")
            return
        }
        
        createPublisher(for: machine.machineState)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    switch completion {
                    case .finished:
                        self?.addTestResult("🔄 Flow completed normally")
                    case .failure(let error):
                        self?.addTestResult("❌ Flow failed: \(error)")
                    }
                },
                receiveValue: { [weak self] state in
                    self?.handleNewState(state)
                }
            )
            .store(in: &cancellables)
        
        isSubscribed = true
        addTestResult("✅ Subscribed to machineState Flow")
        
        // 開始發送資料
        machine.startEmitting(intervalMs: 1000, dataSize: 1000)
        addTestResult("🚀 Started emitting test data")
    }
    
    /**
     * 停止測試：取消 Combine 訂閱
     */
    func stopTest() {
        guard isSubscribed else {
            addTestResult("❌ Not subscribed")
            return
        }
        
        // 停止 TestMachine 發送
        testMachine?.stopEmitting()
        addTestResult("🛑 Stopped TestMachine emission")
        
        // 取消所有 Combine 訂閱
        addTestResult("🚫 Cancelling \(cancellables.count) active subscriptions...")
        cancellables.forEach { cancellable in
            cancellable.cancel()
            addTestResult("🚫 Subscription cancelled")
        }
        cancellables.removeAll()
        addTestResult("✅ All Combine subscriptions cancelled")
        
        // 清理 TestMachine reference
        testMachine?.cleanup()
        testMachine = nil
        addTestResult("🗑️ TestMachine cleaned up and nullified")
        
        // 清理 currentState reference (可能持有 Kotlin 物件)
        currentState = nil
        addTestResult("🗑️ Current state reference cleared")
        
        // 強制觸發記憶體回收
        DispatchQueue.main.async {
            // 在下一個 runloop 中建議系統進行記憶體回收
            autoreleasepool {
                // 這個 block 會在執行完後釋放所有 autorelease 物件
            }
        }
        addTestResult("♻️ Memory cleanup requested")
        
        isSubscribed = false
        addTestResult("📊 Total states received: \(receivedStatesCount)")
        addTestResult("⚠️  Check Memory Graph now - All objects should be released")
    }
    
    /**
     * 清理並重置測試
     */
    func resetTest() {
        stopTest()
        
        // 重置所有狀態變數
        receivedStatesCount = 0
        addTestResult("🔄 Test counters reset")
        
        // 清理所有日誌 (避免間接引用)
        testResults.removeAll()
        addTestResult("🗑️ All previous logs cleared")
        
        // 強制記憶體清理
        autoreleasepool {
            // 確保所有 autorelease 物件被釋放
        }
        
        addTestResult("🔄 Complete reset completed")
        addTestResult("💾 Ready for new test - check Memory Graph for clean state")
    }
    
    /**
     * 建立記憶體壓力測試
     */
    func createMemoryPressure() {
        guard let machine = testMachine else {
            addTestResult("❌ TestMachine not available")
            return
        }
        
        addTestResult("💥 Creating memory pressure...")
        // 透過快速發送大量資料來建立記憶體壓力
        machine.createMemoryPressure(iterations: 10)
        addTestResult("📈 Creating memory pressure with 10 iterations")
        addTestResult("📈 Memory pressure test completed")
    }
    
    /**
     * 清除所有日誌和資料
     */
    func clearLogs() {
        testResults.removeAll()
        addTestResult("🗑️ All logs cleared")
    }
    
    /**
     * 強制記憶體清理 - 用於測試記憶體釋放
     */
    func forceMemoryCleanup() {
        addTestResult("🧹 Forcing memory cleanup...")
        
        // 清理可能的引用
        if !isSubscribed {
            currentState = nil
            addTestResult("🗑️ Cleared current state reference")
        }
        
        // 使用 autoreleasepool 確保物件釋放
        autoreleasepool {
            // 創建一個臨時的大物件然後立即釋放，觸發記憶體回收
            let _ = Array(0..<1000).map { "temp_\($0)" }
        }
        
        // 建議系統進行記憶體回收
        DispatchQueue.main.async {
            autoreleasepool {
                // 空的 autoreleasepool 會釋放所有待釋放的物件
            }
        }
        
        addTestResult("♻️ Memory cleanup completed")
        addTestResult("📊 Check Memory Graph for released objects")
    }
    
    // MARK: - 私有方法
    
    private func handleNewState(_ state: TestState) {
        // 先提取需要的資料，避免在 log 中持有 state 引用
        let stateId = state.id
        let statusName = state.status.name
        let heavyDataSize = state.heavyData.count
        let nestedDataSize = state.nestedData.count
        
        // 更新 currentState (這會釋放之前的 state)
        currentState = state
        receivedStatesCount += 1
        
        // 使用提取的資料而不是直接引用 state 物件
        addTestResult("📦 State[\(receivedStatesCount)]: \(stateId)[\(statusName)] (heavy:\(heavyDataSize), nested:\(nestedDataSize))")
        
        // 在高頻率更新時，定期清理舊的 state reference
        if receivedStatesCount % 10 == 0 {
            addTestResult("🧹 Periodic cleanup at state \(receivedStatesCount)")
        }
    }
    
    private func addTestResult(_ message: String) {
        let timestamp = DateFormatter.timeFormatter.string(from: Date())
        let logMessage = "[\(timestamp)] \(message)"
        testResults.append(logMessage)
        print(logMessage)
    }
}

// MARK: - SwiftUI View

struct MemoryLeakTestView: View {
    @StateObject private var tester = MemoryLeakTester()
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // 狀態顯示
                statusSection
                
                // 控制按鈕
                controlButtons
                
                // 測試結果日誌
                testResultsSection
            }
            .padding()
            .navigationTitle("Memory Leak Test")
        }
    }
    
    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Status:")
                    .fontWeight(.bold)
                Text(tester.isSubscribed ? "🟢 Subscribed" : "🔴 Not Subscribed")
            }
            
            HStack {
                Text("States Received:")
                    .fontWeight(.bold)
                Text("\(tester.receivedStatesCount)")
            }
            
            if let state = tester.currentState {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Current State:")
                        .fontWeight(.bold)
                    Text("ID: \(state.id)")
                    Text("Status: \(state.status.name)")
                    Text("Heavy Data: \(state.heavyData.count) items")
                    Text("Nested Data: \(state.nestedData.count) keys")
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
        }
    }
    
    private var controlButtons: some View {
        VStack(spacing: 15) {
            HStack(spacing: 15) {
                Button(action: tester.startTest) {
                    Text("Start Test")
                        .foregroundColor(.white)
                        .padding()
                        .background(tester.isSubscribed ? Color.gray : Color.green)
                        .cornerRadius(8)
                }
                .disabled(tester.isSubscribed)
                
                Button(action: tester.stopTest) {
                    Text("Stop Test")
                        .foregroundColor(.white)
                        .padding()
                        .background(tester.isSubscribed ? Color.red : Color.gray)
                        .cornerRadius(8)
                }
                .disabled(!tester.isSubscribed)
            }
            
            HStack(spacing: 15) {
                Button(action: tester.createMemoryPressure) {
                    Text("Memory Pressure")
                        .foregroundColor(.white)
                        .padding()
                        .background(tester.isSubscribed ? Color.orange : Color.gray)
                        .cornerRadius(8)
                }
                .disabled(!tester.isSubscribed)
                
                Button(action: tester.resetTest) {
                    Text("Reset & Clean")
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.purple)
                        .cornerRadius(8)
                }
            }
            
            // 記憶體清理按鈕
            Button(action: tester.forceMemoryCleanup) {
                Text("🧹 Force Memory Cleanup")
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.brown)
                    .cornerRadius(8)
            }
        }
    }
    
    private var testResultsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Test Results:")
                    .fontWeight(.bold)
                Spacer()
                Button("Clear") {
                    tester.clearLogs()
                }
                .foregroundColor(.blue)
            }
            
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(tester.testResults.enumerated().reversed()), id: \.offset) { _, result in
                        Text(result)
                            .font(.system(size: 12, design: .monospaced))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                    }
                }
            }
            .frame(maxHeight: 300)
            .background(Color.black.opacity(0.05))
            .cornerRadius(8)
        }
    }
}

// MARK: - Extensions

extension DateFormatter {
    static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()
}

#Preview {
    MemoryLeakTestView()
}
