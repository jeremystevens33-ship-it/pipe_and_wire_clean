package com.example.pipe_and_wire_clean

import android.net.Uri
import androidx.core.content.FileProvider

/** Keep each share intent's type consistent with its readable attachment URI. */
class PwFileProvider : FileProvider() {
    override fun getType(uri: Uri): String? {
        val fallback = super.getType(uri)
        return PwDocument.sharedMimeType(uri.lastPathSegment,
            uri.getQueryParameter(PwDocument.TRANSPORT_PARAMETER)) ?: fallback
    }
}
