import Foundation

final class JSONStorage {
    let directory: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(directory: URL? = nil) {
        if let directory {
            self.directory = directory
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            self.directory = base.appendingPathComponent("Fond", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: self.directory, withIntermediateDirectories: true)
    }

    func load<T: Decodable>(_ type: T.Type, from filename: String, fallback: T) -> T {
        let url = directory.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else {
            seedFromWorkingDirectoryIfNeeded(filename)
            guard let seededData = try? Data(contentsOf: url) else { return fallback }
            return (try? decoder.decode(T.self, from: seededData)) ?? fallback
        }
        return (try? decoder.decode(T.self, from: data)) ?? fallback
    }

    func save<T: Encodable>(_ value: T, to filename: String) {
        let url = directory.appendingPathComponent(filename)
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: url, options: [.atomic])
    }

    private func seedFromWorkingDirectoryIfNeeded(_ filename: String) {
        let destination = directory.appendingPathComponent(filename)
        guard !FileManager.default.fileExists(atPath: destination.path) else { return }
        if let resource = Bundle.main.resourceURL?.appendingPathComponent(filename),
           FileManager.default.fileExists(atPath: resource.path) {
            try? FileManager.default.copyItem(at: resource, to: destination)
            return
        }
        let source = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent(filename)
        if FileManager.default.fileExists(atPath: source.path) {
            try? FileManager.default.copyItem(at: source, to: destination)
        }
    }
}
