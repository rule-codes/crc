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
}
