allprojects {
    repositories {
        google()
        // Mirror CDN Maven Central didahulukan agar tidak kena "429 Too Many
        // Requests" saat mengunduh io.github.webrtc-sdk:android (flutter_webrtc).
        maven("https://maven-central.storage-download.googleapis.com/maven2/")
        maven("https://maven.aliyun.com/repository/central")
        mavenCentral()
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// PENTING: blok ini WAJIB ada (template standar Flutter). Tanpa ini output
// build tetap di android/app/build, sehingga `flutter build apk` gagal dengan
// pesan "Gradle build failed to produce an .apk file" walaupun APK-nya
// sebenarnya sudah dibuat. Dengan blok ini APK berada di:
//   <root project>/build/app/outputs/flutter-apk/app-release.apk
// ─────────────────────────────────────────────────────────────────────────────
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
