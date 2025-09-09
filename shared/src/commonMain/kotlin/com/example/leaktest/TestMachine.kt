package com.example.leaktest

import com.rickclephas.kmp.nativecoroutines.NativeCoroutines
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.*
import kotlinx.datetime.Clock

/**
 * 測試用的 Machine，類似 AppMachine 的結構
 * 用於測試 Flow 傳遞物件的 memory retention 問題
 */
class TestMachine(
    private val scope: CoroutineScope = CoroutineScope(Dispatchers.Default + SupervisorJob())
) {
    
    // 類似 AppMachine 的 machineState
    @NativeCoroutines
    val machineState: MutableSharedFlow<TestState> = MutableSharedFlow(replay = 1)
    
    // 內部狀態
    private var currentState = TestState(id = "initial")
    private var emissionJob: Job? = null
    private var isRunning = false
    
    init {
        // 初始狀態
        machineState.tryEmit(currentState)
    }
    
    /**
     * 開始發送包含重資料的狀態
     */
    fun startEmitting(intervalMs: Long = 1000, dataSize: Int = 1000) {
        if (isRunning) return
        
        isRunning = true
        emissionJob = scope.launch {
            var counter = 0
            while (isActive && isRunning) {
                val newState = TestState.createWithHeavyData(
                    id = "state_${counter++}",
                    dataSize = dataSize
                )
                currentState = newState
                machineState.emit(newState)
                
                delay(intervalMs)
            }
        }
    }
    
    /**
     * 停止發送
     */
    fun stopEmitting() {
        isRunning = false
        emissionJob?.cancel()
        emissionJob = null
        
        scope.launch {
            val stoppedState = currentState.copy(
                id = "stopped_${Clock.System.now().toEpochMilliseconds()}",
                status = TestStatus.Idle
            )
            currentState = stoppedState
            machineState.emit(stoppedState)
        }
    }
    
    /**
     * 處理事件
     */
    fun processEvent(event: TestEvent) {
        scope.launch {
            val newState = when (event) {
                is TestEvent.Start -> {
                    startEmitting()
                    currentState.copy(status = TestStatus.Processing)
                }
                is TestEvent.Stop -> {
                    stopEmitting()
                    currentState.copy(status = TestStatus.Idle)
                }
                is TestEvent.UpdateData -> {
                    currentState.copy(
                        heavyData = event.newData,
                        timestamp = Clock.System.now().toEpochMilliseconds()
                    )
                }
                is TestEvent.ProcessItem -> {
                    val updatedData = currentState.heavyData + event.payload
                    currentState.copy(
                        heavyData = updatedData,
                        timestamp = Clock.System.now().toEpochMilliseconds()
                    )
                }
                is TestEvent.Error -> {
                    currentState.copy(
                        status = TestStatus.Error,
                        timestamp = Clock.System.now().toEpochMilliseconds()
                    )
                }
            }
            
            currentState = newState
            machineState.emit(newState)
        }
    }
    
    /**
     * 建立大量資料用於測試 memory 消耗
     */
    fun createMemoryPressure(iterations: Int = 10) {
        scope.launch {
            repeat(iterations) { i ->
                val heavyState = TestState.createWithHeavyData(
                    id = "memory_pressure_$i",
                    dataSize = 5000
                )
                currentState = heavyState
                machineState.emit(heavyState)
                delay(100) // 短暫延遲讓 Swift 端有時間處理
            }
        }
    }
    
    /**
     * 清理資源
     */
    fun cleanup() {
        stopEmitting()
        scope.cancel()
    }
    
    companion object {
        /**
         * 建立測試用的 Machine 實例
         */
        fun create(): TestMachine {
            return TestMachine()
        }
    }
}
