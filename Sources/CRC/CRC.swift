public import Byte

@frozen public struct CRC<Register: FixedWidthInteger & UnsignedInteger & Sendable>: Hashable {
    public let parameters: Parameters

    @usableFromInline
    var register: Register

    @inlinable
    public init(_ parameters: Parameters) {
        self.parameters = parameters
        self.register = parameters.start
    }

    @inlinable
    public init(_ parameters: Parameters, resuming value: Register) {
        self.parameters = parameters
        self.register = parameters.register(of: value)
    }
}

extension CRC {
    @inlinable
    public var value: Register {
        parameters.value(of: register)
    }

    @inlinable
    public mutating func update(_ bytes: some Swift.Sequence<Byte>) {
        let isDone: Void? = bytes.withContiguousStorageIfAvailable { buffer in
            unsafe update(contiguous: UnsafeRawBufferPointer(buffer))
        }
        if isDone == nil { update(oneByOne: bytes.lazy.map { $0.underlying }) }
    }

    @_disfavoredOverload
    @inlinable
    public mutating func update(_ bytes: some Swift.Sequence<UInt8>) {
        let isDone: Void? = bytes.withContiguousStorageIfAvailable { buffer in
            unsafe update(contiguous: UnsafeRawBufferPointer(buffer))
        }
        if isDone == nil { update(oneByOne: bytes) }
    }

    @inlinable
    mutating func update(oneByOne bytes: some Swift.Sequence<UInt8>) {
        var register = self.register
        switch parameters.input {
        case .lsb:
            for byte in bytes {
                register = parameters.entry(UInt8(truncatingIfNeeded: register) ^ byte) ^ (register >> 8)
            }

        case .msb:
            for byte in bytes {
                let top = UInt8(truncatingIfNeeded: register >> (Register.bitWidth - 8))
                register = parameters.entry(top ^ byte) ^ (register << 8)
            }
        }
        self.register = register
    }

    @inlinable
    mutating func update(contiguous bytes: UnsafeRawBufferPointer) {
        guard Register.bitWidth <= 64, bytes.count >= 8 else {
            unsafe update(oneByOne: bytes)
            return
        }
        let whole = bytes.count & ~7
        var register = self.register
        let order = parameters.input
        parameters.table.withUnsafeBufferPointer { table in
            var offset = 0
            switch order {
            case .lsb:
                while offset < whole {
                    let word =
                        UInt64(littleEndian: unsafe Self.word(bytes, at: offset))
                        ^ UInt64(truncatingIfNeeded: register)
                    register = unsafe Self.sliced(word.byteSwapped, table)
                    offset &+= 8
                }

            case .msb:
                while offset < whole {
                    let word =
                        UInt64(bigEndian: unsafe Self.word(bytes, at: offset))
                        ^ UInt64(truncatingIfNeeded: register) &<< UInt64(truncatingIfNeeded: 64 &- Register.bitWidth)
                    register = unsafe Self.sliced(word, table)
                    offset &+= 8
                }
            }
        }
        self.register = register
        unsafe update(oneByOne: UnsafeRawBufferPointer(rebasing: bytes.suffix(bytes.count & 7)))
    }

    @inlinable
    @inline(__always)
    static func word(_ bytes: UnsafeRawBufferPointer, at offset: Int) -> UInt64 {
        unsafe bytes.loadUnaligned(fromByteOffset: offset, as: UInt64.self)
    }

    @inlinable
    @inline(__always)
    static func sliced(_ word: UInt64, _ table: UnsafeBufferPointer<Register>) -> Register {
        unsafe entry(word, 0, table) ^ entry(word, 1, table) ^ entry(word, 2, table) ^ entry(word, 3, table)
            ^ entry(word, 4, table) ^ entry(word, 5, table) ^ entry(word, 6, table) ^ entry(word, 7, table)
    }

    @inlinable
    @inline(__always)
    static func entry(_ word: UInt64, _ place: Int, _ table: UnsafeBufferPointer<Register>) -> Register {
        unsafe table[place &* 256 &+ Int(UInt8(truncatingIfNeeded: word &>> UInt64(truncatingIfNeeded: place &* 8)))]
    }
}

extension CRC {
    @inlinable
    public static func checksum(_ bytes: some Swift.Sequence<Byte>, _ parameters: Parameters) -> Register {
        var crc = Self(parameters)
        crc.update(bytes)
        return crc.value
    }

    @_disfavoredOverload
    @inlinable
    public static func checksum(_ bytes: some Swift.Sequence<UInt8>, _ parameters: Parameters) -> Register {
        var crc = Self(parameters)
        crc.update(bytes)
        return crc.value
    }
}
