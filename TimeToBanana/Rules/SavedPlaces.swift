//
//  SavedPlaces.swift
//  TimeToBanana
//
//  The last five places searched, as quick picks, and the ones the runner
//  starred. Saved in UserDefaults; never rename a field.
//

import Foundation

nonisolated struct SavedPlaces: Codable, Equatable, Sendable {
    static let recentLimit = 5

    var recent: [Place] = []
    var favorites: [Place] = []

    /// Puts a place at the top of the recent list, dropping the oldest past five.
    mutating func used(_ place: Place) {
        recent.removeAll { $0.name == place.name }
        recent.insert(place, at: 0)
        // A star saved before places had time zones picks one up.
        if let index = favorites.firstIndex(where: { $0.name == place.name }) { favorites[index] = place }
        if recent.count > Self.recentLimit { recent.removeLast(recent.count - Self.recentLimit) }
    }

    func isFavorite(_ place: Place) -> Bool { favorites.contains { $0.name == place.name } }

    mutating func toggleFavorite(_ place: Place) {
        if isFavorite(place) {
            favorites.removeAll { $0.name == place.name }
        } else {
            favorites.append(place)
        }
    }

    /// Favorites first, then recent places that aren't favorites.
    var quickPicks: [Place] {
        favorites + recent.filter { !isFavorite($0) }
    }

    private static let key = "savedPlaces"

    static func load(from defaults: UserDefaults = .standard) -> SavedPlaces {
        guard let data = defaults.data(forKey: key),
              let places = try? JSONDecoder().decode(SavedPlaces.self, from: data) else { return SavedPlaces() }
        return places
    }

    func save(to defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.key) }
    }
}
