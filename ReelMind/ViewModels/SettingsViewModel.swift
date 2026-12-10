import Foundation
import Observation

@Observable
@MainActor
public final class SettingsViewModel {
    // Local / App Store AI Engine
    public var geminiApiKey: String = ""
    public var geminiModel: String = "gemini-3.5-flash-lite"

    // Optional Homelab / Server Mode
    public var useServerMode: Bool = false
    public var serverURL: String = ""
    public var apiToken: String = ""

    public var isTesting: Bool = false
    public var connectionSuccess: Bool? = nil
    public var statusMessage: String? = nil

    public var isTestingServer: Bool = false
    public var serverConnectionSuccess: Bool? = nil
    public var serverStatusMessage: String? = nil

    // User Self-Registration
    public var authMode: Int = 0 // 0 = Iniciar Sesión con PIN, 1 = Crear Cuenta
    public var registerUsername: String = ""
    public var registerPIN: String = ""
    public var acceptedTerms: Bool = false
    public var isRegistering: Bool = false

    // Vault Management
    public var exportedMarkdown: String = ""
    public var showExportSheet: Bool = false
    public var showRestoreConfirmation: Bool = false
    public var showDeleteAccountConfirmation: Bool = false

    public init() {
        loadSettings()
    }

    public func loadSettings() {
        UserDefaults.migrateSharedKeysIfNeeded()
        KeychainService.shared.migrateFromUserDefaultsIfNeeded(key: "gemini_api_key")
        KeychainService.shared.migrateFromUserDefaultsIfNeeded(key: "reelmind_api_token")

        let defaults = UserDefaults.appGroup
        self.geminiApiKey = KeychainService.shared.get(key: "gemini_api_key") ?? ""
        var savedModel = defaults.string(forKey: "gemini_model") ?? "gemini-3.5-flash-lite"
        if savedModel.contains("2.5") {
            savedModel = "gemini-3.5-flash-lite"
            defaults.set(savedModel, forKey: "gemini_model")
        }
        self.geminiModel = savedModel

        if defaults.object(forKey: "reelmind_use_server_mode") != nil {
            self.useServerMode = defaults.bool(forKey: "reelmind_use_server_mode")
        } else {
            self.useServerMode = false
            defaults.set(false, forKey: "reelmind_use_server_mode")
        }

        let savedURL = defaults.string(forKey: "reelmind_server_url") ?? ""
        self.serverURL = savedURL

        let savedToken = KeychainService.shared.get(key: "reelmind_api_token") ?? ""
        self.apiToken = savedToken
    }

    public func saveSettings() {
        let defaults = UserDefaults.appGroup
        let trimmedKey = geminiApiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        KeychainService.shared.save(key: "gemini_api_key", value: trimmedKey)
        UserDefaults.standard.removeObject(forKey: "gemini_api_key")
        defaults.removeObject(forKey: "gemini_api_key")

        defaults.set(geminiModel, forKey: "gemini_model")
        defaults.set(useServerMode, forKey: "reelmind_use_server_mode")

        let trimmedURL = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedToken = apiToken.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(trimmedURL, forKey: "reelmind_server_url")
        // Do not store a raw short PIN in the Bearer token Keychain slot; only persist full tokens or explicit clear.
        if trimmedToken.isEmpty || trimmedToken.count >= 20 || trimmedToken.contains(".") {
            KeychainService.shared.save(key: "reelmind_api_token", value: trimmedToken)
        }
        UserDefaults.standard.removeObject(forKey: "reelmind_api_token")
        defaults.removeObject(forKey: "reelmind_api_token")

        statusMessage = "Settings saved securely."
    }

    public func testServerConnection() async {
        isTestingServer = true
        serverConnectionSuccess = nil
        serverStatusMessage = nil

        defer { isTestingServer = false }

        saveSettings()

        do {
            let trimmedPin = apiToken.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedPin.isEmpty {
                _ = try await APIClient.shared.loginWithPIN(pin: trimmedPin)
            }
            let status = try await APIClient.shared.checkAuthStatus()
            if status.authRequired && !status.isAuthenticated {
                serverConnectionSuccess = false
                serverStatusMessage = Locale.current.language.languageCode?.identifier == "es"
                    ? "PIN incorrecto o sesión no autorizada."
                    : "Incorrect PIN or unauthorized session."
            } else {
                serverConnectionSuccess = true
                serverStatusMessage = Locale.current.language.languageCode?.identifier == "es"
                    ? "¡Conectado al servidor ReelMind con éxito!"
                    : "Connected to ReelMind server successfully!"
            }
        } catch {
            serverConnectionSuccess = false
            serverStatusMessage = "Error del servidor: \(error.localizedDescription)"
        }
    }

    public func registerAccount() async {
        isRegistering = true
        serverConnectionSuccess = nil
        serverStatusMessage = nil
        defer { isRegistering = false }

        let cleanUser = registerUsername.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let cleanPin = registerPIN.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanUser.isEmpty else {
            serverConnectionSuccess = false
            serverStatusMessage = Locale.current.language.languageCode?.identifier == "es"
                ? "Por favor, introduce un nombre de usuario."
                : "Please enter a username."
            return
        }

        guard cleanPin.count >= 4 else {
            serverConnectionSuccess = false
            serverStatusMessage = Locale.current.language.languageCode?.identifier == "es"
                ? "El PIN debe tener al menos 4 caracteres."
                : "The PIN must be at least 4 characters."
            return
        }

        guard acceptedTerms else {
            serverConnectionSuccess = false
            serverStatusMessage = Locale.current.language.languageCode?.identifier == "es"
                ? "Debes aceptar los Términos de Servicio y la Política de Privacidad."
                : "You must accept the Terms of Service and Privacy Policy."
            return
        }

        saveSettings()

        do {
            let success = try await APIClient.shared.registerUser(username: cleanUser, pin: cleanPin, acceptedTerms: acceptedTerms)
            if success {
                serverConnectionSuccess = true
                serverStatusMessage = Locale.current.language.languageCode?.identifier == "es"
                    ? "¡Cuenta @\(cleanUser) registrada y conectada con éxito!"
                    : "Account @\(cleanUser) registered and connected successfully!"
                authMode = 0
                registerUsername = ""
                registerPIN = ""
                acceptedTerms = false
            }
        } catch {
            serverConnectionSuccess = false
            serverStatusMessage = "Error: \(error.localizedDescription)"
        }
    }

    public func testConnection() async {
        if useServerMode {
            isTesting = true
            connectionSuccess = nil
            statusMessage = nil
            defer { isTesting = false }

            await testServerConnection()
            self.connectionSuccess = self.serverConnectionSuccess
            self.statusMessage = self.serverStatusMessage
        } else {
            saveSettings()
            isTesting = true
            connectionSuccess = nil
            statusMessage = nil

            defer {
                isTesting = false
            }

            // Test local Gemini API Key
            guard !geminiApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                connectionSuccess = false
                statusMessage = "Please enter your Gemini API Key first."
                return
            }

            do {
                try await GeminiService.shared.testApiKey()
                connectionSuccess = true
                statusMessage = Locale.current.language.languageCode?.identifier == "es"
                    ? "¡Motor Gemini verificado y listo!"
                    : "Gemini AI Engine verified and ready!"
            } catch {
                connectionSuccess = false
                statusMessage = "Gemini Error: \(error.localizedDescription)"
            }
        }
    }

    public func prepareExport() async {
        self.exportedMarkdown = await LocalVaultService.shared.exportVaultAsMarkdown()
        self.showExportSheet = true
    }

    public func restoreSampleVault() async {
        await LocalVaultService.shared.restoreSampleReels()
        statusMessage = "Sample reels restored to vault."
    }

    public func deleteAccountAndData() async {
        if useServerMode && !apiToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            do {
                try await APIClient.shared.deleteAccount()
            } catch {
                serverConnectionSuccess = false
                serverStatusMessage = "Error eliminando cuenta en servidor: \(error.localizedDescription)"
                return
            }
        }
        KeychainService.shared.delete(key: "reelmind_api_token")
        KeychainService.shared.delete(key: "gemini_api_key")
        await LocalVaultService.shared.saveReels([])
        await LocalVaultService.shared.savePrompts([])
        await LocalVaultService.shared.saveFolders([])
        let appGroupDefaults = UserDefaults.appGroup
        for key in ["reelmind_server_url", "reelmind_use_server_mode", "gemini_model", "reelmind_custom_tools", "saved_prompt_categories_personal"] {
            appGroupDefaults.removeObject(forKey: key)
        }
        for key in appGroupDefaults.dictionaryRepresentation().keys where key.hasPrefix("saved_prompt_categories_") {
            appGroupDefaults.removeObject(forKey: key)
        }
        AppLockService.shared.isBiometricEnabled = false
        AppLockService.shared.isLocked = false
        URLCache.shared.removeAllCachedResponses()
        apiToken = ""
        geminiApiKey = ""
        serverURL = ""
        useServerMode = false
        acceptedTerms = false
        statusMessage = "Cuenta y datos locales eliminados permanentemente."
    }
}
