import Foundation
import SwiftData

/// حاوية البيانات المشتركة بين التطبيق والـ Widgets عبر App Group.
enum SharedStore {
    /// يأتي من Config/Shared.xcconfig عبر Info.plist، فلا يُكتب المعرّف في أكثر من مكان.
    static let appGroupID = Bundle.main.object(forInfoDictionaryKey: "DailyAppGroupID") as? String ?? ""

    static let defaults: UserDefaults = UserDefaults(suiteName: appGroupID) ?? .standard

    static let container: Result<ModelContainer, Error> = Result { try makeContainer() }

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([TaskItem.self, CarryOverRecord.self])
        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        } else {
            configuration = ModelConfiguration(schema: schema, url: try storeURL())
        }
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    private static func storeURL() throws -> URL {
        let manager = FileManager.default
        let base = manager.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
            ?? URL.applicationSupportDirectory
        let folder = base.appending(path: "Daily", directoryHint: .isDirectory)
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appending(path: "Daily.store")
    }
}
