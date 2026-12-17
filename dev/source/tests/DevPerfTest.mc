using Toybox.Test;

import Toybox.Lang;


// The histograms of DevPerf: their buckets, and the figures read back from them.
(:test)
class DevPerfTest {

    // Every time lands in the bucket whose top is at or above it, and above the previous one's.
    (:test)
    static function everyTimeLandsInTheBucketThatHoldsIt(logger as Test.Logger) as Boolean {
        for (var ms = 0; ms < 3000; ms++) {
            var b = DevPerf.bucket(ms);
            var top = DevPerf.top(b);
            if (b < DevPerf.BUCKETS - 1) {
                Test.assertMessage(top >= ms, ms + " ms is at most its bucket's top " + top);
            } else {
                Test.assertMessage(ms >= 2048, ms + " ms is in the last bucket only from 2048");
            }
            if (b > 0) {
                Test.assertMessage(DevPerf.top(b - 1) < ms, ms + " ms is above the previous bucket");
            }
        }
        return true;
    }

    (:test)
    static function theBucketsAreLinearToFifteenThenFourAnOctave(logger as Test.Logger) as Boolean {
        Test.assertEqual(DevPerf.bucket(15), 15);
        Test.assertEqual(DevPerf.bucket(16), 16);
        Test.assertEqual(DevPerf.top(16), 19);
        Test.assertEqual(DevPerf.top(19), 31);
        Test.assertEqual(DevPerf.top(20), 39);
        Test.assertEqual(DevPerf.top(DevPerf.BUCKETS - 2), 2047);
        Test.assertEqual(DevPerf.bucket(2047), DevPerf.BUCKETS - 2);
        Test.assertEqual(DevPerf.bucket(100000), DevPerf.BUCKETS - 1);
        return true;
    }

    // A hundred updates of 1 to 100 ms: the median shown as its bucket's top, the 95th
    // percentile too, the largest and the mean exact. Another histogram is untouched.
    (:test)
    static function theFiguresAreReadBack(logger as Test.Logger) as Boolean {
        var perf = DevPerf.empty();
        for (var ms = 1; ms <= 100; ms++) {
            DevPerf.add(perf, DevPerf.LOW, ms);
        }
        var f = DevPerf.figures(perf, DevPerf.LOW);
        Test.assertEqual(f[DevPerf.N], 100);
        // The 50th of 100 is 50 ms, in 48-55.
        Test.assertEqual(f[DevPerf.P50], 55);
        // The 95th is 95 ms, in 80-95.
        Test.assertEqual(f[DevPerf.P95], 95);
        Test.assertEqual(f[DevPerf.TOP], 100);
        Test.assertEqual(f[DevPerf.MEAN], 50);
        Test.assertEqual(f[DevPerf.SECONDS], 5);
        Test.assertEqual(DevPerf.figures(perf, DevPerf.AWAKE)[DevPerf.N], 0);
        Test.assertEqual(DevPerf.figures(perf, DevPerf.BUILD)[DevPerf.N], 0);
        return true;
    }

    // A percentile is never shown above the largest, and the last bucket shows the largest.
    (:test)
    static function aPercentileIsNeverAboveTheLargest(logger as Test.Logger) as Boolean {
        var perf = DevPerf.empty();
        DevPerf.add(perf, DevPerf.AWAKE, 33);
        var f = DevPerf.figures(perf, DevPerf.AWAKE);
        Test.assertEqual(f[DevPerf.P50], 33);
        Test.assertEqual(f[DevPerf.P95], 33);
        DevPerf.add(perf, DevPerf.BUILD, 5000);
        DevPerf.add(perf, DevPerf.BUILD, 6000);
        f = DevPerf.figures(perf, DevPerf.BUILD);
        Test.assertEqual(f[DevPerf.P50], 6000);
        Test.assertEqual(f[DevPerf.TOP], 6000);
        Test.assertEqual(DevPerf.figures(perf, DevPerf.OFF)[DevPerf.P50], 0);
        return true;
    }

    // Each histogram is stored as a value of its own, PART bytes with the save's generation, and
    // joined back whole only when every part is of the generation asked for.
    (:test)
    static function thePartsJoinBackWhole(logger as Test.Logger) as Boolean {
        var perf = DevPerf.empty();
        for (var h = 0; h < DevPerf.HISTS; h++) {
            for (var ms = 0; ms < 50 * (h + 1); ms += 7) {
                DevPerf.add(perf, h, ms);
            }
        }
        var parts = [] as Array<ByteArray>;
        for (var h = 0; h < DevPerf.HISTS; h++) {
            var part = DevPerf.part(perf, h, 7);
            Test.assertEqual(part.size(), DevPerf.PART);
            Test.assertMessage(part.size() <= 372, "a stored value is at most a 372-byte page");
            parts.add(part);
        }
        var joined = DevPerf.join(parts, 7) as ByteArray;
        Test.assertEqual(joined.size(), DevPerf.LENGTH);
        for (var i = 0; i < DevPerf.LENGTH; i++) {
            Test.assertEqual(joined[i], perf[i]);
        }
        Test.assert(DevPerf.join(parts, 8) == null);
        Test.assert(DevPerf.join(parts.slice(0, DevPerf.HISTS - 1), 7) == null);
        parts[2] = DevPerf.part(perf, 2, 6);
        Test.assert(DevPerf.join(parts, 7) == null);
        parts[2] = parts[1].slice(0, DevPerf.PART - 1);
        Test.assert(DevPerf.join(parts, 7) == null);
        return true;
    }

    // A day of always-on, some 25,000 updates, counts past two bytes.
    (:test)
    static function countsGoPastTwoBytes(logger as Test.Logger) as Boolean {
        var perf = DevPerf.empty();
        DevPerf.set(perf, DevPerf.OFF * DevPerf.SIZE, 4, 65535);
        DevPerf.add(perf, DevPerf.OFF, 0);
        Test.assertEqual(DevPerf.figures(perf, DevPerf.OFF)[DevPerf.N], 65536);
        return true;
    }

}
