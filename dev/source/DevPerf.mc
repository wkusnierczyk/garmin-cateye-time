import Toybox.Lang;


// The face's cost on the watch (#10; playbook, reference/performance.md): the time each update
// takes, as a histogram per kind of update rather than a list of samples, so that a day of some
// 30,000 updates is a fixed LENGTH bytes, one ByteArray stored as one value (Dev). Pure, and
// tested in dev/source/tests/DevPerfTest.mc.
//
// A histogram is BUCKETS counts of milliseconds, then the largest and the sum: 0 to 15 ms a
// bucket each, then four to an octave (16-19, 20-23, 24-27, 28-31, 32-39, ... 1536-2047), and the
// last 2048 ms and more. A percentile is shown as its bucket's top (27 for 24-27), or as the
// largest when that is lower or the bucket is the last: up to a quarter too high, never too low.
// The mean is truncated to whole ms.
//
// In bytes, little-endian: a count in 4 bytes, the largest in 4 and the sum in 4.
module DevPerf {

    // The histograms, in this order in the ByteArray.
    enum {
        AWAKE,      // an update of the woken scene, the whole of Face.onUpdate
        LOW,        // an update in low power: the always-on scene, or on MIP the awake face (issue #61)
        OFF,        // an update with the display off, where the face draws nothing
        BUILD,      // the update that makes the scene (Scene), the first after a start or a change
        HISTS
    }

    // A histogram's bytes: BUCKETS counts of 4 bytes, then its largest (4) and its sum (4).
    // Enums, not constants: a constant is looked up where it is used, an enum written in.
    enum { LINEAR = 16, OCTAVES = 7, BUCKETS = 45, MAX = 180, SUM = 184, SIZE = 188 }
    enum { LENGTH = 752 }

    // What a histogram's figures are, in figures(): how many, the median and the 95th
    // percentile as shown (see above; 0 for none), the largest, the mean, and the seconds in all.
    enum { N, P50, P95, TOP, MEAN, SECONDS, FIGS }

    function empty() as ByteArray {
        return new [LENGTH]b;
    }

    // Histogram h's bytes, SIZE of them, then the save's generation in 4: what Dev stores as one
    // value, PART bytes.
    enum { PART = 192 }

    function part(perf as ByteArray, h as Number, generation as Number) as ByteArray {
        var out = perf.slice(h * SIZE, (h + 1) * SIZE);
        out.addAll(new [4]b);
        set(out, SIZE, 4, generation);
        return out;
    }

    // The histograms from their parts, or null unless there are HISTS of PART bytes each, every
    // one of the given generation: a save cut short leaves parts of two.
    function join(parts as Array<ByteArray>, generation as Number) as ByteArray? {
        if (parts.size() != HISTS) {
            return null;
        }
        var perf = []b;
        for (var h = 0; h < HISTS; h++) {
            var part = parts[h];
            if (part.size() != PART || get(part, SIZE, 4) != generation) {
                return null;
            }
            perf.addAll(part.slice(0, SIZE));
        }
        return perf;
    }

    // The number of `bytes` bytes at `at`, little-endian.
    function get(perf as ByteArray, at as Number, bytes as Number) as Number {
        var v = 0;
        for (var i = at + bytes - 1; i >= at; i--) {
            v = (v << 8) | perf[i];
        }
        return v;
    }

    function set(perf as ByteArray, at as Number, bytes as Number, v as Number) as Void {
        for (var i = at; i < at + bytes; i++) {
            perf[i] = v & 255;
            v = v >> 8;
        }
    }

    // The bucket of a time in milliseconds, 0 or more.
    function bucket(ms as Number) as Number {
        if (ms < LINEAR) {
            return ms;
        }
        // ms in [2^k, 2^(k+1)), k 4 or more: the quarter of that octave it is in.
        var k = 4;
        while ((ms >> (k + 1)) > 0 && k < LINEAR) {
            k++;
        }
        var b = LINEAR + (k - 4) * 4 + ((ms >> (k - 2)) & 3);
        return b < BUCKETS - 1 ? b : BUCKETS - 1;
    }

    // The largest time a bucket holds; the last bucket's has no bound, and is -1.
    function top(b as Number) as Number {
        if (b < LINEAR) {
            return b;
        }
        if (b >= BUCKETS - 1) {
            return -1;
        }
        var k = 4 + (b - LINEAR) / 4;
        var quarter = (b - LINEAR) % 4;
        return ((5 + quarter) << (k - 2)) - 1;
    }

    // A bucket's count.
    function count(perf as ByteArray, h as Number, b as Number) as Number {
        return get(perf, h * SIZE + 4 * b, 4);
    }

    function add(perf as ByteArray, h as Number, ms as Number) as Void {
        if (ms < 0) {
            ms = 0;
        }
        var at = h * SIZE;
        var b = at + 4 * bucket(ms);
        set(perf, b, 4, get(perf, b, 4) + 1);
        set(perf, at + SUM, 4, get(perf, at + SUM, 4) + ms);
        if (ms > get(perf, at + MAX, 4)) {
            set(perf, at + MAX, 4, ms);
        }
    }

    // A histogram's figures, FIGS numbers in the order of the enum above.
    function figures(perf as ByteArray, h as Number) as Array<Number> {
        var at = h * SIZE;
        var max = get(perf, at + MAX, 4);
        var sum = get(perf, at + SUM, 4);
        var n = 0;
        for (var b = 0; b < BUCKETS; b++) {
            n += count(perf, h, b);
        }
        var out = [n, 0, 0, max, n > 0 ? sum / n : 0, sum / 1000] as Array<Number>;
        var half = (n + 1) / 2;
        var most = (n * 95 + 99) / 100;
        var seen = 0;
        for (var b = 0; b < BUCKETS && seen < most; b++) {
            seen += count(perf, h, b);
            var shown = top(b);
            if (shown < 0 || shown > max) {
                shown = max;
            }
            if (seen >= half) {
                out[P50] = shown;
                // Taken: never again.
                half = n + 1;
            }
            if (seen >= most) {
                out[P95] = shown;
            }
        }
        return out;
    }

}
