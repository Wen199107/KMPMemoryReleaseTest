plugins {
    kotlin("multiplatform").version("2.1.21").apply(false)
}

buildscript {
    repositories {
        mavenLocal()
        mavenCentral()
    }

    dependencies {
        val kotlinVersion = "2.1.21"
        classpath(kotlin("serialization", version = kotlinVersion))
        classpath(kotlin("gradle-plugin", version = kotlinVersion))
    }
}

ext(configure = {
    this["compileSdkVersion"] = 35
    this["targetSdkVersion"] = 35
    this["minSdkVersion"] = 30
})
