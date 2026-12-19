import Foundation

public enum SaveError: Error, Equatable {
    case unsupportedVersion(Int)
    case corrupted
}

/// On-disk shape. `version` lets future builds migrate old saves instead of
/// throwing them away.
public struct SaveFile: Codable, Sendable {
    public var version: Int
    public var savedAt: Date
    public var garden: Garden

    public init(version: Int, savedAt: Date, garden: Garden) {
        self.version = version
        self.savedAt = savedAt
        self.garden = garden
    }
}

public enum SaveCodec {
    public static let currentVersion = 1

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    public static func encode(_ garden: Garden, now: Date = Date()) throws -> Data {
        let file = SaveFile(version: currentVersion, savedAt: now, garden: garden)
        return try encoder().encode(file)
    }

    public static func decode(_ data: Data) throws -> Garden {
        let file: SaveFile
        do {
            file = try decoder().decode(SaveFile.self, from: data)
        } catch {
            throw SaveError.corrupted
        }
        guard file.version <= currentVersion else {
            throw SaveError.unsupportedVersion(file.version)
        }
        return file.garden
    }

    public static func write(_ garden: Garden, to url: URL, now: Date = Date()) throws {
        let data = try encode(garden, now: now)
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        // Atomic write so a crash mid-save cannot leave a truncated garden.
        try data.write(to: url, options: .atomic)
    }

    public static func read(from url: URL) throws -> Garden? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let data = try Data(contentsOf: url)
        return try decode(data)
    }
}
