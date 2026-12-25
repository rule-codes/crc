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
    public init?(
        width: Cardinal = Cardinal(UInt(Register.bitWidth)),
        polynomial: Register,
        input: Bit.Order,
        output: Bit.Order,
        initial: Register,
        final: Register
    ) {
        guard width > .zero, let unused = Int(exactly: width).map({ Register.bitWidth - $0 }), unused >= 0 else {
            return nil
        }
        let limit = Register.max >> unused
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

    @usableFromInline
    var start: Register {
        Self.placed(initial, width: width, order: input)
    }

    @usableFromInline
    func value(of register: Register) -> Register {
        let remainder = input == .lsb ? register : register >> (Register.bitWidth - Int(clamping: width))
        return (input == output ? remainder : Self.reflected(remainder, width: width)) ^ final
    }

    @usableFromInline
    func register(of value: Register) -> Register {
        let remainder = value ^ final
        let ordered = input == output ? remainder : Self.reflected(remainder, width: width)
        return input == .lsb ? ordered : ordered << (Register.bitWidth - Int(clamping: width))
    }

    @inlinable
    static func placed(_ value: Register, width: Cardinal, order: Bit.Order) -> Register {
        switch order {
        case .lsb: reflected(value, width: width)
        case .msb: value << (Register.bitWidth - Int(clamping: width))
        }
    }

    @inlinable
    static func reflected(_ value: Register, width: Cardinal) -> Register {
        var rest = value
        var result = Register.zero
        for _ in 0..<Int(clamping: width) {
            result = result << 1 | rest & 1
            rest >>= 1
        }
        return result
    }

    @inlinable
    static func table(_ polynomial: Register, order: Bit.Order) -> [Register] {
        let top = Register(1) << (Register.bitWidth - 1)
        return (0..<256).map { byte in
            var register = order == .lsb ? Register(byte) : Register(byte) << (Register.bitWidth - 8)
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
}
