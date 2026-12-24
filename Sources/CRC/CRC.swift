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
        update(bytes.lazy.map(\.underlying))
    }

    @_disfavoredOverload
    @inlinable
    public mutating func update(_ bytes: some Swift.Sequence<UInt8>) {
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
