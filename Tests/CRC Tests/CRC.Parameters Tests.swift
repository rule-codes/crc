import Bit_Pattern
import CRC
import Cardinal
import Testing

@Suite
struct `CRC.Parameters Tests` {}

extension `CRC.Parameters Tests` {
    private func check<Register>(_ parameters: CRC<Register>.Parameters?) throws -> Register {
        CRC.checksum(Array("123456789".utf8), try #require(parameters))
    }

    @Test
    func `the CRC-32 of V_42 has the published parameters`() {
        let parameters = CRC<UInt32>.Parameters.v42

        #expect(parameters.width == 32)
        #expect(parameters.polynomial == 0x04C1_1DB7)
        #expect(parameters.initial == .max)
        #expect(parameters.final == .max)
        #expect(
            parameters
                == CRC<UInt32>.Parameters(
                    polynomial: 0x04C1_1DB7,
                    input: .lsb,
                    output: .lsb,
                    initial: .max,
                    final: .max
                )
        )
    }

    @Test
    func `a set equal to another is found where the other was stored`() throws {
        let parameters = try #require(
            CRC<UInt32>.Parameters(polynomial: 0x04C1_1DB7, input: .lsb, output: .lsb, initial: .max, final: .max)
        )

        #expect(Set([parameters]).contains(.v42))
    }

    @Test
    func `published sets of other widths and orders give their check values`() throws {
        #expect(
            try check(CRC<UInt8>.Parameters(polynomial: 0x07, input: .msb, output: .msb, initial: 0, final: 0)) == 0xF4
        )
        #expect(
            try check(CRC<UInt16>.Parameters(polynomial: 0x8005, input: .lsb, output: .lsb, initial: 0, final: 0))
                == 0xBB3D
        )
        #expect(
            try check(CRC<UInt16>.Parameters(polynomial: 0x1021, input: .msb, output: .msb, initial: .max, final: 0))
                == 0x29B1
        )
        #expect(
            try check(
                CRC<UInt32>.Parameters(polynomial: 0x1EDC_6F41, input: .lsb, output: .lsb, initial: .max, final: .max)
            ) == 0xE306_9283
        )
        #expect(
            try check(
                CRC<UInt64>.Parameters(
                    polynomial: 0x42F0_E1EB_A9EA_3693,
                    input: .lsb,
                    output: .lsb,
                    initial: .max,
                    final: .max
                )
            ) == 0x995D_C9BB_DF19_39FA
        )
    }

    @Test
    func `a width below that of the register is counted in its own bits`() throws {
        #expect(
            try check(
                CRC<UInt8>.Parameters(width: 5, polynomial: 0x05, input: .lsb, output: .lsb, initial: 0x1F, final: 0x1F)
            ) == 0x19
        )
        #expect(
            try check(
                CRC<UInt32>.Parameters(
                    width: 24,
                    polynomial: 0x86_4CFB,
                    input: .msb,
                    output: .msb,
                    initial: 0xB7_04CE,
                    final: 0
                )
            ) == 0x21_CF02
        )
    }

    @Test(arguments: [Bit.Order.lsb, .msb])
    func `one bit of width with every coefficient set gives the parity of the bytes`(_ order: Bit.Order) throws {
        let parameters = try #require(
            CRC<UInt8>.Parameters(width: 1, polynomial: 1, input: order, output: order, initial: 0, final: 0)
        )
        for bytes in [[0x00], [0x01], [0x80, 0x03], Array("123456789".utf8)] as [[UInt8]] {
            let ones = bytes.reduce(0) { $0 + $1.nonzeroBitCount }
            #expect(CRC.checksum(bytes, parameters) == UInt8(ones % 2))
        }
    }

    @Test
    func `input and output can have opposite orders`() throws {
        #expect(
            try check(
                CRC<UInt16>.Parameters(width: 12, polynomial: 0x80F, input: .msb, output: .lsb, initial: 0, final: 0)
            ) == 0xDAF
        )
    }

    @Test(arguments: [(0, 1, 0, 0), (9, 1, 0, 0), (5, 0x20, 0, 0), (5, 1, 0x20, 0), (5, 1, 0, 0x20)])
    func `a value that does not fit the width gives no set`(
        _ width: Cardinal,
        _ polynomial: UInt8,
        _ initial: UInt8,
        _ final: UInt8
    ) {
        #expect(
            CRC<UInt8>.Parameters(
                width: width,
                polynomial: polynomial,
                input: .lsb,
                output: .lsb,
                initial: initial,
                final: final
            ) == nil
        )
    }
}
