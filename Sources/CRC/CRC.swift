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
        if isDone == nil { update(oneByOne: bytes.lazy.map(\.underlying)) }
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
                register = parameters.table[Int(UInt8(truncatingIfNeeded: register) ^ byte)] ^ (register >> 8)
            }

        case .msb:
            for byte in bytes {
                let top = UInt8(truncatingIfNeeded: register >> (Register.bitWidth - 8))
                register = parameters.table[Int(top ^ byte)] ^ (register << 8)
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
                        UInt64(littleEndian: unsafe bytes.loadUnaligned(fromByteOffset: offset, as: UInt64.self))
                        ^ UInt64(truncatingIfNeeded: register)
                    register = unsafe Self.sliced(word.byteSwapped, table)
                    offset &+= 8
                }

            case .msb:
                while offset < whole {
                    let word =
                        UInt64(bigEndian: unsafe bytes.loadUnaligned(fromByteOffset: offset, as: UInt64.self))
                        ^ UInt64(truncatingIfNeeded: register) &<< UInt64(truncatingIfNeeded: 64 &- Register.bitWidth)
                    register = unsafe Self.sliced(word, table)
                    offset &+= 8
                }
            }
        }
        self.register = register
        unsafe update(oneByOne: UnsafeRawBufferPointer(rebasing: bytes[whole...]))
    }

    @inlinable
    @inline(__always)
    static func sliced(_ word: UInt64, _ table: UnsafeBufferPointer<Register>) -> Register {
        unsafe table[1792 &+ Int(truncatingIfNeeded: word &>> 56)]
            ^ table[1536 &+ Int(truncatingIfNeeded: word &>> 48 & 0xFF)]
            ^ table[1280 &+ Int(truncatingIfNeeded: word &>> 40 & 0xFF)]
            ^ table[1024 &+ Int(truncatingIfNeeded: word &>> 32 & 0xFF)]
            ^ table[768 &+ Int(truncatingIfNeeded: word &>> 24 & 0xFF)]
            ^ table[512 &+ Int(truncatingIfNeeded: word &>> 16 & 0xFF)]
            ^ table[256 &+ Int(truncatingIfNeeded: word &>> 8 & 0xFF)]
            ^ table[Int(truncatingIfNeeded: word & 0xFF)]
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
