import Bit_Pattern
import Byte
import CRC
import Testing

@Suite
struct `CRC Tests` {}

extension `CRC Tests` {
    static let digits = Array("123456789".utf8)

    @Test
    func `the CRC-32 of the nine digits is the published check value`() {
        #expect(CRC<UInt32>.checksum(Self.digits, .v42) == 0xCBF4_3926)
        #expect(CRC<UInt32>.checksum(Self.digits.map(Byte.init(bitPattern:)), .v42) == 0xCBF4_3926)
    }

    @Test
    func `empty input leaves the starting state`() {
        let start = CRC<UInt32>(.v42)
        var crc = start
        crc.update([UInt8]())

        #expect(crc == start)
        #expect(crc.value == 0)
        #expect(CRC<UInt32>.checksum([Byte](), .v42) == 0)
    }

    @Test
    func `every split of a text gives the value of the whole`() {
        let text = Array("The quick brown fox jumps over the lazy dog".utf8)
        let whole = CRC<UInt32>.checksum(text, .v42)

        #expect(whole == 0x414F_A339)
        for first in 0...text.count {
            for second in first...text.count {
                var crc = CRC<UInt32>(.v42)
                crc.update(text[..<first])
                crc.update(text[first..<second].map(Byte.init(bitPattern:)))
                crc.update(text[second...])
                #expect(crc.value == whole)
            }
        }
    }

    @Test
    func `the value can be read between two pieces`() {
        var crc = CRC<UInt32>(.v42)
        crc.update(Self.digits.prefix(4))

        #expect(crc.value == CRC<UInt32>.checksum(Self.digits.prefix(4), .v42))
        crc.update(Self.digits.dropFirst(4))
        #expect(crc.value == 0xCBF4_3926)
    }

    @Test
    func `a value goes on where it was read`() throws {
        let sets: [CRC<UInt32>.Parameters?] = [
            .v42,
            CRC<UInt32>.Parameters(polynomial: 0x1EDC_6F41, input: .lsb, output: .lsb, initial: .max, final: .max),
            CRC<UInt32>.Parameters(polynomial: 0x04C1_1DB7, input: .msb, output: .msb, initial: .max, final: 0),
            CRC<UInt32>.Parameters(polynomial: 0x04C1_1DB7, input: .lsb, output: .msb, initial: .max, final: 0x1234),
            CRC<UInt32>.Parameters(width: 24, polynomial: 0x86_4CFB, input: .msb, output: .msb, initial: 0xB7_04CE, final: 0),
            CRC<UInt32>.Parameters(width: 5, polynomial: 0x05, input: .lsb, output: .lsb, initial: 0x1F, final: 0x1F),
        ]
        for set in sets {
            let parameters = try #require(set)
            for split in 0...Self.digits.count {
                let first = CRC<UInt32>.checksum(Self.digits[..<split], parameters)
                var crc = CRC<UInt32>(parameters, resuming: first)
                #expect(crc.value == first)
                crc.update(Self.digits[split...])
                #expect(crc.value == CRC<UInt32>.checksum(Self.digits, parameters))
            }
        }
    }
}

extension `CRC Tests` {
    @Test
    func `bytes of a sequence without one stretch give the published check value`() {
        let bytes = AnySequence(Self.digits.map(Byte.init(bitPattern:)))

        #expect(CRC<UInt32>.checksum(bytes, .v42) == 0xCBF4_3926)
    }

    @Test
    func `bytes in one stretch give what they give one by one`() throws {
        try compare(CRC<UInt8>.Parameters(width: 5, polynomial: 0x05, input: .lsb, output: .lsb, initial: 0x1F, final: 0x1F))
        try compare(CRC<UInt8>.Parameters(polynomial: 0x07, input: .msb, output: .msb, initial: 0, final: 0))
        try compare(CRC<UInt16>.Parameters(polynomial: 0x1021, input: .msb, output: .msb, initial: .max, final: 0))
        try compare(CRC<UInt32>.Parameters.v42)
        try compare(CRC<UInt32>.Parameters(polynomial: 0x04C1_1DB7, input: .msb, output: .msb, initial: .max, final: 0))
        try compare(
            CRC<UInt64>.Parameters(polynomial: 0x42F0_E1EB_A9EA_3693, input: .lsb, output: .lsb, initial: .max, final: 0)
        )
        try compare(
            CRC<UInt64>.Parameters(polynomial: 0x42F0_E1EB_A9EA_3693, input: .msb, output: .msb, initial: .max, final: 0)
        )
        try compare(
            CRC<UInt128>.Parameters(polynomial: 0x42F0_E1EB_A9EA_3693, input: .lsb, output: .lsb, initial: .max, final: 0)
        )
    }

    private func compare<Register>(_ set: CRC<Register>.Parameters?) throws {
        let parameters = try #require(set)
        let bytes = (0..<64).map { UInt8(truncatingIfNeeded: $0 &* 167 &+ 13) }
        for start in 0..<9 {
            for end in start...bytes.count {
                let piece = bytes[start..<end]
                let oneByOne = CRC.checksum(AnySequence(piece), parameters)
                #expect(CRC.checksum(piece, parameters) == oneByOne)
                #expect(CRC.checksum(piece.map(Byte.init(bitPattern:)), parameters) == oneByOne)
            }
        }
    }
}
