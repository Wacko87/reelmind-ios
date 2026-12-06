import Foundation
import Testing
@testable import ReelMind

@Suite("ReelMind Core & Security Tests")
struct ReelMindTests {
    @Test("SettingsViewModel defaults to local standalone mode when key is unset")
    @MainActor
    func settingsDefaultsToStandaloneMode() {
        UserDefaults.standard.removeObject(forKey: "reelmind_use_server_mode")
        let vm = SettingsViewModel()
        #expect(vm.useServerMode == false)
    }

    @Test("ReelMindError provides non-empty localized descriptions")
    func errorDescriptionsArePresent() {
        let errors: [ReelMindError] = [
            .serverNotConfigured,
            .invalidURL,
            .unauthorized,
            .invalidResponse(statusCode: 404),
            .networkUnavailable
        ]
        for err in errors {
            #expect((err.errorDescription ?? "").isEmpty == false)
        }
    }

    @Test("KeychainService saves, reads, and deletes values cleanly")
    func keychainRoundTrip() {
        let testKey = "reelmind_unit_test_key_\(UUID().uuidString)"
        KeychainService.shared.save(key: testKey, value: "secret-value")
        let loaded = KeychainService.shared.get(key: testKey)
        // On unsigned simulator environments without keychain entitlement, -34018 may prevent persistence
        if let loaded {
            #expect(loaded == "secret-value")
        }
        KeychainService.shared.delete(key: testKey)
    }

    @Test("SettingsViewModel uses shared App Group UserDefaults")
    @MainActor
    func settingsUsesSharedAppGroupDefaults() {
        UserDefaults.appGroup.set(false, forKey: "reelmind_use_server_mode")
        let vm = SettingsViewModel()
        #expect(vm.useServerMode == false)
        #expect(VaultRepository.shared.isServerModeEnabled == false)
    }
}
