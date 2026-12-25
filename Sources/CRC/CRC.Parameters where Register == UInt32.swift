import Bit_Pattern
import Cardinal

@usableFromInline
let recommendationV42 = CRC<UInt32>.Parameters(
    checked: 32,
    polynomial: 0x04C1_1DB7,
    input: .lsb,
    output: .lsb,
    initial: .max,
    final: .max
)

extension CRC.Parameters where Register == UInt32 {
    @inlinable
    public static var v42: Self { recommendationV42 }
}
