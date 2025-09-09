package com.example.leaktest

import kotlinx.serialization.Serializable

/**
 * 測試用的事件物件
 */
@Serializable
sealed class TestEvent {
    @Serializable
    data object Start : TestEvent()
    
    @Serializable
    data object Stop : TestEvent()
    
    @Serializable
    data class UpdateData(val newData: List<String>) : TestEvent()
    
    @Serializable
    data class ProcessItem(val itemId: String, val payload: String) : TestEvent()
    
    @Serializable
    data class Error(val message: String, val code: Int = 0) : TestEvent()
}
