allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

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

subprojects {
    plugins.withId("com.android.library") {
        val android = extensions.findByName("android")
        if (android != null) {
            try {
                val namespaceMethod = android.javaClass.getMethod("getNamespace")
                val namespace = namespaceMethod.invoke(android) as String?
                if (namespace == null) {
                    val newNamespace = "com.example.${project.name.replace("-", "_")}"
                    val setNamespaceMethod = android.javaClass.getMethod("setNamespace", String::class.java)
                    setNamespaceMethod.invoke(android, newNamespace)
                    println("Forced namespace for ${project.name} to $newNamespace")
                }
            } catch (e: Exception) {
                 // Ignore
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// Cole isso no FINAL do arquivo android/build.gradle.kts
subprojects {
    if (state.executed) {
        // Projeto já foi avaliado, configura diretamente
        val android = extensions.findByName("android")
        if (android != null) {
            try {
                val setCompileSdkVersion = android.javaClass.getMethod("setCompileSdkVersion", Int::class.javaPrimitiveType)
                setCompileSdkVersion.invoke(android, 36)
                println("Forced compileSdkVersion to 36 for ${project.name} (direct)")
            } catch (e: Exception) {
                // Ignore
            }
        }
    } else {
        // Projeto ainda não foi avaliado, registra callback
        afterEvaluate {
            // Busca a extensão 'android' em cada plugin (isar, camera, etc)
            val android = extensions.findByName("android")
            if (android != null) {
                try {
                    // Força o compileSdkVersion para 36 usando reflexão (seguro para Kotlin DSL)
                    val setCompileSdkVersion = android.javaClass.getMethod("setCompileSdkVersion", Int::class.javaPrimitiveType)
                    setCompileSdkVersion.invoke(android, 36)
                    println("Forced compileSdkVersion to 36 for ${project.name}")
                } catch (e: Exception) {
                    // Se der erro ao tentar forçar, apenas ignora
                }
            }
        }
    }
}