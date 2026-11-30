import Foundation
import Testing
@testable import ZTronDSPCore
import ZTronDSPTesting

/// The median-network generator (WP-528).
@Suite("Median network")
struct MedianNetworkTests {
    @Test func everyZeroOneInputPutsTheMedianOnItsLane() throws {
        // The 0–1 principle: a network that selects the median of every input of zeros and
        // ones selects it for every input. Exhaustive for k ≤ 15.
        for count in stride(from: 1, through: 15, by: 2) {
            let network = try MedianNetwork(count: count)
            var failures = 0
            for pattern in 0 ..< (1 << count) {
                var lanes = (0 ..< count).map { Float((pattern >> $0) & 1) }
                let ones = pattern.nonzeroBitCount
                if network.median(of: &lanes) != (ones > count / 2 ? 1 : 0) { failures += 1 }
            }
            #expect(failures == 0, "\(count) lanes: \(failures) of \(1 << count) patterns")
            #expect(network.medianLane == count / 2 && network.count == count)
        }
    }

    @Test func randomDataGivesTheSortedMiddle() throws {
        var generator = SeededGenerator(seed: 28)
        for count in stride(from: 1, through: 63, by: 2) {
            let network = try MedianNetwork(count: count)
            for round in 0 ..< 200 {
                // Ties, negative values and wide ranges included.
                var lanes = (0 ..< count).map { _ in round % 3 == 0 ? Float(Int(generator.nextUnit() * 5)) : Float(generator.nextGaussian() * 1e3) }
                let expected = lanes.sorted()[count / 2]
                #expect(network.median(of: &lanes) == expected, "\(count) lanes, round \(round)")
            }
        }
        let large = try MedianNetwork(count: 255)
        var lanes = (0 ..< 255).map { Float(($0 * 97) % 255) }
        #expect(large.median(of: &lanes) == 127)
    }

    @Test func theNetworkIsPrunedToWhatTheMedianNeeds() throws {
        for count in [3, 5, 7, 9, 17, 31] {
            let network = try MedianNetwork(count: count)
            let full = MedianNetwork.sorting(count)
            #expect(network.exchanges.count < full.count || count == 3, "\(count) lanes: \(network.exchanges.count) of \(full.count) exchanges")
            #expect(network.exchanges.allSatisfy { $0.low < $0.high && $0.low >= 0 && $0.high < count })
            // Pruning is idempotent: the pruned network, pruned again, keeps every exchange. It is not minimal
            // (theExchangesThatCanBeDroppedOneAtATimeAreCounted).
            #expect(MedianNetwork.pruned(network.exchanges, keeping: network.medianLane) == network.exchanges, "pruning is idempotent")
        }
        #expect(try MedianNetwork(count: 1).exchanges.isEmpty)
        #expect(try MedianNetwork(count: 3).exchanges.count == 3)
        #expect(try MedianNetwork(count: 5).exchanges.count <= 9 && MedianNetwork(count: 9).exchanges.count <= 26)
        // The full network sorts.
        var generator = SeededGenerator(seed: 5)
        for count in [2, 6, 11, 40] {
            var values = (0 ..< count).map { _ in Float(generator.nextGaussian()) }
            let sorted = values.sorted()
            for exchange in MedianNetwork.sorting(count) where values[exchange.high] < values[exchange.low] { values.swapAt(exchange.low, exchange.high) }
            #expect(values == sorted)
        }
    }

    /// B-12: pruning keeps every exchange on a path to the median's lane, not only those the median needs. Every 0–1
    /// input is run bit-parallel, 64 inputs to a word: a lane is the mask of the inputs whose value on it is 1, and an
    /// exchange puts the AND of its two lanes on `low` and the OR on `high`. The median of an input is 1 when more than
    /// half of its bits are 1.
    @Test func theExchangesThatCanBeDroppedOneAtATimeAreCounted() throws {
        var kept: [Int] = [], droppable: [Int] = [], dropped: [Int: [[Int]]] = [:]
        for count in stride(from: 3, through: 15, by: 2) {
            let network = try MedianNetwork(count: count)
            let words = max(1, (1 << count) / 64), patterns = (1 << count) - 1
            let lanes: [[UInt64]] = (0 ..< words).map { word in
                (0 ..< count).map { lane in
                    (0 ..< 64).reduce(UInt64(0)) { mask, bit in ((word * 64 + bit) >> lane) & 1 == 1 ? mask | (1 << UInt64(bit)) : mask }
                }
            }
            let medians: [UInt64] = (0 ..< words).map { word in
                (0 ..< 64).reduce(UInt64(0)) { mask, bit in
                    ((word * 64 + bit) & patterns).nonzeroBitCount > count / 2 ? mask | (1 << UInt64(bit)) : mask
                }
            }
            /// Whether `exchanges` put the median of every 0–1 input on the median's lane.
            func isRight(_ exchanges: [MedianNetwork.Exchange]) -> Bool {
                for word in 0 ..< words {
                    var values = lanes[word]
                    for exchange in exchanges {
                        let low = values[exchange.low], high = values[exchange.high]
                        values[exchange.low] = low & high
                        values[exchange.high] = low | high
                    }
                    if values[network.medianLane] != medians[word] { return false }
                }
                return true
            }
            #expect(isRight(network.exchanges), "\(count) lanes: the pruned network gives the median of every 0–1 input")
            let spare = network.exchanges.indices.filter { index in
                var without = network.exchanges
                without.remove(at: index)
                return isRight(without)
            }
            kept.append(network.exchanges.count)
            droppable.append(spare.count)
            dropped[count] = spare.map { [network.exchanges[$0].low, network.exchanges[$0].high] }
        }
        #expect(kept == [3, 8, 14, 24, 32, 39, 49], "exchanges kept for 3 … 15 lanes")
        #expect(droppable == [0, 1, 0, 5, 5, 1, 0], "exchanges that can be dropped one at a time")
        #expect(dropped[5] == [[0, 4]])
        #expect(dropped[9]?.sorted { ($0[0], $0[1]) < ($1[0], $1[1]) } == [[0, 8], [1, 2], [2, 4], [3, 5], [5, 6]])
        print("measured B-12: exchanges kept for 3 … 15 lanes \(kept), droppable one at a time \(droppable); (low, high) \(dropped.sorted { $0.key < $1.key }.map { "\($0.key) lanes: \($0.value)" }.joined(separator: "; "))")
    }

    @Test func aCountThatHasNoMedianLaneIsRefused() {
        for count in [0, -1, 2, 16, 257] {
            #expect(throws: DSPError.self) { _ = try MedianNetwork(count: count) }
        }
        #expect(throws: Never.self) { _ = try MedianNetwork(count: 255) }
        #expect((try? MedianNetwork(count: 7)) == (try? MedianNetwork(count: 7)), "a value: equal counts give equal networks")
    }

    @Test func theMedianOfEveryStressSignalIsTheSortedMiddle() throws {
        // Stability register row 16 (`Docs/Numerics/median-network.md`): there is no arithmetic
        // in the network, so what is asked of it is to be a network: on ties, on values at the
        // ends of the range and on values below the normal range, as on any other input.
        for count in [3, 5, 9, 17, 31, 63] {
            let network = try MedianNetwork(count: count)
            for signal in StressFixture.signals(count: 2_048) {
                var start = 0
                var wrong = 0
                while start + count <= signal.samples.count {
                    var lanes = Array(signal.samples[start ..< (start + count)])
                    let expected = lanes.sorted()[count / 2]
                    if network.median(of: &lanes) != expected { wrong += 1 }
                    start += max(count / 2, 1)
                }
                #expect(wrong == 0, "\(count) lanes over \(signal.name): \(wrong) windows whose median is not the sorted middle")
            }
            // Zeros of both signs are one number: whichever the network leaves on the lane, it is zero.
            var zeros = (0 ..< count).map { $0 % 2 == 0 ? Float(0) : -Float(0) }
            #expect(network.median(of: &zeros) == 0)
            // A value between two runs of ties.
            var steps = [Float](repeating: -1, count: count / 2) + [0.25] + [Float](repeating: 1, count: count / 2)
            #expect(network.median(of: &steps) == 0.25)
        }
    }
}
