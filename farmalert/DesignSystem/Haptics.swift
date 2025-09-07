import UIKit
import CoreHaptics

enum Haptics {
    // Keep a single generator to avoid repeated engine spin-ups
    private static let impactGenerator: UIImpactFeedbackGenerator = {
        let g = UIImpactFeedbackGenerator(style: .medium)
        g.prepare()
        return g
    }()

    static func tap() {
        #if targetEnvironment(simulator)
        // Simulator often logs CHHaptic errors; skip to keep console clean
        return
        #else
        // Optional: check hardware supports advanced haptics (real device only)
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            impactGenerator.impactOccurred()
            impactGenerator.prepare() // quick re-prepare for next tap
        } else {
            // Older devices still get a light click via basic Taptic
            impactGenerator.impactOccurred()
            impactGenerator.prepare()
        }
        #endif
    }
}
