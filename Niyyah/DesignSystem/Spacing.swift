import SwiftUI

/// A single 4-pt spacing scale and the corner radii used throughout. Using named tokens instead of
/// magic numbers keeps rhythm consistent and makes a later density change one edit.
enum Spacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 28
    static let xxl: CGFloat = 40

    /// Standard screen edge inset.
    static let screenMargin: CGFloat = 20
}

enum Radius {
    static let sm: CGFloat = 10
    static let md: CGFloat = 16
    static let lg: CGFloat = 22
    static let pill: CGFloat = 999
}
