package com.example.pipe_and_wire_clean

import android.net.Uri
import androidx.core.content.FileProvider

/** Keep the PW MIME type on both the intent and the attachment URI. */
class PwFileProvider : FileProvider() {
    override fun getType(uri: Uri): String? {
        val fallback = super.getType(uri)
        return if (uri.lastPathSegment?.endsWith(".pw", ignoreCase = true) == true)
            PwDocument.MIME_TYPE else fallback
    }
}
