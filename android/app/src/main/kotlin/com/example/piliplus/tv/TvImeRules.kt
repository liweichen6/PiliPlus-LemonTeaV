package com.example.piliplus.tv

/**
 * The editor type the keyboard proxy gives Android (docs/tv/PLAN.md, M19.3),
 * as plain numbers so the JVM tests need no Android classes.
 *
 * Flutter's soft-keyboard gate is a custom text input control, and while one
 * is installed Flutter configures the platform's text input as
 * `TextInputType.none`. Restoring the platform control doesn't send the
 * configuration again, and Android's engine ignores `TextInput.updateConfig`,
 * so a field that took focus behind the gate keeps `none`. Flutter then
 * answers with `TYPE_NULL` and a full input connection. Gboard, given
 * `TYPE_NULL`, sends key events only: English letters reach the field, and
 * pinyin never composes. That was 回复's and 发弹幕's editor on
 * `<physical-tv>` (`inputType=0x0`, 2026-11-30). The proxy is focused only
 * while the keyboard is open for a text field, so it's a text editor.
 */
object TvImeRules {
    const val TYPE_NULL = 0
    const val TYPE_CLASS_TEXT = 0x1
    const val TYPE_TEXT_FLAG_MULTI_LINE = 0x20000
    const val IME_MASK_ACTION = 0xff
    const val IME_ACTION_NONE = 0x1

    /**
     * [inputType] as Flutter set it, or text for `TYPE_NULL`: multi-line
     * when the action is none, which Flutter sends for a field whose action
     * is a new line.
     */
    fun editorType(inputType: Int, imeOptions: Int): Int = when {
        inputType != TYPE_NULL -> inputType
        (imeOptions and IME_MASK_ACTION) == IME_ACTION_NONE ->
            TYPE_CLASS_TEXT or TYPE_TEXT_FLAG_MULTI_LINE
        else -> TYPE_CLASS_TEXT
    }
}
