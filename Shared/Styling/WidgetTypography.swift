import Foundation
import SwiftUI

enum WidgetTypographyTheme: String, CaseIterable, Hashable, Identifiable {
    case system
    case modern
    case editorial
    case technical
    case playful
    case handmade

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: "System"
        case .modern: "Modern"
        case .editorial: "Editorial"
        case .technical: "Technical"
        case .playful: "Playful"
        case .handmade: "Handmade"
        }
    }

    var detail: String {
        switch self {
        case .system: "System Rounded"
        case .modern: "Avenir Next"
        case .editorial: "System Serif"
        case .technical: "System Monospaced"
        case .playful: "Noteworthy"
        case .handmade: "Marker Felt"
        }
    }

    func displayFont(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        switch self {
        case .system:
            .system(size: size, weight: weight, design: .rounded)
        case .modern:
            .custom("Avenir Next", size: size).weight(weight)
        case .editorial:
            .system(size: size, weight: weight, design: .serif)
        case .technical:
            .system(size: size, weight: weight, design: .monospaced)
        case .playful:
            .custom("Noteworthy", size: size).weight(weight)
        case .handmade:
            .custom("Marker Felt", size: size).weight(weight)
        }
    }
}

enum WidgetTypographyTarget: String, CaseIterable, Hashable, Identifiable {
    case timeAndDate
    case weather
    case battery
    case calendar

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .timeAndDate: "Time & Date"
        case .weather: "Weather"
        case .battery: "Battery"
        case .calendar: "Calendar"
        }
    }

    var symbolName: String {
        switch self {
        case .timeAndDate: "clock"
        case .weather: "cloud.sun"
        case .battery: "battery.75percent"
        case .calendar: "calendar"
        }
    }
}

enum WidgetTypographyOverride: String, CaseIterable, Hashable, Identifiable {
    case followGlobal
    case system
    case modern
    case editorial
    case technical
    case playful
    case handmade
    case widgetFonts

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .followGlobal: "Follow Global Theme"
        case .widgetFonts: "Use Each Widget's Fonts"
        case .system: WidgetTypographyTheme.system.displayName
        case .modern: WidgetTypographyTheme.modern.displayName
        case .editorial: WidgetTypographyTheme.editorial.displayName
        case .technical: WidgetTypographyTheme.technical.displayName
        case .playful: WidgetTypographyTheme.playful.displayName
        case .handmade: WidgetTypographyTheme.handmade.displayName
        }
    }

    var theme: WidgetTypographyTheme? {
        WidgetTypographyTheme(rawValue: rawValue)
    }

    static func options(for target: WidgetTypographyTarget) -> [Self] {
        target == .timeAndDate ? allCases : allCases.filter { $0 != .widgetFonts }
    }
}

enum WidgetTypographyCoverage: String, CaseIterable, Hashable, Identifiable {
    case displayText
    case allText

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .displayText: "Display Text"
        case .allText: "All Text"
        }
    }

    var detail: String {
        switch self {
        case .displayText: "Theme heroes and headers; keep dense text system-rounded"
        case .allText: "Theme every textual label and value"
        }
    }
}

enum WidgetTypographyResolution: Equatable {
    case theme(WidgetTypographyTheme)
    case widgetFonts

    func displayFont(
        size: CGFloat,
        weight: Font.Weight = .bold,
        fallback: @autoclosure () -> Font
    ) -> Font {
        switch self {
        case let .theme(theme):
            theme.displayFont(size: size, weight: weight)
        case .widgetFonts:
            fallback()
        }
    }
}

struct WidgetTypographyLayoutProfile: Equatable, Sendable {
    let displayFontScale: CGFloat
    let supportingFontScale: CGFloat
    let horizontalSpacingScale: CGFloat
    let verticalSpacingScale: CGFloat
    let glyphVerticalPadding: CGFloat
    let displayMinimumScaleFactor: CGFloat
    let supportingMinimumScaleFactor: CGFloat

    static let neutral = Self(
        displayFontScale: 1,
        supportingFontScale: 1,
        horizontalSpacingScale: 1,
        verticalSpacingScale: 1,
        glyphVerticalPadding: 0,
        displayMinimumScaleFactor: 1,
        supportingMinimumScaleFactor: 1
    )

    init(theme: WidgetTypographyTheme) {
        switch theme {
        case .system:
            self = .neutral
        case .modern:
            self.init(
                displayFontScale: 0.98,
                supportingFontScale: 0.97,
                horizontalSpacingScale: 0.99,
                verticalSpacingScale: 1.02,
                glyphVerticalPadding: 0.25,
                displayMinimumScaleFactor: 0.65,
                supportingMinimumScaleFactor: 0.65
            )
        case .editorial:
            self.init(
                displayFontScale: 0.97,
                supportingFontScale: 0.95,
                horizontalSpacingScale: 0.985,
                verticalSpacingScale: 1.025,
                glyphVerticalPadding: 0.35,
                displayMinimumScaleFactor: 0.62,
                supportingMinimumScaleFactor: 0.62
            )
        case .technical:
            self.init(
                displayFontScale: 0.95,
                supportingFontScale: 0.93,
                horizontalSpacingScale: 0.94,
                verticalSpacingScale: 1.015,
                glyphVerticalPadding: 0.2,
                displayMinimumScaleFactor: 0.58,
                supportingMinimumScaleFactor: 0.58
            )
        case .playful:
            self.init(
                displayFontScale: 0.94,
                supportingFontScale: 0.92,
                horizontalSpacingScale: 0.96,
                verticalSpacingScale: 1.035,
                glyphVerticalPadding: 0.5,
                displayMinimumScaleFactor: 0.58,
                supportingMinimumScaleFactor: 0.58
            )
        case .handmade:
            self.init(
                displayFontScale: 0.93,
                supportingFontScale: 0.91,
                horizontalSpacingScale: 0.95,
                verticalSpacingScale: 1.04,
                glyphVerticalPadding: 0.6,
                displayMinimumScaleFactor: 0.56,
                supportingMinimumScaleFactor: 0.56
            )
        }
    }

    private init(
        displayFontScale: CGFloat,
        supportingFontScale: CGFloat,
        horizontalSpacingScale: CGFloat,
        verticalSpacingScale: CGFloat,
        glyphVerticalPadding: CGFloat,
        displayMinimumScaleFactor: CGFloat,
        supportingMinimumScaleFactor: CGFloat
    ) {
        self.displayFontScale = displayFontScale
        self.supportingFontScale = supportingFontScale
        self.horizontalSpacingScale = horizontalSpacingScale
        self.verticalSpacingScale = verticalSpacingScale
        self.glyphVerticalPadding = glyphVerticalPadding
        self.displayMinimumScaleFactor = displayMinimumScaleFactor
        self.supportingMinimumScaleFactor = supportingMinimumScaleFactor
    }
}

struct WidgetTypographyStyle: Equatable {
    let resolution: WidgetTypographyResolution
    let coverage: WidgetTypographyCoverage

    static let systemDefault = Self(
        resolution: .theme(.system),
        coverage: .displayText
    )

    var layoutProfile: WidgetTypographyLayoutProfile {
        switch resolution {
        case let .theme(theme): WidgetTypographyLayoutProfile(theme: theme)
        case .widgetFonts: .neutral
        }
    }

    var displayTextVerticalPadding: CGFloat {
        layoutProfile.glyphVerticalPadding
    }

    var supportingTextVerticalPadding: CGFloat {
        coverage == .allText ? layoutProfile.glyphVerticalPadding : 0
    }

    func displayFont(
        size: CGFloat,
        weight: Font.Weight = .bold,
        fallback: @autoclosure () -> Font
    ) -> Font {
        resolution.displayFont(
            size: size * layoutProfile.displayFontScale,
            weight: weight,
            fallback: fallback()
        )
    }

    func supportingFont(
        size: CGFloat,
        weight: Font.Weight = .regular,
        fallback: @autoclosure () -> Font
    ) -> Font {
        guard coverage == .allText else { return fallback() }
        return resolution.displayFont(
            size: size * layoutProfile.supportingFontScale,
            weight: weight,
            fallback: fallback()
        )
    }

    func horizontalSpacing(_ base: CGFloat) -> CGFloat {
        base * layoutProfile.horizontalSpacingScale
    }

    func verticalSpacing(_ base: CGFloat) -> CGFloat {
        base * layoutProfile.verticalSpacingScale
    }

    func displayMinimumScaleFactor(_ base: CGFloat) -> CGFloat {
        min(base, layoutProfile.displayMinimumScaleFactor)
    }

    func supportingMinimumScaleFactor(_ base: CGFloat) -> CGFloat {
        guard coverage == .allText else { return base }
        return min(base, layoutProfile.supportingMinimumScaleFactor)
    }
}

struct WidgetTypographyStore {
    static let appGroupInfoKey = "WidgetThemeAppGroupIdentifier"
    static let globalThemeKey = "widgetTypography.globalTheme"
    static let coverageKey = "widgetTypography.coverage"
    static let overrideKeyPrefix = "widgetTypography.override."

    let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    static var live: Self {
        guard let identifier = Bundle.main.object(
            forInfoDictionaryKey: appGroupInfoKey
        ) as? String,
        !identifier.isEmpty,
        !identifier.hasPrefix(".")
        else {
            return Self(defaults: .standard)
        }

        return Self(defaults: UserDefaults(suiteName: identifier) ?? .standard)
    }

    var globalTheme: WidgetTypographyTheme {
        get {
            defaults.string(forKey: Self.globalThemeKey)
                .flatMap(WidgetTypographyTheme.init(rawValue:)) ?? .system
        }
        nonmutating set {
            defaults.set(newValue.rawValue, forKey: Self.globalThemeKey)
        }
    }

    var coverage: WidgetTypographyCoverage {
        get {
            defaults.string(forKey: Self.coverageKey)
                .flatMap(WidgetTypographyCoverage.init(rawValue:)) ?? .displayText
        }
        nonmutating set {
            defaults.set(newValue.rawValue, forKey: Self.coverageKey)
        }
    }

    func override(for target: WidgetTypographyTarget) -> WidgetTypographyOverride {
        let key = Self.overrideKeyPrefix + target.rawValue
        guard let rawValue = defaults.string(forKey: key),
              let override = WidgetTypographyOverride(rawValue: rawValue),
              override != .followGlobal,
              override != .widgetFonts || target == .timeAndDate
        else {
            return .followGlobal
        }
        return override
    }

    func setOverride(
        _ override: WidgetTypographyOverride,
        for target: WidgetTypographyTarget
    ) {
        let key = Self.overrideKeyPrefix + target.rawValue
        guard override != .followGlobal else {
            defaults.removeObject(forKey: key)
            return
        }

        guard override != .widgetFonts || target == .timeAndDate else {
            defaults.removeObject(forKey: key)
            return
        }
        defaults.set(override.rawValue, forKey: key)
    }

    func resolution(for target: WidgetTypographyTarget) -> WidgetTypographyResolution {
        let override = override(for: target)
        if override == .widgetFonts {
            return .widgetFonts
        }
        return .theme(override.theme ?? globalTheme)
    }

    func style(for target: WidgetTypographyTarget) -> WidgetTypographyStyle {
        WidgetTypographyStyle(resolution: resolution(for: target), coverage: coverage)
    }

    func reset() {
        defaults.removeObject(forKey: Self.globalThemeKey)
        defaults.removeObject(forKey: Self.coverageKey)
        for target in WidgetTypographyTarget.allCases {
            defaults.removeObject(forKey: Self.overrideKeyPrefix + target.rawValue)
        }
    }
}

struct WidgetTypographySelection: Equatable {
    var globalTheme: WidgetTypographyTheme
    var coverage: WidgetTypographyCoverage
    private var overrides: [WidgetTypographyTarget: WidgetTypographyOverride]

    static let systemDefault = Self(
        globalTheme: .system,
        coverage: .displayText,
        overrides: [:]
    )

    init(
        globalTheme: WidgetTypographyTheme,
        coverage: WidgetTypographyCoverage,
        overrides: [WidgetTypographyTarget: WidgetTypographyOverride]
    ) {
        self.globalTheme = globalTheme
        self.coverage = coverage
        self.overrides = overrides.filter { target, override in
            override != .followGlobal
                && (override != .widgetFonts || target == .timeAndDate)
        }
    }

    init(store: WidgetTypographyStore) {
        self.init(
            globalTheme: store.globalTheme,
            coverage: store.coverage,
            overrides: Dictionary(
                uniqueKeysWithValues: WidgetTypographyTarget.allCases.map {
                    ($0, store.override(for: $0))
                }
            )
        )
    }

    var usesSystemDefaults: Bool {
        globalTheme == .system
            && coverage == .displayText
            && WidgetTypographyTarget.allCases.allSatisfy {
                override(for: $0) == .followGlobal
            }
    }

    func override(for target: WidgetTypographyTarget) -> WidgetTypographyOverride {
        overrides[target] ?? .followGlobal
    }

    mutating func setOverride(
        _ override: WidgetTypographyOverride,
        for target: WidgetTypographyTarget
    ) {
        guard override != .followGlobal,
              override != .widgetFonts || target == .timeAndDate
        else {
            overrides.removeValue(forKey: target)
            return
        }
        overrides[target] = override
    }

    func resolution(for target: WidgetTypographyTarget) -> WidgetTypographyResolution {
        let override = override(for: target)
        if override == .widgetFonts {
            return .widgetFonts
        }
        return .theme(override.theme ?? globalTheme)
    }

    func persist(to store: WidgetTypographyStore) {
        store.globalTheme = globalTheme
        store.coverage = coverage
        for target in WidgetTypographyTarget.allCases {
            store.setOverride(override(for: target), for: target)
        }
    }
}

struct WidgetTypographyApplier {
    let store: WidgetTypographyStore
    let requestReload: () -> Void

    func apply(_ selection: WidgetTypographySelection) {
        selection.persist(to: store)
        requestReload()
    }
}

// The installer can pass only the six appearance choices. Never import an entire
// defaults domain or turn command-line arguments into arbitrary preference keys.
enum AppearanceTransfer {
    static let argument = "--desktop-widgets-appearance"

    static func choices(in values: [String: Any]) -> [String: String] {
        var choices: [String: String] = [:]
        let theme = WidgetTypographyStore.globalThemeKey
        let coverage = WidgetTypographyStore.coverageKey
        if let value = values[theme] as? String, WidgetTypographyTheme(rawValue: value) != nil {
            choices[theme] = value
        }
        if let value = values[coverage] as? String, WidgetTypographyCoverage(rawValue: value) != nil {
            choices[coverage] = value
        }
        for target in WidgetTypographyTarget.allCases {
            let key = WidgetTypographyStore.overrideKeyPrefix + target.rawValue
            if let value = values[key] as? String, let option = WidgetTypographyOverride(rawValue: value),
               option != .followGlobal, option != .widgetFonts || target == .timeAndDate {
                choices[key] = value
            }
        }
        return choices
    }

    static func launchArguments(_ choices: [String: String]) throws -> [String] {
        guard !choices.isEmpty else { return [] }
        return [argument, try JSONEncoder().encode(choices).base64EncodedString()]
    }

    static func importIfNeeded(arguments: [String], store: WidgetTypographyStore) -> Bool {
        guard let index = arguments.firstIndex(of: argument), index + 1 < arguments.count,
              arguments[index + 1].utf8.count <= 2048,
              let data = Data(base64Encoded: arguments[index + 1]),
              let values = try? JSONDecoder().decode([String: String].self, from: data) else { return false }
        var changed = false
        for (key, value) in choices(in: values) where store.defaults.object(forKey: key) == nil {
            store.defaults.set(value, forKey: key)
            changed = true
        }
        return changed
    }
}
