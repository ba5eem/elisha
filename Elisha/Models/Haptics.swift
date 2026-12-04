import UIKit

/// Elisha has no sound at all. Haptics give a gentle "felt" response instead.
enum Haptics {
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func oops() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func tap() { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
}
