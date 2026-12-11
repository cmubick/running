//
//  Format.swift
//  TimeToBanana
//
//  Words and numbers for the screens: temperatures in the runner's units, how
//  old a forecast is, when a run is, and why each outfit line is there.
//

import Foundation

nonisolated enum Format {
    static func temperature(_ fahrenheit: Double, _ unit: TemperatureUnit) -> String {
        "\(unit.display(fahrenheit: fahrenheit))°"
    }

    static func wind(_ mph: Double, _ distance: DistanceUnit) -> String {
        // A no-break space keeps the number and its unit together when text wraps.
        distance == .miles ? "\(Int(mph.rounded()))\u{00A0}MPH" : "\(Int((mph * 1.609344).rounded()))\u{00A0}KM/H"
    }

    /// "UPDATED JUST NOW", "UPDATED 12 MIN AGO", "UPDATED 3 HR AGO".
    static func age(of date: Date, now: Date = Date()) -> String {
        let seconds = max(0, now.timeIntervalSince(date))
        switch seconds {
        case ..<60: return "UPDATED JUST NOW"
        case ..<3600: return "UPDATED \(Int(seconds / 60)) MIN AGO"
        case ..<(48 * 3600): return "UPDATED \(Int(seconds / 3600)) HR AGO"
        default: return "UPDATED \(Int(seconds / 86400)) DAYS AGO"
        }
    }

    /// "7 AM", "7:30 PM".
    static func clock(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let hour = parts.hour ?? 0, minute = parts.minute ?? 0
        let twelve = hour % 12 == 0 ? 12 : hour % 12
        let suffix = hour < 12 ? "AM" : "PM"
        return minute == 0 ? "\(twelve) \(suffix)" : String(format: "%d:%02d %@", twelve, minute, suffix)
    }

    /// "NOW", "TODAY 6 PM", "TOMORROW 7 AM", "SUN 7 AM", "MAR 14 7 AM".
    static func when(_ date: Date?, now: Date = Date(), calendar: Calendar = .current) -> String {
        guard let date else { return "NOW" }
        let days = ForecastRouter.daysOut(from: now, to: date, calendar: calendar)
        let time = clock(date, calendar: calendar)
        switch days {
        case 0: return "TODAY \(time)"
        case 1: return "TOMORROW \(time)"
        case 2...6: return "\(weekday(date, calendar: calendar)) \(time)"
        default: return "\(dayMonth(date, now: now, calendar: calendar)) \(time)"
        }
    }

    static func weekday(_ date: Date, calendar: Calendar = .current) -> String {
        let symbols = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        return symbols[(calendar.component(.weekday, from: date) - 1) % 7]
    }

    /// "MAR 14", or "MAR 14 2025" when it isn't this year.
    static func dayMonth(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let day = "\(months[((parts.month ?? 1) - 1) % 12]) \(parts.day ?? 1)"
        guard let year = parts.year, year != calendar.component(.year, from: now) else { return day }
        return "\(day) \(year)"
    }

    /// The short line under an outfit item: "FEELS LIKE 34°", "70% CHANCE OF RAIN".
    static func reason(_ reason: OutfitReason, feelsLike: Double, unit: TemperatureUnit, distance: DistanceUnit) -> String {
        switch reason {
        case .runTemperature:
            return "FEELS LIKE \(temperature(feelsLike, unit))"
        case .rain(let chance):
            return chance >= 1 ? "RAIN" : "\(Int((chance * 100).rounded()))% CHANCE OF RAIN"
        case .wind(let mph):
            return "WIND \(wind(mph, distance))"
        case .uv(let index):
            return "UV \(index)"
        case .clearSky:
            return "CLEAR SKY"
        case .dark:
            return "IT'S DARK OUT"
        case .heat:
            return "HOT AND STICKY: SLOW DOWN"
        case .tooCold:
            return "FEELS LIKE \(temperature(feelsLike, unit)). BRR!"
        case .preference:
            return "YOUR SETTING"
        case .swapped:
            return "YOUR PICK FOR THIS RUN"
        case .trail:
            return "FOR THE TRAIL"
        case .helmet:
            return "ALWAYS ON A BIKE"
        }
    }

    /// "6° WARMER THAN YOU LIKE", "RIGHT HOW YOU LIKE IT".
    static func comparedToIdeal(feelsLike: Double, ideal: Double, unit: TemperatureUnit) -> String {
        let difference = unit.displayDifference(fahrenheit: feelsLike - ideal)
        if difference == 0 { return "JUST HOW YOU LIKE IT" }
        return difference > 0 ? "\(difference)° WARMER THAN YOU LIKE" : "\(-difference)° COOLER THAN YOU LIKE"
    }
}
