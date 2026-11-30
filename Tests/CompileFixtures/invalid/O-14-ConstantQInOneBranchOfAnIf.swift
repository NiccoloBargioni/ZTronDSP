// expect: failed to produce diagnostic for expression
//
// O-14: the branches of `if … else` end in the same domain. With STFT in one branch and ConstantQ in the other, the
// stage after them would need two domains. Swift 6.4 rejects the pipeline without a diagnostic of its own: it says
// that it failed to produce one. The fixture holds that such a pipeline does not compile.
import SwiftUI
import ZTronDSP

func wrong(flag: Bool) -> some PipelineContent { Pipeline { if flag { STFT(frame: 2_048, hop: 512) } else { ConstantQ() } } }
