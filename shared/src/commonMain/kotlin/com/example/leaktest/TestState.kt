package com.example.leaktest

import kotlinx.serialization.Serializable
import kotlinx.datetime.Clock

/**
 * 測試用的狀態物件，包含可能造成 memory leak 的重資料
 */
@Serializable
data class TestState(
    val id: String,
    val timestamp: Long = Clock.System.now().toEpochMilliseconds(),
    val heavyData: List<String> = emptyList(),
    val nestedData: Map<String, List<String>> = emptyMap(),
    val status: TestStatus = TestStatus.Idle
) {
    companion object {
        fun createWithHeavyData(id: String, dataSize: Int = 1000): TestState {
            val heavyData = (1..dataSize).map { "Heavy data item #$it with some substantial content to consume memory" }
            val nestedData = (1..100).associate { 
                "key_$it" to (1..10).map { "nested_value_${it}_for_key_$it" }
            }
            
            return TestState(
                id = id,
                heavyData = heavyData,
                nestedData = nestedData,
                status = TestStatus.Processing
            )
        }
    }
}

@Serializable
enum class TestStatus {
    Idle,
    Processing,
    Completed,
    Error
}
