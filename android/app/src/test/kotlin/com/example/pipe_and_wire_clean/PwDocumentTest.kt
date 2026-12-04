package com.example.pipe_and_wire_clean

import java.io.ByteArrayInputStream
import java.nio.charset.CharacterCodingException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class PwDocumentTest {
    @Test fun readsNamedUtf8ProjectWithoutChangingItsContents() {
        val text = "{\"format\":\"pipe-and-wire\",\"name\":\"Rack ½\"}"
        assertEquals(text, PwDocument.read("box-layout.PW", ByteArrayInputStream(text.toByteArray(Charsets.UTF_8))))
    }

    @Test fun rejectsOtherExtensionsAndEmptyFiles() {
        assertThrows(IllegalArgumentException::class.java) {
            PwDocument.read("document.pdf", ByteArrayInputStream(byteArrayOf(1)))
        }
        assertThrows(IllegalArgumentException::class.java) {
            PwDocument.read("empty.pw", ByteArrayInputStream(byteArrayOf()))
        }
    }

    @Test fun oversizedStreamsAreBoundedBeforeImport() {
        val source = ByteArrayInputStream(ByteArray(PwDocument.MAX_BYTES * 2) { 65 })
        assertThrows(IllegalArgumentException::class.java) { PwDocument.read("large.pw", source) }
        assertEquals(PwDocument.MAX_BYTES - 1, source.available())
    }

    @Test fun rejectsBrokenUtf8InsteadOfSilentlyChangingData() {
        assertThrows(CharacterCodingException::class.java) {
            PwDocument.read("broken.pw", ByteArrayInputStream(byteArrayOf(0xc3.toByte(), 0x28)))
        }
    }
}
