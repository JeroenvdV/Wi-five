import Foundation

public protocol Logger {
    func info(_ message: String)
    func warn(_ message: String)
    func error(_ message: String)
}

public struct NullLogger: Logger {
    public init() {}
    public func info(_: String) {}
    public func warn(_: String) {}
    public func error(_: String) {}
}

public final class FileLogger: Logger {
    private let fileHandle: FileHandle?
    private let dateFormatter: DateFormatter
    private let queue = DispatchQueue(label: "com.jeroenvdv.wifive.logger")

    public init(directory: URL? = nil) {
        let logDir = directory ?? FileLogger.defaultLogDirectory()
        try? FileManager.default.createDirectory(at: logDir, withIntermediateDirectories: true)
        let logFile = logDir.appendingPathComponent("wifive.log")

        if !FileManager.default.fileExists(atPath: logFile.path) {
            FileManager.default.createFile(atPath: logFile.path, contents: nil)
        }

        fileHandle = try? FileHandle(forWritingTo: logFile)
        fileHandle?.seekToEndOfFile()

        dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
    }

    deinit {
        try? fileHandle?.close()
    }

    public func info(_ message: String) {
        write("INFO", message)
    }

    public func warn(_ message: String) {
        write("WARN", message)
    }

    public func error(_ message: String) {
        write("ERROR", message)
    }

    private func write(_ level: String, _ message: String) {
        queue.async { [weak self] in
            guard let self else { return }
            let timestamp = self.dateFormatter.string(from: Date())
            let line = "[\(timestamp)] [\(level)] \(message)\n"
            guard let data = line.data(using: .utf8) else { return }
            self.fileHandle?.write(data)
        }
    }

    private static func defaultLogDirectory() -> URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("Logs", isDirectory: true)
            .appendingPathComponent("Wi-five", isDirectory: true)
    }
}
