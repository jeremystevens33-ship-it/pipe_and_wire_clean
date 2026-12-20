package com.example.pipe_and_wire_clean

import android.content.ClipData
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Telephony

/** One named, readable attachment. The user chooses the app and recipient. */
internal object PwShareIntent {
    private fun attachment(uri: Uri, type: String, filename: String) =
        Intent(Intent.ACTION_SEND).apply {
            this.type = type
            putExtra(Intent.EXTRA_STREAM, uri)
            clipData = ClipData.newRawUri(filename, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }

    fun chooser(context: Context, uri: Uri, filename: String): Intent {
        val file = attachment(uri, PwDocument.MIME_TYPE, filename)
        val chooser = Intent.createChooser(file, "Share Pipe & Wire file")
        chooser.putExtra(Intent.EXTRA_EXCLUDE_COMPONENTS,
            arrayOf(ComponentName(context, MainActivity::class.java)))
        val smsPackage = Telephony.Sms.getDefaultSmsPackage(context) ?: return chooser
        // Some Messages apps exclude our specialized MIME type, but accept
        // UTF-8 text documents. Keep the original .pw filename and exact bytes.
        val nativeTarget = Intent(file).setPackage(smsPackage)
        if (nativeTarget.resolveActivity(context.packageManager) != null) return chooser
        val textUri = uri.buildUpon()
            .appendQueryParameter(PwDocument.TRANSPORT_PARAMETER, PwDocument.TEXT_TRANSPORT).build()
        val messages = attachment(textUri, PwDocument.TEXT_MIME_TYPE, filename)
            .setPackage(smsPackage)
        val target = messages.resolveActivity(context.packageManager) ?: return chooser
        messages.component = target
        chooser.putExtra(Intent.EXTRA_INITIAL_INTENTS, arrayOf(messages))
        // Both URI forms refer to the same file. Carry the read grants through
        // the chooser, including the alternate initial intent.
        chooser.clipData = ClipData.newRawUri(filename, uri).apply {
            addItem(ClipData.Item(textUri))
        }
        chooser.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        return chooser
    }
}
