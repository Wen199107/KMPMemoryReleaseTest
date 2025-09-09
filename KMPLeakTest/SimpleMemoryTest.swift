import SwiftUI
import Combine

/**
 * 簡化版 Memory Test - 不依賴 KMP，用於測試基本功能
 */
struct SimpleMemoryTestView: View {
    @StateObject private var tester = SimpleMemoryTester()
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                statusSection
                controlButtons
                logSection
            }
            .padding()
            .navigationTitle("Simple Memory Test")
        }
    }
    
    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Status:")
                    .fontWeight(.bold)
                Text(tester.isRunning ? "🟢 Running" : "🔴 Stopped")
            }
            
            HStack {
                Text("Messages:")
                    .fontWeight(.bold)
                Text("\(tester.messageCount)")
            }
            
            if let lastMessage = tester.lastMessage {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Last Message:")
                        .fontWeight(.bold)
                    Text(lastMessage)
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                }
            }
        }
    }
    
    private var controlButtons: some View {
        VStack(spacing: 10) {
            HStack(spacing: 15) {
                startButton
                stopButton
            }
            resetButton
        }
    }
    
    private var startButton: some View {
        Button(action: tester.startTest) {
            Text("Start Test")
                .foregroundColor(.white)
                .padding()
                .background(tester.isRunning ? Color.gray : Color.green)
                .cornerRadius(8)
        }
        .disabled(tester.isRunning)
    }
    
    private var stopButton: some View {
        Button(action: tester.stopTest) {
            Text("Stop Test")
                .foregroundColor(.white)
                .padding()
                .background(tester.isRunning ? Color.red : Color.gray)
                .cornerRadius(8)
        }
        .disabled(!tester.isRunning)
    }
    
    private var resetButton: some View {
        Button(action: tester.resetTest) {
            Text("Reset")
                .foregroundColor(.white)
                .padding()
                .background(Color.purple)
                .cornerRadius(8)
        }
    }
    
    private var logSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            logHeader
            logContent
        }
    }
    
    private var logHeader: some View {
        HStack {
            Text("Test Log:")
                .fontWeight(.bold)
            Spacer()
            Button("Clear") {
                tester.clearLog()
            }
            .foregroundColor(.blue)
        }
    }
    
    private var logContent: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 2) {
                ForEach(Array(tester.logMessages.enumerated().reversed()), id: \.offset) { _, message in
                    Text(message)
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

class SimpleMemoryTester: ObservableObject {
    @Published var isRunning: Bool = false
    @Published var messageCount: Int = 0
    @Published var lastMessage: String?
    @Published var logMessages: [String] = []
    
    private var timer: Timer?
    private var heavyData: [String] = []
    
    init() {
        addLog("SimpleMemoryTester initialized")
    }
    
    deinit {
        addLog("SimpleMemoryTester deinit called")
    }
    
    func startTest() {
        guard !isRunning else { return }
        
        isRunning = true
        messageCount = 0
        addLog("✅ Test started")
        
        // 建立大量資料
        createHeavyData()
        
        // 開始定時器
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.generateMessage()
        }
        
        addLog("🚀 Timer started, generating messages every 0.5s")
    }
    
    func stopTest() {
        guard isRunning else { return }
        
        timer?.invalidate()
        timer = nil
        isRunning = false
        
        addLog("🛑 Test stopped")
        addLog("📊 Total messages: \(messageCount)")
        addLog("⚠️ Check Memory Graph now - objects should be released")
    }
    
    func resetTest() {
        stopTest()
        
        // 清理資料
        heavyData.removeAll()
        lastMessage = nil
        messageCount = 0
        
        addLog("🗑️ Heavy data cleared")
        addLog("🔄 Test reset completed")
        addLog("💾 Memory should be freed now")
    }
    
    func clearLog() {
        logMessages.removeAll()
    }
    
    private func createHeavyData() {
        heavyData = (1...1000).map { "Heavy data item #\($0) with substantial content to consume memory and test retention" }
        addLog("📦 Created \(heavyData.count) heavy data items")
    }
    
    private func generateMessage() {
        messageCount += 1
        
        // 建立包含重資料的訊息
        let message = "Message \(messageCount): \(heavyData.count) items, timestamp: \(Date().timeIntervalSince1970)"
        lastMessage = message
        
        // 模擬資料處理
        _ = heavyData.prefix(10).joined(separator: " | ")
        
        addLog("📨 Generated: \(message)")
        
        // 每 10 個訊息增加更多資料
        if messageCount % 10 == 0 {
            let additionalData = (1...100).map { "Additional_\(messageCount)_\($0)" }
            heavyData.append(contentsOf: additionalData)
            addLog("📈 Added 100 more data items (total: \(heavyData.count))")
        }
    }
    
    private func addLog(_ message: String) {
        let timestamp = DateFormatter.simpleTimeFormatter.string(from: Date())
        let logMessage = "[\(timestamp)] \(message)"
        
        DispatchQueue.main.async {
            self.logMessages.append(logMessage)
        }
        
        print(logMessage)
    }
}

extension DateFormatter {
    static let simpleTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()
}

#Preview {
    SimpleMemoryTestView()
}
