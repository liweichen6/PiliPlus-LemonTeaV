// Android's two small holders for the JVM tests, which Media3's MP4 reader
// can't do without: the mock `android.jar` gives null and 0 for all of them.
package android.util

class Pair<F, S>(@JvmField val first: F, @JvmField val second: S) {
    companion object {
        @JvmStatic
        fun <A, B> create(a: A, b: B) = Pair(a, b)
    }
}

class SparseArray<E>(@Suppress("UNUSED_PARAMETER") capacity: Int) {
    constructor() : this(0)

    private val items = java.util.TreeMap<Int, E>()

    fun get(key: Int): E? = items[key]

    fun get(key: Int, other: E): E = items[key] ?: other

    fun put(key: Int, value: E) {
        items[key] = value
    }

    fun append(key: Int, value: E) = put(key, value)

    fun remove(key: Int) {
        items.remove(key)
    }

    fun delete(key: Int) = remove(key)

    fun removeAt(index: Int) = remove(keyAt(index))

    fun clear() = items.clear()

    fun size() = items.size

    fun keyAt(index: Int): Int = items.keys.elementAt(index)

    fun valueAt(index: Int): E = items.values.elementAt(index)

    fun indexOfKey(key: Int): Int = items.keys.indexOf(key)
}
