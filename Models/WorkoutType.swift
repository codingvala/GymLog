import Foundation
import SwiftUI

/// The eight workout types you can log for a single day.
///
/// The same types drive the checklist, the colored dots on the week strip
/// and the weekly summary, so everything stays consistent.
enum WorkoutType: String, CaseIterable, Identifiable, Codable, Sendable {
    case chest
    case shoulders
    case biceps
    case triceps
    case back
    case legs
    case abs
    case cardio

    var id: String { rawValue }

    /// Friendly label shown in the checklist and the summary.
    var title: String {
        switch self {
        case .chest: return "Chest"
        case .shoulders: return "Shoulders"
        case .biceps: return "Biceps"
        case .triceps: return "Triceps"
        case .back: return "Back"
        case .legs: return "Legs"
        case .abs: return "Abs"
        case .cardio: return "Cardio"
        }
    }

    /// Distinct color used for the checkbox when ticked, the dots on the
    /// week strip and the bars in the weekly summary.
    var color: Color {
        switch self {
        case .chest: return Color(red: 1.0, green: 0.2, blue: 0.2)       // Electric Red
        case .shoulders: return Color(red: 0.2, green: 0.6, blue: 1.0)    // Electric Blue
        case .biceps: return Color(red: 0.8, green: 0.3, blue: 1.0)      // Electric Purple
        case .triceps: return Color(red: 0.0, green: 0.9, blue: 0.8)      // Electric Teal
        case .back: return Color(red: 1.0, green: 0.7, blue: 0.0)       // Electric Orange
        case .legs: return Color(red: 0.2, green: 0.9, blue: 0.6)       // Electric Mint
        case .abs: return Color(red: 1.0, green: 0.3, blue: 0.7)        // Electric Pink
        case .cardio: return Color(red: 0.0, green: 0.8, blue: 1.0)      // Electric Cyan
        }
    }

    /// SF Symbol used in the weekly summary.
    var symbol: String {
        switch self {
        case .cardio: return "figure.run"
        default: return "dumbbell"
        }
    }

    /// Accessibility-friendly description of the color, used by VoiceOver.
    var accessibilityColorName: String {
        switch self {
        case .chest: return "red"
        case .shoulders: return "blue"
        case .biceps: return "purple"
        case .triceps: return "teal"
        case .back: return "amber"
        case .legs: return "mint green"
        case .abs: return "pink"
        case .cardio: return "cyan"
        }
    }
}