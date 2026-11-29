// expect: type 'RealFrame' does not conform to the 'Sendable' protocol
// expect: type 'ComplexFrame' does not conform to the 'Sendable' protocol
// expect: type 'EnvelopeFrame' does not conform to the 'Sendable' protocol
// expect: type 'FrameView' does not conform to the 'Sendable' protocol
// expect: type 'AudioBlock' does not conform to the 'Sendable' protocol
// expect: capture of 'frame' with non-Sendable type 'RealFrame' in a '@Sendable' closure
//
// Verifier A, WP-110b and WP-104: a frame and a block are borrowed views, valid for the call
// that delivers them. They are not Sendable, and a @Sendable closure cannot capture one.
import ZTronDSPCore

func needs<T: Sendable>(_: T.Type) {}

func check() {
    needs(RealFrame.self)
    needs(ComplexFrame.self)
    needs(EnvelopeFrame.self)
    needs(FrameView.self)
    needs(AudioBlock.self)
    needs(ScalarFrame.self)          // a plain value (CR-005): this line is fine
}

func later(_ frame: RealFrame) -> @Sendable () -> Int {
    { frame.count }
}
