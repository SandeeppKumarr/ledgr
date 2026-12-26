package com.example.expense_app

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException

class MainActivity : FlutterActivity() {
    private data class Export(val text: String, val reply: MethodChannel.Result)
    private var pending: Export? = null
    private val saveRequest = 4087

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ledgr/files")
            .setMethodCallHandler { call, reply ->
                if (call.method != "save") {
                    reply.notImplemented()
                    return@setMethodCallHandler
                }
                val text = call.argument<String>("text")
                if (pending != null || text.isNullOrEmpty()) {
                    reply.error("unavailable", "Cannot start export", null)
                    return@setMethodCallHandler
                }
                val csv = call.argument<Boolean>("csv") == true
                val extension = if (csv) "csv" else "json"
                val date = call.argument<String>("date")
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = if (csv) "text/csv" else "application/json"
                    putExtra(Intent.EXTRA_TITLE, "Ledgr-$date.$extension")
                }
                pending = Export(text, reply)
                try {
                    startActivityForResult(intent, saveRequest)
                } catch (_: RuntimeException) {
                    pending = null
                    reply.error("picker", "Cannot open file picker", null)
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != saveRequest) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val export = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            export.reply.success(false)
            return
        }
        Thread {
            try {
                val stream = contentResolver.openOutputStream(uri) ?: throw IOException()
                stream.bufferedWriter(Charsets.UTF_8).use { it.write(export.text) }
                runOnUiThread { export.reply.success(true) }
            } catch (_: Exception) {
                runOnUiThread { export.reply.error("write", "Could not save export", null) }
            }
        }.start()
    }
}
