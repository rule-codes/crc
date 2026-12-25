#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Bit_Pattern
    import CRC
    import Testing

    extension Allocations {
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let polynomial: Swift.UInt32 = 0x04C1_1DB7
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let digits = Swift.Array("123456789".utf8)

        @Test
        func `CRC.Parameters.init(width:polynomial:input:output:initial:final:) by hand`() {
            Self.record("CRC.Parameters.init(width:polynomial:input:output:initial:final:)", expected: 1) {
                Benchmark.consume(
                    CRC<Swift.UInt32>.Parameters(
                        polynomial: Self.polynomial,
                        input: .lsb,
                        output: .lsb,
                        initial: .max,
                        final: .max
                    )
                )
            }
        }

        @Test
        func `CRC.init(_:) by hand`() {
            let parameters = CRC<Swift.UInt32>.Parameters.v42
            Self.record("CRC.init(_:)", expected: 0) {
                Benchmark.consume(CRC<Swift.UInt32>(parameters))
            }
        }

        @Test
        func `CRC.init(_:resuming:) by hand`() {
            let parameters = CRC<Swift.UInt32>.Parameters.v42
            Self.record("CRC.init(_:resuming:)", expected: 0) {
                Benchmark.consume(CRC<Swift.UInt32>(parameters, resuming: Self.polynomial))
            }
        }

        @Test
        func `CRC.value by hand`() {
            let crc = CRC<Swift.UInt32>(.v42)
            Self.record("CRC.value", expected: 0) {
                Benchmark.consume(crc.value)
            }
        }

        @Test
        func `CRC.update(_:) by hand`() {
            let start = CRC<Swift.UInt32>(.v42)
            Self.record("CRC.update(_:)", expected: 0) {
                var crc = start
                crc.update(Self.digits)
                Benchmark.consume(crc.value)
            }
        }

        @Test
        func `CRC.checksum(_:_:) by hand`() {
            let parameters = CRC<Swift.UInt32>.Parameters.v42
            Self.record("CRC.checksum(_:_:)", expected: 0) {
                Benchmark.consume(CRC<Swift.UInt32>.checksum(Self.digits, parameters))
            }
        }
    }
#endif
