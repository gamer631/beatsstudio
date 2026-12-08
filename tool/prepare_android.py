from pathlib import Path
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
subprocess.run(
    ["flutter", "create", "--platforms=android", "--project-name", "beatstudio", "."],
    cwd=ROOT,
    check=True,
)
app = ROOT / "android" / "app"
native_source = ROOT / "native" / "android"
native_target = app / "src" / "main" / "cpp"
native_target.mkdir(parents=True, exist_ok=True)
for filename in ("CMakeLists.txt", "audio_engine.cpp"):
    shutil.copy2(native_source / filename, native_target / filename)

gradle_file = app / "build.gradle.kts"
gradle = gradle_file.read_text(encoding="utf-8")
gradle += """

// BeatStudio native C++ audio engine (Oboe via Google Maven Prefab).
android {
    buildFeatures { prefab = true }
    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }
    defaultConfig {
        externalNativeBuild {
            cmake {
                cppFlags += listOf("-std=c++17")
                arguments += listOf("-DANDROID_STL=c++_shared")
            }
        }
    }
}
dependencies {
    implementation("com.google.oboe:oboe:1.9.3")
}
"""
gradle_file.write_text(gradle, encoding="utf-8")
print("Android project generated and native Oboe engine configured.")
