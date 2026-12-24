package com.example.temp_root_manager

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedReader
import java.io.InputStreamReader
import java.util.concurrent.TimeUnit

class MainActivity : FlutterActivity() {
    private val channelName = "teahack/root_access"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestRootIdentity" -> {
                        Thread {
                            val response = runCommand(listOf("su", "-c", "id"), 30)
                            runOnUiThread { result.success(response) }
                        }.start()
                    }
                    "androidRelease" -> {
                        result.success(android.os.Build.VERSION.RELEASE ?: "Unknown")
                    }
                    "rootManagerPackages" -> {
                        Thread {
                            val response = runCommand(
                                listOf("sh", "-c", "pm list packages"),
                                12
                            )
                            val output = response["stdout"].orEmpty()
                            val matches = output.lineSequence()
                                .filter {
                                    it.contains("magisk", true) ||
                                    it.contains("kernelsu", true) ||
                                    it.contains("apatch", true)
                                }
                                .joinToString("\\n")
                            runOnUiThread { result.success(matches) }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun runCommand(command: List<String>, timeoutSeconds: Long): Map<String, Any> {
        return try {
            val process = ProcessBuilder(command).start()
            val finished = process.waitFor(timeoutSeconds, TimeUnit.SECONDS)
            if (!finished) {
                process.destroyForcibly()
                mapOf(
                    "exitCode" to -1,
                    "stdout" to "",
                    "stderr" to "Command timed out"
                )
            } else {
                val stdout = BufferedReader(InputStreamReader(process.inputStream))
                    .use { it.readText() }
                val stderr = BufferedReader(InputStreamReader(process.errorStream))
                    .use { it.readText() }
                mapOf(
                    "exitCode" to process.exitValue(),
                    "stdout" to stdout,
                    "stderr" to stderr
                )
            }
        } catch (error: Exception) {
            mapOf(
                "exitCode" to -1,
                "stdout" to "",
                "stderr" to (error.message ?: "Command failed")
            )
        }
    }
}
