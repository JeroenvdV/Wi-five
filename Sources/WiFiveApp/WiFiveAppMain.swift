import AppKit

@main
final class WiFiveAppMain: NSObject, NSApplicationDelegate {
    private static let showMenuNotification = "com.jeroenvdv.WiFive.showMenu"
    private var appDelegate: AppDelegate?
    private static var lockFD: Int32 = -1

    static func main() {
        if !acquireLock() {
            DistributedNotificationCenter.default().postNotificationName(
                NSNotification.Name(showMenuNotification),
                object: nil
            )
            exit(0)
        }

        let app = NSApplication.shared
        let delegate = WiFiveAppMain()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }

    private static func acquireLock() -> Bool {
        let lockPath = "/tmp/com.jeroenvdv.WiFive.lock"
        let fd = Darwin.open(lockPath, O_WRONLY | O_CREAT, 0o600)
        guard fd >= 0 else { return true }
        if flock(fd, LOCK_EX | LOCK_NB) == 0 {
            lockFD = fd
            return true
        }
        Darwin.close(fd)
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleShowMenu),
            name: NSNotification.Name(Self.showMenuNotification),
            object: nil
        )

        appDelegate = AppDelegate()
        appDelegate?.start()
    }

    @objc private func handleShowMenu(_ notification: Notification) {
        Task { @MainActor in
            appDelegate?.showMenu()
        }
    }
}
