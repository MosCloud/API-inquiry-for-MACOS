import Foundation

/// Reads the WorkBuddy desktop app's sign-in, so the Console needs no manual copy/paste.
///
/// WorkBuddy keeps its credential in one of two places depending on its own version —
/// see `defaultAuthRelativePaths`. Since 5.6.0 the token fields are encrypted at rest, so
/// reading the file is only half the job: `WorkBuddyCredentialDecoder` opens them by
/// asking the installed app for its key. The file is **never** written back — the
/// credential belongs to the desktop app, and v0.4.1 does not refresh it.
///
/// The provider receives a JSON document rather than a bare token, because the billing
/// call needs the account id and domain alongside it.
public final class WorkBuddyCredentialStore: CredentialStore, LocalConfigurationProviding {
    public static let defaultWorkBuddyAccount = "workbuddy-credential"

    /// Every directory the desktop app has kept its sign-in in, newest layout first.
    ///
    /// **5.13.0 moved the file** to `~/.workbuddy/auth` and left the legacy one in place:
    /// the migration marker it writes records `"result":"copied"`, not `"moved"`. That
    /// single word is why this became a bug — a reader that only asks "does the file
    /// exist?" still finds the legacy path populated and silently reads a **frozen**
    /// credential whose tokens the upstream has since revoked. Measured on a real machine
    /// (2026-12-11): the legacy file had stopped at its last pre-migration refresh while
    /// the migrated one was minutes old, and only the migrated token answered the billing
    /// endpoint.
    ///
    /// So the order here is not a preference, it is the fix: the migrated layout has to
    /// be consulted first, and a pre-5.13 install simply never has that directory, which
    /// is what keeps it working.
    public static let defaultAuthRelativePaths = [
        [".workbuddy", "auth"],
        ["Library", "Application Support", "CodeBuddyExtension", "Data", "Public", "auth"]
    ]

    /// The live auth file's basename. The app also leaves timestamped backups beside it;
    /// those hold *older* sign-ins, so only the live name is read.
    public static let defaultAuthFileName = "workbuddy-desktop.info"

    /// The bundle identifier both the CN and the international app ship under. Checked
    /// before a bundle is used for its key or its version.
    public static let workBuddyBundleIdentifier = "com.tencent.workbuddy.mac"

    /// Where the desktop app can be installed. Both bundles ship a binary called
    /// `Electron`, so the name is always read from the bundle rather than assumed.
    public static let defaultAppBundlePaths = [
        "/Applications/WorkBuddy.app",
        NSHomeDirectory() + "/Applications/WorkBuddy.app"
    ]

    private let delegate: CredentialStore
    private let workBuddyAccount: String
    private let authFileURL: URL
    private let authDirectoryURL: URL
    private let appExecutablePath: String?
    private let now: () -> Date

    /// The key is derived once and remembered for the process lifetime.
    ///
    /// It never touches disk; the only copy lives in the app that produced it. The cache
    /// is keyed on the key id so a WorkBuddy upgrade that rotates the key re-derives
    /// automatically instead of failing every read until restart.
    private static var cachedKey: (keyID: String, key: Data)?

    public init(
        delegate: CredentialStore,
        workBuddyAccount: String = WorkBuddyCredentialStore.defaultWorkBuddyAccount,
        authFileURL: URL? = nil,
        authDirectoryURL: URL? = nil,
        appExecutablePath: String? = nil,
        now: @escaping () -> Date = Date.init
    ) {
        self.delegate = delegate
        self.workBuddyAccount = workBuddyAccount
        self.authDirectoryURL = authDirectoryURL
            ?? Self.defaultAuthDirectoryURL()
        self.authFileURL = authFileURL
            ?? self.authDirectoryURL.appendingPathComponent(Self.defaultAuthFileName)
        self.appExecutablePath = appExecutablePath
        self.now = now
    }

    public static func defaultAuthDirectoryURL() -> URL {
        resolveAuthDirectory(
            candidates: authDirectoryCandidates(),
            directoryExists: { FileManager.default.fileExists(atPath: $0) }
        )
    }

    /// Every candidate directory, expanded against the user's home, in preference order.
    public static func authDirectoryCandidates() -> [URL] {
        defaultAuthRelativePaths.map { components in
            components.reduce(FileManager.default.homeDirectoryForCurrentUser) {
                $0.appendingPathComponent($1)
            }
        }
    }

    /// Pick the directory the sign-in is read from.
    ///
    /// The test is the **directory**, not the file inside it, and that is deliberate.
    /// After the 5.13.0 migration both files exist, so "does the file exist?" answers
    /// `true` for the dead copy as well and cannot choose between them. The migrated
    /// directory's presence is the one signal that means "this install has moved on";
    /// once it is there the legacy copy is history, whether or not the new directory
    /// currently holds a sign-in (a signed-out 5.13 user should read as signed out, not
    /// as the unrelated account that legacy file still names).
    ///
    /// Exposed for tests: the ordering is the entire contract, and it needs no disk.
    public static func resolveAuthDirectory(
        candidates: [URL],
        directoryExists: (String) -> Bool
    ) -> URL {
        candidates.first { directoryExists($0.path) } ?? candidates[0]
    }

    public func credential(forAccount account: String) throws -> String? {
        guard account == workBuddyAccount else {
            return try delegate.credential(forAccount: account)
        }

        if let stored = try readCredential() {
            return stored
        }
        return try delegate.credential(forAccount: account)
    }

    /// Writes go to the wrapped store only. The desktop app's file is read-only.
    public func saveCredential(_ credential: String, forAccount account: String) throws {
        try delegate.saveCredential(credential, forAccount: account)
    }

    public func deleteCredential(forAccount account: String) throws {
        try delegate.deleteCredential(forAccount: account)
    }

    /// Read the sign-in and serialize it for the provider.
    ///
    /// Returns nil when there is nothing to read — no file, or a file that carries no
    /// token — so the caller falls through to the delegate. A file that exists but
    /// cannot be opened throws instead: that is the "signed in, credentials unreadable"
    /// case, and silently reporting "not configured" would give the user the one piece
    /// of advice that cannot help.
    private func readCredential() throws -> String? {
        guard FileManager.default.fileExists(atPath: authFileURL.path) else {
            return nil
        }

        let data: Data
        do {
            data = try Data(contentsOf: authFileURL)
        } catch {
            throw WorkBuddyCredentialError.noAuthFile(path: authFileURL.path)
        }

        guard let document = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        let auth = document["auth"] as? [String: Any] ?? [:]
        let account = document["account"] as? [String: Any] ?? [:]

        guard let accessToken = try token(from: auth["accessToken"]) else {
            return nil
        }

        // `account.uid` is the billing identity. It is not secret and the endpoint needs
        // it, so it travels in the credential document rather than being looked up
        // again at request time.
        let userID = (account["uid"] as? String) ?? ""
        let domain = (auth["domain"] as? String) ?? "www.workbuddy.cn"

        let payload: [String: Any] = [
            "accessToken": accessToken,
            "uid": userID,
            "domain": domain,
            "expiresAt": Self.epochMilliseconds(auth["expiresAt"])
        ]
        let serialized = try? JSONSerialization.data(withJSONObject: payload)
        return serialized.flatMap { String(data: $0, encoding: .utf8) }
    }

    /// Resolve one token field, decrypting it when the app stored a wrapper.
    ///
    /// A plain string is used as-is. A wrapper needs the at-rest key; when the key
    /// cannot be obtained this throws the encrypted-credential error rather than
    /// returning nil, because "no credential" and "unreadable credential" are different
    /// problems with different fixes.
    private func token(from value: Any?) throws -> String? {
        if let text = value as? String {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        guard let wrapper = value as? [String: Any],
              WorkBuddyCredentialDecoder.isEncryptedField(wrapper) else {
            return nil
        }

        let key = try resolveKey(expectedKeyID: Self.envelopeKeyID(from: wrapper))
        return try WorkBuddyCredentialDecoder.openField(wrapper, key: key)
    }

    /// Obtain the at-rest key, preferring the in-process cache.
    ///
    /// The envelope names the key it was sealed with, so a cached key can be checked
    /// before it is used: a mismatch means WorkBuddy rotated its key (an upgrade), and
    /// the correct response is to ask the app again rather than to fail.
    private func resolveKey(expectedKeyID: String?) throws -> Data {
        if let cached = Self.cachedKey, expectedKeyID == nil || cached.keyID == expectedKeyID {
            return cached.key
        }

        let payload = try fetchKeyPayload()
        let key = try WorkBuddyCredentialDecoder.deriveKey(payloadJSON: payload)
        Self.cachedKey = (WorkBuddyCredentialDecoder.keyID(for: key), key)
        return key
    }

    private static func envelopeKeyID(from wrapper: [String: Any]) -> String? {
        (try? WorkBuddyCredentialDecoder.parseEnvelope(from: wrapper))?.keyID
    }

    /// Ask the installed app for its key payload.
    ///
    /// The app's binary is run as plain Node (`ELECTRON_RUN_AS_NODE`) and calls into the
    /// native binding that owns the value, so no build-specific constant is frozen into
    /// this app. No stdin, a hard timeout, and stdout is the only thing read.
    private func fetchKeyPayload() throws -> String {
        guard let executable = appExecutablePath ?? Self.locateAppExecutable() else {
            throw WorkBuddyCredentialError.keyUnavailable(reason: "the WorkBuddy desktop app was not found")
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        // The binding is the app's own public surface for this value.
        process.arguments = [
            "-e",
            "try{process.stdout.write(process._linkedBinding('electron_browser_workbuddy_storage').loggerGet())}"
                + "catch(e){process.exitCode=3;process.stderr.write(String(e&&e.message||e))}"
        ]
        process.environment = ProcessInfo.processInfo.environment.merging(
            ["ELECTRON_RUN_AS_NODE": "1"]
        ) { _, new in new }

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr
        process.standardInput = FileHandle.nullDevice

        do {
            try process.run()
        } catch {
            throw WorkBuddyCredentialError.keyUnavailable(reason: error.localizedDescription)
        }

        // A stalled child would block the refresh; kill it rather than wait forever.
        let deadline = Date().addingTimeInterval(WorkBuddyCredentialDecoder.keyFetchTimeout)
        while process.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.02)
        }
        if process.isRunning {
            process.terminate()
            throw WorkBuddyCredentialError.keyUnavailable(reason: "the app did not answer in time")
        }

        let output = stdout.fileHandleForReading.readDataToEndOfFile()
        guard process.terminationStatus == 0,
              let text = String(data: output, encoding: .utf8)?
                  .trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            let message = String(
                data: stderr.fileHandleForReading.readDataToEndOfFile(),
                encoding: .utf8
            )?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            throw WorkBuddyCredentialError.keyUnavailable(
                reason: message.isEmpty ? "the app returned no key" : message
            )
        }
        return text
    }

    /// The installed desktop app's executable, or nil when it is absent.
    ///
    /// The binary is not named after the app — both WorkBuddy bundles ship a binary
    /// called `Electron` — so the name is read from the bundle's own `Info.plist`
    /// instead of assembled from the app name, and the bundle's identifier is checked
    /// first so another Electron app is never launched by mistake.
    public static func locateAppExecutable() -> String? {
        guard let found = installedAppBundle(inBundles: defaultAppBundlePaths),
              let executable = found.plist["CFBundleExecutable"] as? String,
              !executable.isEmpty else {
            return nil
        }
        let path = URL(fileURLWithPath: found.bundlePath)
            .appendingPathComponent("Contents/MacOS")
            .appendingPathComponent(executable)
            .path
        return FileManager.default.isExecutableFile(atPath: path) ? path : nil
    }

    /// The installed desktop app's marketing version, or nil when it cannot be read.
    ///
    /// The billing gateway began refusing requests that do not identify as the WorkBuddy
    /// client (#132), and the honest product string is the version of the very build that
    /// wrote the credential we are reading. The gate only looks for the product name —
    /// measured: `WorkBuddy/abc`, a bare `WorkBuddy`, and a three-versions-old number all
    /// answer 200 — so this number never has to be "current" to keep working; it is
    /// reported because sending a made-up value would be a lie in every log upstream.
    public static func installedAppVersion() -> String? {
        installedAppVersion(inBundles: defaultAppBundlePaths)
    }

    /// Same, against explicit bundle paths. Exposed for tests.
    public static func installedAppVersion(inBundles bundles: [String]) -> String? {
        guard let found = installedAppBundle(inBundles: bundles),
              let version = found.plist["CFBundleShortVersionString"] as? String else {
            return nil
        }
        let trimmed = version.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// The first bundle that really is WorkBuddy, plus its parsed `Info.plist`.
    ///
    /// Both public lookups above go through here so there is exactly one answer to "which
    /// bundle is ours": the identifier check is the guard that keeps a stranger's Electron
    /// app from being launched for its key or credited for its version.
    static func installedAppBundle(inBundles bundles: [String]) -> (bundlePath: String, plist: [String: Any])? {
        for bundle in bundles {
            let plistURL = URL(fileURLWithPath: bundle).appendingPathComponent("Contents/Info.plist")
            guard let plist = NSDictionary(contentsOf: plistURL) as? [String: Any] else { continue }
            guard (plist["CFBundleIdentifier"] as? String) == workBuddyBundleIdentifier else { continue }
            return (bundle, plist)
        }
        return nil
    }

    /// Normalize a stored expiry to epoch milliseconds.
    ///
    /// The desktop document writes milliseconds while the plugin-side copies write
    /// seconds, so the unit cannot be assumed: values below 10^12 are seconds.
    public static func epochMilliseconds(_ value: Any?) -> Double {
        let raw: Double?
        switch value {
        case let number as Double:
            raw = number
        case let number as Int:
            raw = Double(number)
        case let text as String:
            raw = Double(text)
        default:
            raw = nil
        }
        guard let raw, raw > 0 else { return 0 }
        return raw > 1_000_000_000_000 ? raw : raw * 1000
    }

    // MARK: - LocalConfigurationProviding

    /// Point 打开配置 at the auth file, or at its directory when the file is absent so a
    /// signed-out user still lands somewhere useful.
    public func configurationURL(for providerID: ProviderID) -> URL? {
        guard providerID == .workbuddy else {
            // Forward to the wrapped store: answering nil for providers this store does
            // not own would silently disable their 打开配置 button (#83).
            return (delegate as? LocalConfigurationProviding)?.configurationURL(for: providerID)
        }
        if FileManager.default.fileExists(atPath: authFileURL.path) {
            return authFileURL
        }
        if FileManager.default.fileExists(atPath: authDirectoryURL.path) {
            return authDirectoryURL
        }
        return nil
    }
}
