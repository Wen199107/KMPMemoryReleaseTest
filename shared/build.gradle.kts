import org.jetbrains.kotlin.gradle.plugin.mpp.apple.XCFramework

plugins {
    kotlin("multiplatform")
    id("kotlinx-serialization")

    /**
     * https://github.com/rickclephas/KMP-NativeCoroutines
     */
    id("com.google.devtools.ksp") version "2.1.21-2.0.2"
    id("com.rickclephas.kmp.nativecoroutines") version "1.0.0-ALPHA-43"
}

kotlin.sourceSets.all {
    languageSettings.optIn("kotlin.experimental.ExperimentalObjCName")
}

kotlin {
    applyDefaultHierarchyTemplate()
    withSourcesJar(publish = false)
    val xcf = XCFramework()
    val iosTargets = listOf(iosX64(), iosArm64(), iosSimulatorArm64())

    iosTargets.forEach {
        it.binaries.framework {
            baseName = "shared"
            binaryOption("bundleId", "com.example.leaktest.ios")
            isStatic = true
            xcf.add(this)
            if (System.getenv("XCODE_VERSION_MAJOR") == "1500") {
                linkerOpts += "-ld64"
            }
        }
    }

    sourceSets {
        val commonMain by getting {
            dependencies {
                implementation("org.jetbrains.kotlinx:kotlinx-coroutines-core:1.9.0")
                implementation("org.jetbrains.kotlinx:kotlinx-datetime:0.6.1")
                implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.7.3")
            }
        }

        commonTest.dependencies {
            implementation(kotlin("test"))
        }

        val iosMain by getting {
            // dependsOn 已由 applyDefaultHierarchyTemplate() 自動處理
        }
    }
}

// Memory model 設定已不再需要，新版本 Kotlin/Native 預設使用新的 memory model
