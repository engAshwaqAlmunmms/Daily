import Foundation

/// الروابط التي تفتح بها الـ Widgets التطبيق.
enum DeepLink: String {
    case today
    case add

    init?(url: URL) {
        guard url.scheme == "dailytasks", let host = url.host() else { return nil }
        self.init(rawValue: host)
    }

    var url: URL {
        URL(string: "dailytasks://\(rawValue)")!
    }
}
