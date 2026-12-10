import Foundation

public final class VaultRepository: Sendable {
    public static let shared = VaultRepository()

    private init() {}

    public var isServerModeEnabled: Bool {
        UserDefaults.migrateSharedKeysIfNeeded()
        return UserDefaults.appGroup.bool(forKey: "reelmind_use_server_mode")
    }

    public func fetchReels(folderId: String? = nil, orgId: String? = nil) async throws -> [Reel] {
        if isServerModeEnabled {
            return try await APIClient.shared.fetchReels(folderId: folderId, orgId: orgId)
        } else {
            let all = await LocalVaultService.shared.loadReels()
            return all.filter { reel in
                if reel.orgId != orgId { return false }
                if let folderId = folderId, !folderId.isEmpty {
                    return reel.folderId == folderId
                }
                return true
            }
        }
    }

    public func fetchFolders(orgId: String? = nil) async throws -> [Folder] {
        if isServerModeEnabled {
            return try await APIClient.shared.fetchFolders(orgId: orgId)
        } else {
            let folders = await LocalVaultService.shared.loadFolders()
            let reels = await LocalVaultService.shared.loadReels().filter { $0.orgId == orgId }
            return folders.map { folder in
                let count = reels.filter { $0.folderId == folder.id }.count
                var updated = folder
                updated.reelCount = count
                updated.totalReelCount = count
                return updated
            }
        }
    }

    public func createFolder(name: String, icon: String = "📁", orgId: String? = nil) async throws -> Folder {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if isServerModeEnabled {
            return try await APIClient.shared.createFolder(request: FolderCreateRequest(name: cleanName, icon: icon, orgId: orgId))
        } else {
            let folder = Folder(name: cleanName, icon: icon, orgId: orgId)
            await LocalVaultService.shared.addFolder(folder)
            return folder
        }
    }

    public func renameFolder(id: String, name: String) async throws {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if isServerModeEnabled {
            try await APIClient.shared.updateFolder(id: id, name: cleanName)
        } else {
            await LocalVaultService.shared.renameFolder(id: id, name: cleanName)
        }
    }

    public func deleteFolder(id: String) async throws {
        if isServerModeEnabled {
            try await APIClient.shared.deleteFolder(id: id)
        } else {
            await LocalVaultService.shared.deleteFolder(id: id)
        }
    }

    public func analyzeReel(url: String, folderId: String? = nil, orgId: String? = nil) async throws -> Reel {
        if isServerModeEnabled {
            return try await APIClient.shared.analyzeReel(url: url, folderId: folderId, orgId: orgId)
        } else {
            var reel = try await GeminiService.shared.analyzeContent(urlOrText: url)
            reel.folderId = folderId
            reel.aiTools = []
            await LocalVaultService.shared.addOrUpdateReel(reel)
            return reel
        }
    }

    public func fetchOrganizations() async throws -> [Organization] {
        if isServerModeEnabled {
            return try await APIClient.shared.fetchOrganizations()
        }
        return []
    }

    public func createOrganization(name: String, description: String = "") async throws -> Organization {
        if isServerModeEnabled {
            return try await APIClient.shared.createOrganization(name: name, description: description)
        }
        throw ReelMindError.serverNotConfigured
    }

    public func updateReel(id: String, update: ReelUpdateRequest) async throws -> Reel {
        if isServerModeEnabled {
            return try await APIClient.shared.updateReel(id: id, update: update)
        } else {
            var existing = await LocalVaultService.shared.loadReels()
            guard let index = existing.firstIndex(where: { $0.id == id }) else {
                throw ReelMindError.serverError(message: "Reel not found in local vault.")
            }
            var reel = existing[index]
            if let status = update.status { reel.status = status }
            if let notes = update.userNotes { reel.userNotes = notes }
            if let title = update.title { reel.title = title }
            if let tags = update.tags { reel.tags = tags }
            if let aiTools = update.aiTools { reel.aiTools = aiTools }
            if let folderId = update.folderId {
                if folderId.isEmpty {
                    reel.folderId = nil
                    reel.folderName = nil
                } else {
                    reel.folderId = folderId
                    let folders = await LocalVaultService.shared.loadFolders()
                    reel.folderName = folders.first(where: { $0.id == folderId })?.name
                }
            }
            existing[index] = reel
            await LocalVaultService.shared.saveReels(existing)
            return reel
        }
    }

    public func deleteReel(id: String) async throws {
        if isServerModeEnabled {
            try await APIClient.shared.deleteReel(id: id)
        } else {
            await LocalVaultService.shared.deleteReel(id: id)
        }
    }

    public func copyReel(_ reel: Reel, toOrganization targetOrgId: String?) async throws -> Reel {
        if isServerModeEnabled {
            return try await APIClient.shared.copyReel(id: reel.id, toOrganization: targetOrgId)
        } else {
            let existing = await LocalVaultService.shared.loadReels().filter { $0.orgId == targetOrgId }
            let targetNorm = URLValidator.normalizedURL(reel.url)
            if let dup = existing.first(where: { URLValidator.normalizedURL($0.url) == targetNorm }) {
                throw ReelMindError.serverError(message: "Este reel ya existe en el espacio destino: «\(dup.title)».")
            }
            let now = ISO8601DateFormatter().string(from: Date())
            var copy = reel
            copy = Reel(
                id: UUID().uuidString,
                url: reel.url,
                platform: reel.platform,
                author: reel.author,
                authorUrl: reel.authorUrl,
                originalTitle: reel.originalTitle,
                thumbnailUrl: reel.thumbnailUrl,
                duration: reel.duration,
                title: reel.title,
                summary: reel.summary,
                aiTools: reel.aiTools,
                keySteps: reel.keySteps,
                prompts: reel.prompts,
                tags: reel.tags,
                difficulty: reel.difficulty,
                estimatedTime: reel.estimatedTime,
                status: reel.status,
                userNotes: reel.userNotes,
                folderId: nil,
                folderName: nil,
                orgId: targetOrgId,
                mediaType: reel.mediaType,
                images: reel.images,
                isDuplicate: false,
                createdAt: now,
                updatedAt: now
            )
            await LocalVaultService.shared.addOrUpdateReel(copy)
            return copy
        }
    }

    public func optimizePrompt(prompt: String, targetModel: String) async throws -> [PromptVariation] {
        if isServerModeEnabled {
            let req = PromptOptimizeRequest(prompt: prompt, targetModel: targetModel)
            let res = try await APIClient.shared.optimizePrompt(request: req)
            return res.variations
        } else {
            return try await GeminiService.shared.optimizePrompt(prompt: prompt, targetModel: targetModel)
        }
    }

    public func askVault(question: String, orgId: String? = nil) async throws -> (answer: String, citations: [VaultCitation]) {
        if isServerModeEnabled {
            let res = try await APIClient.shared.askVault(question: question, orgId: orgId)
            return (res.answer, res.citations)
        } else {
            let reels = await LocalVaultService.shared.loadReels()
            var context = ""
            var citations: [VaultCitation] = []
            for reel in reels {
                context += "Reel Title: \(reel.title)\nTools: \(reel.aiTools.joined(separator: ", "))\nSummary: \(reel.summary)\nPrompts: \(reel.prompts.joined(separator: " | "))\nSteps: \(reel.keySteps.joined(separator: "; "))\n\n"
                citations.append(VaultCitation(reelId: reel.id, title: reel.title, platform: reel.platform, tools: reel.aiTools))
            }
            let answer = try await GeminiService.shared.askVault(question: question, vaultContext: context)
            return (answer, citations)
        }
    }

    // MARK: - Saved Prompts (Personal & Organization Sync)

    public func fetchSavedPrompts(orgId: String? = nil) async throws -> [SavedPrompt] {
        if isServerModeEnabled {
            return try await APIClient.shared.fetchSavedPrompts(orgId: orgId)
        } else {
            let all = await LocalVaultService.shared.loadPrompts()
            return all.filter { $0.orgId == orgId }
        }
    }

    public func createSavedPrompt(_ prompt: SavedPrompt) async throws -> SavedPrompt {
        if isServerModeEnabled {
            return try await APIClient.shared.createSavedPrompt(prompt)
        } else {
            await LocalVaultService.shared.addOrUpdatePrompt(prompt)
            return prompt
        }
    }

    public func updateSavedPrompt(_ prompt: SavedPrompt) async throws -> SavedPrompt {
        if isServerModeEnabled {
            return try await APIClient.shared.updateSavedPrompt(id: prompt.id, prompt: prompt)
        } else {
            await LocalVaultService.shared.addOrUpdatePrompt(prompt)
            return prompt
        }
    }

    public func deleteSavedPrompt(id: String) async throws {
        if isServerModeEnabled {
            try await APIClient.shared.deleteSavedPrompt(id: id)
        } else {
            await LocalVaultService.shared.deletePrompt(id: id)
        }
    }

    public func analyzeAndTranslatePrompt(_ text: String, categories: [String]) async throws -> GeminiService.PromptAutoMetadata {
        if isServerModeEnabled && !GeminiService.shared.hasApiKey {
            return try await APIClient.shared.analyzeAndTranslateSavedPrompt(text, categories: categories)
        }
        return try await GeminiService.shared.analyzeAndTranslatePrompt(text, availableCategories: categories)
    }
}
