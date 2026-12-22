package com.example.piliplus.tv.ripper

import java.io.File

/**
 * The thread ripper's fixtures in test/fixtures/, shared with the Dart tests
 * (M18.5), read with a small JSON reader so the JVM tests need no library.
 */
object TvRipperFixtures {
    /** The fixture [name], found from the working folder up (`android/app` under Gradle). */
    fun read(name: String): Any? {
        var dir: File? = File(System.getProperty("user.dir")).absoluteFile
        while (dir != null) {
            val file = File(dir, "test/fixtures/$name")
            if (file.isFile) return parse(file.readText())
            dir = dir.parentFile
        }
        error("test/fixtures/$name not found from ${System.getProperty("user.dir")}")
    }

    /** JSON: objects as maps in their order, arrays as lists, numbers as Long or Double. */
    fun parse(text: String): Any? {
        val reader = Reader(text)
        val value = reader.value()
        reader.space()
        require(reader.at == text.length) { "JSON: trailing text at ${reader.at}" }
        return value
    }

    private class Reader(val s: String) {
        var at = 0

        fun space() {
            while (at < s.length && s[at].isWhitespace()) at++
        }

        private fun expect(c: Char) {
            space()
            require(at < s.length && s[at] == c) { "JSON: '$c' expected at $at" }
            at++
        }

        fun value(): Any? {
            space()
            require(at < s.length) { "JSON: value expected at $at" }
            return when (val c = s[at]) {
                '{' -> obj()
                '[' -> array()
                '"' -> string()
                't' -> word("true", true)
                'f' -> word("false", false)
                'n' -> word("null", null)
                else -> if (c == '-' || c.isDigit()) number() else error("JSON: bad value at $at")
            }
        }

        private fun word(word: String, value: Any?): Any? {
            require(s.startsWith(word, at)) { "JSON: '$word' expected at $at" }
            at += word.length
            return value
        }

        private fun obj(): Map<String, Any?> {
            expect('{')
            val map = LinkedHashMap<String, Any?>()
            space()
            if (s[at] == '}') {
                at++
                return map
            }
            while (true) {
                space()
                val key = string()
                expect(':')
                map[key] = value()
                space()
                if (s[at] == ',') {
                    at++
                } else {
                    expect('}')
                    return map
                }
            }
        }

        private fun array(): List<Any?> {
            expect('[')
            val list = ArrayList<Any?>()
            space()
            if (s[at] == ']') {
                at++
                return list
            }
            while (true) {
                list.add(value())
                space()
                if (s[at] == ',') {
                    at++
                } else {
                    expect(']')
                    return list
                }
            }
        }

        private fun string(): String {
            expect('"')
            val out = StringBuilder()
            while (true) {
                val c = s[at++]
                when (c) {
                    '"' -> return out.toString()
                    '\\' -> {
                        when (val e = s[at++]) {
                            '"', '\\', '/' -> out.append(e)
                            'b' -> out.append('\b')
                            'f' -> out.append('\u000c')
                            'n' -> out.append('\n')
                            'r' -> out.append('\r')
                            't' -> out.append('\t')
                            'u' -> {
                                out.append(s.substring(at, at + 4).toInt(16).toChar())
                                at += 4
                            }
                            else -> error("JSON: bad escape at $at")
                        }
                    }
                    else -> out.append(c)
                }
            }
        }

        private fun number(): Any {
            val start = at
            while (at < s.length && (s[at].isDigit() || s[at] in "+-.eE")) at++
            val text = s.substring(start, at)
            return if (text.any { it in ".eE" }) text.toDouble() else text.toLong()
        }
    }
}

@Suppress("UNCHECKED_CAST")
internal fun Any?.asMap() = this as Map<String, Any?>

@Suppress("UNCHECKED_CAST")
internal fun Any?.asList() = this as List<Any?>

internal fun Any?.asLong() = (this as Number).toLong()

internal fun Any?.asInt() = (this as Number).toInt()

internal fun Any?.asDouble() = (this as Number).toDouble()
