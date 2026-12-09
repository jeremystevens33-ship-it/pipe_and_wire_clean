package com.example.pipe_and_wire_clean

import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import android.provider.Telephony
import androidx.core.content.FileProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import java.util.UUID
import org.junit.Assert.*
import org.junit.Assume.assumeNotNull
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class PwShareTransportTest {
    private val context get() = InstrumentationRegistry.getInstrumentation().targetContext

    private fun withFile(verify: (Uri, ByteArray) -> Unit) {
        val folder = File(context.cacheDir, "pipewire_share/native-test-${UUID.randomUUID()}")
        check(folder.mkdirs())
        val file = File(folder, "box-layout.pw")
        val bytes = "{\"probe\":\"Box ½\",\"width\":36}".toByteArray(Charsets.UTF_8)
        file.writeBytes(bytes)
        try {
            verify(FileProvider.getUriForFile(context, "${context.packageName}.pipewire.files", file), bytes)
        } finally {
            file.delete()
            folder.delete()
        }
    }

    @Test fun bothUriTypesKeepOnePwFilenameAndIdenticalBytes() = withFile { uri, bytes ->
        val textUri = uri.buildUpon().appendQueryParameter(
            PwDocument.TRANSPORT_PARAMETER, PwDocument.TEXT_TRANSPORT).build()
        assertEquals(PwDocument.MIME_TYPE, context.contentResolver.getType(uri))
        assertEquals("text/plain", context.contentResolver.getType(textUri))
        for (shared in listOf(uri, textUri)) {
            val actual = context.contentResolver.openInputStream(shared)!!.use { it.readBytes() }
            assertArrayEquals(bytes, actual)
            context.contentResolver.query(shared, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)!!.use {
                assertTrue(it.moveToFirst())
                assertEquals("box-layout.pw", it.getString(0))
            }
        }
    }

    @Suppress("DEPRECATION")
    @Test fun defaultMessagesGetsOneReadableFileAttachmentWhenItExcludesPwType() = withFile { uri, bytes ->
        val sms = Telephony.Sms.getDefaultSmsPackage(context)
        assumeNotNull(sms)
        assumeTrue(Intent(Intent.ACTION_SEND).setType(PwDocument.MIME_TYPE)
            .setPackage(sms).resolveActivity(context.packageManager) == null)
        assumeNotNull(Intent(Intent.ACTION_SEND).setType("text/plain")
            .setPackage(sms).resolveActivity(context.packageManager))
        val chooser = PwShareIntent.chooser(context, uri, "box-layout.pw")
        val options = chooser.getParcelableArrayExtra(Intent.EXTRA_INITIAL_INTENTS)
        assertNotNull("Messages compatibility option must be present", options)
        assertEquals(1, options!!.size)
        val messages = options.single() as Intent
        assertEquals(sms, messages.component!!.packageName)
        assertEquals("text/plain", messages.type)
        assertEquals(Intent.ACTION_SEND, messages.action)
        val stream = messages.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)!!
        assertEquals(messages.type, context.contentResolver.getType(stream))
        assertEquals(1, messages.clipData!!.itemCount)
        assertEquals(stream, messages.clipData!!.getItemAt(0).uri)
        assertTrue(messages.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0)
        assertFalse(messages.hasExtra(Intent.EXTRA_TEXT))
        assertFalse(messages.hasExtra(Intent.EXTRA_SUBJECT))
        assertFalse(messages.hasExtra(Intent.EXTRA_TITLE))
        assertArrayEquals(bytes, context.contentResolver.openInputStream(stream)!!.use { it.readBytes() })
    }
}
