package com.example.pipe_and_wire_clean

import java.io.InputStream
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.charset.CodingErrorAction

/** Bounded, strict UTF-8 transport. Flutter validates the complete PW schema. */
internal object PwDocument {
    const val MIME_TYPE = "application/vnd.pipe-and-wire+json"
    const val TEXT_MIME_TYPE = "text/plain"
    const val TRANSPORT_PARAMETER = "pw_transport"
    const val TEXT_TRANSPORT = "text"
    const val MAX_BYTES = 1024 * 1024

    fun sharedMimeType(filename: String?, transport: String?): String? {
        if (filename?.endsWith(".pw", ignoreCase = true) != true) return null
        return if (transport == TEXT_TRANSPORT) TEXT_MIME_TYPE else MIME_TYPE
    }

    fun read(filename: String, input: InputStream): String {
        require(filename.endsWith(".pw", ignoreCase = true)) { "Choose a .pw file." }
        val output = ByteArrayOutputStream()
        val buffer = ByteArray(8192)
        while (output.size() <= MAX_BYTES) {
            val count = input.read(buffer, 0, minOf(buffer.size, MAX_BYTES + 1 - output.size()))
            if (count < 0) break
            if (count > 0) output.write(buffer, 0, count)
        }
        val bytes = output.toByteArray()
        require(bytes.isNotEmpty() && bytes.size <= MAX_BYTES) { "Choose a file smaller than 1 MB." }
        return Charsets.UTF_8.newDecoder()
            .onMalformedInput(CodingErrorAction.REPORT)
            .onUnmappableCharacter(CodingErrorAction.REPORT)
            .decode(ByteBuffer.wrap(bytes)).toString()
    }
}
