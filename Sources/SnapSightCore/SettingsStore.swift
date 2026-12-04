import Foundation

public final class SettingsStore {
    private let defaults: UserDefaults
    private let key = "snapsight.settings.v1"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> SnapSightSettings {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(SnapSightSettings.self, from: data) else {
            return SnapSightSettings()
        }
        return decoded
    }

    public func save(_ settings: SnapSightSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: key)
        }
    }
}
