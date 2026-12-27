public import Bit_Pattern
public import Cardinal

extension CRC {
    @frozen public struct Parameters: Hashable {
        public let width: Cardinal

        public let polynomial: Register

        public let input: Bit.Order

        public let output: Bit.Order

        public let initial: Register

        public let final: Register

        @usableFromInline
        let table: [Register]

        @inlinable
        init(
            checked width: Cardinal,
            polynomial: Register,
            input: Bit.Order,
            output: Bit.Order,
            initial: Register,
            final: Register
        ) {
            self.width = width
            self.polynomial = polynomial
            self.input = input
            self.output = output
            self.initial = initial
            self.final = final
            self.table = Self.table(Self.placed(polynomial, width: width, order: input), order: input)
        }
    }
}

extension CRC.Parameters {
    @inlinable
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.width == rhs.width && lhs.polynomial == rhs.polynomial && lhs.input == rhs.input
            && lhs.output == rhs.output && lhs.initial == rhs.initial && lhs.final == rhs.final
    }

    @inlinable
    public func hash(into hasher: inout Hasher) {
        hasher.combine(width)
        hasher.combine(polynomial)
        hasher.combine(input)
        hasher.combine(output)
        hasher.combine(initial)
        hasher.combine(final)
    }
}

extension CRC.Parameters {
    @inlinable
    public init?(
        width: Cardinal = Cardinal(UInt(Register.bitWidth)),
        polynomial: Register,
        input: Bit.Order,
        output: Bit.Order,
        initial: Register,
        final: Register
    ) {
        guard width > .zero, Self.unused(width) >= 0 else { return nil }
        let limit = Register.max >> Self.unused(width)
        guard polynomial <= limit, initial <= limit, final <= limit else { return nil }
        self.init(
            checked: width,
            polynomial: polynomial,
            input: input,
            output: output,
            initial: initial,
            final: final
        )
    }

    @inlinable
    @inline(__always)
    var start: Register {
        Self.placed(initial, width: width, order: input)
    }

    @inlinable
    @inline(__always)
    func value(of register: Register) -> Register {
        let remainder = input == .lsb ? register : register >> Self.unused(width)
        return (input == output ? remainder : Self.reflected(remainder, width: width)) ^ final
    }

    @inlinable
    @inline(__always)
    func register(of value: Register) -> Register {
        let remainder = value ^ final
        let ordered = input == output ? remainder : Self.reflected(remainder, width: width)
        return input == .lsb ? ordered : ordered << Self.unused(width)
    }

    @inlinable
    @inline(__always)
    static func unused(_ width: Cardinal) -> Int {
        Register.bitWidth &- Int(clamping: width)
    }

    @inlinable
    static func placed(_ value: Register, width: Cardinal, order: Bit.Order) -> Register {
        switch order {
        case .lsb: reflected(value, width: width)
        case .msb: value << Self.unused(width)
        }
    }

    @inlinable
    static func reflected(_ value: Register, width: Cardinal) -> Register {
        var rest = value
        var result = Register.zero
        for _ in 0..<UInt(width) {
            result = result << 1 | rest & 1
            rest >>= 1
        }
        return result
    }

    @inlinable
    @inline(__always)
    func entry(_ byte: UInt8) -> Register {
        table[Int(byte)]
    }

    @inlinable
    static func table(_ polynomial: Register, order: Bit.Order) -> [Register] {
        let first = InlineArray<256, Register> { shifted(UInt8(truncatingIfNeeded: $0), polynomial, order: order) }
        var row = first
        var table = [Register]()
        table.reserveCapacity(8 * 256)
        for place in 0..<8 {
            for byte in 0..<256 {
                if place > 0 {
                    let previous = row[byte]
                    row[byte] =
                        switch order {
                        case .lsb: first[Int(UInt8(truncatingIfNeeded: previous))] ^ (previous >> 8)

                        case .msb:
                            first[Int(UInt8(truncatingIfNeeded: previous >> (Register.bitWidth - 8)))] ^ (previous << 8)
                        }
                }
                table.append(row[byte])
            }
        }
        return table
    }

    @inlinable
    static func shifted(_ byte: UInt8, _ polynomial: Register, order: Bit.Order) -> Register {
        let top = ~(Register.max >> 1)
        var register = Register(truncatingIfNeeded: byte)
        if order == .msb { register <<= Register.bitWidth - 8 }
        for _ in 0..<8 {
            register =
                switch order {
                case .lsb: register & 1 == 0 ? register >> 1 : register >> 1 ^ polynomial
                case .msb: register & top == 0 ? register << 1 : register << 1 ^ polynomial
                }
        }
        return register
    }
}
