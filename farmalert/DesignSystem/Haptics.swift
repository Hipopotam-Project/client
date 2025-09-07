import UIKit
import CoreHaptics

enum Haptics {
    // Reuse generators to avoid engine churn
    private static let impactGenerator: UIImpactFeedbackGenerator = {
        let g = UIImpactFeedbackGenerator(style: .medium)
        g.prepare()
        return g
    }()
    private static let notificationGenerator = UINotificationFeedbackGenerator()

    static func tap() {
        #if targetEnvironment(simulator)
        return
        #else
        impactGenerator.impactOccurred()
        impactGenerator.prepare()
        #endif
    }

    static func success() {
        #if targetEnvironment(simulator)
        return
        #else
        notificationGenerator.notificationOccurred(.success)
        #endif
    }

    static func error() {
        #if targetEnvironment(simulator)
        return
        #else
        notificationGenerator.notificationOccurred(.error)
        #endif
    }
}
