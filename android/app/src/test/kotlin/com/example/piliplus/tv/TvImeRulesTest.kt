package com.example.piliplus.tv

import org.junit.Assert.assertEquals
import org.junit.Test

/** The keyboard proxy's editor type (docs/tv/PLAN.md, M19.3), on the JVM. */
class TvImeRulesTest {
    @Test
    fun theGatesTypeNullBecomesATextEditor() {
        // 回复 on `<physical-tv>`: TYPE_NULL, NO_FULLSCREEN | ACTION_NONE (a
        // new line), so a multi-line text editor.
        assertEquals(
            TvImeRules.TYPE_CLASS_TEXT or TvImeRules.TYPE_TEXT_FLAG_MULTI_LINE,
            TvImeRules.editorType(0x0, 0x2000001),
        )
        // 发弹幕: ACTION_SEND, a one-line text editor.
        assertEquals(TvImeRules.TYPE_CLASS_TEXT, TvImeRules.editorType(0x0, 0x2000004))
        // ACTION_DONE, and no action at all.
        assertEquals(TvImeRules.TYPE_CLASS_TEXT, TvImeRules.editorType(0x0, 0x2000006))
        assertEquals(TvImeRules.TYPE_CLASS_TEXT, TvImeRules.editorType(0x0, 0x0))
    }

    @Test
    fun aTypeFlutterSetStaysAsItIs() {
        // The search field seen on 2026-11-28: TYPE_CLASS_TEXT | AUTO_CORRECT.
        assertEquals(0x8001, TvImeRules.editorType(0x8001, 0x2000006))
        // A number field and a multi-line one.
        assertEquals(0x2, TvImeRules.editorType(0x2, 0x2000006))
        assertEquals(0x20001, TvImeRules.editorType(0x20001, 0x2000001))
    }
}
