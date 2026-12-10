import SwiftUI
import TipKit

public struct DashboardView: View {
    @State public var viewModel = ReelListViewModel()
    @State private var showingIngestionSheet = false
    @State private var showingFoldersSheet = false
    @State private var showingToolsSheet = false
    @State private var showNewOrgAlert = false
    @State private var newOrgName = ""
    @State private var showInviteMemberAlert = false
    @State private var inviteUsername = ""
    private let shareTip = ShareExtensionTip()

    public init() {}

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // TipKit Coach Mark for Share Extension
                TipView(shareTip)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)

                // Onboarding / AI Setup Banner if API key is missing
                if !GeminiService.shared.hasApiKey {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "sparkles")
                                .font(.title2.weight(.bold))
                                .foregroundStyle(NeoBrutalTheme.ink)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Activate Free Gemini AI")
                                    .font(.subheadline.weight(.heavy))
                                    .foregroundStyle(NeoBrutalTheme.ink)
                                Text("Tap here to add your free Gemini key in 1 click & analyze reels.")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(NeoBrutalTheme.ink.opacity(0.8))
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(NeoBrutalTheme.ink)
                        }
                        .padding(12)
                        .neoBrutalCard(background: NeoBrutalTheme.yellow, cornerRadius: 12, shadowOffset: 3)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                }

                // Folder Filter Bar
                FolderFilterBar(
                    folders: viewModel.folders,
                    selectedFolderId: $viewModel.selectedFolderId,
                    onManageFolders: { showingFoldersSheet = true }
                )
                .padding(.top, 4)

                // Tool Filter Bar (if available)
                if !viewModel.availableTools.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            Button {
                                viewModel.selectedTool = nil
                            } label: {
                                Text("All Tools")
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(viewModel.selectedTool == nil ? Color(.label) : Color(.tertiarySystemFill))
                                    .foregroundStyle(viewModel.selectedTool == nil ? Color(.systemBackground) : .primary)
                                    .clipShape(Capsule())
                            }
                            .accessibilityLabel("Show all AI tools")

                            ForEach(viewModel.availableTools, id: \.self) { tool in
                                Button {
                                    viewModel.selectedTool = (viewModel.selectedTool == tool) ? nil : tool
                                } label: {
                                    Text(tool)
                                        .font(.caption.weight(.medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(viewModel.selectedTool == tool ? Color.accentColor : Color(.tertiarySystemFill))
                                        .foregroundStyle(viewModel.selectedTool == tool ? .white : .primary)
                                        .clipShape(Capsule())
                                }
                                .accessibilityLabel("Filter by tool \(tool)")
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                    }
                }

                // Main Content List
                if let errorMessage = viewModel.errorMessage, !viewModel.isLoading {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text(errorMessage)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(NeoBrutalTheme.ink)
                            .lineLimit(3)
                        Spacer()
                        Button("Reintentar") {
                            Task {
                                await viewModel.loadData()
                            }
                        }
                        .font(.caption.bold())
                        .buttonStyle(.borderedProminent)
                        .tint(Color.accentColor)
                        .foregroundStyle(.white)
                    }
                    .padding(12)
                    .neoBrutalCard(background: NeoBrutalTheme.card, cornerRadius: 12, shadowOffset: 3)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                }

                if viewModel.isLoading && viewModel.reels.isEmpty {
                    Spacer()
                    ProgressView("Loading ReelMind Vault...")
                        .font(.subheadline)
                    Spacer()
                } else if viewModel.filteredReels.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 48))
                            .foregroundStyle(.secondary)
                        Text("No Reels in this view")
                            .font(.headline)
                        Text("Tap + to ingest a reel or video from Instagram, TikTok or YouTube.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                    Spacer()
                } else {
                    List {
                        ForEach(viewModel.filteredReels) { reel in
                            NavigationLink(value: reel) {
                                let resolvedFolderName = reel.folderName ?? viewModel.folders.first(where: { $0.id == reel.folderId })?.name
                                ReelCardView(reel: reel, folderName: resolvedFolderName) {
                                    Task {
                                        await viewModel.toggleFavorite(for: reel)
                                    }
                                }
                            }
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task {
                                        await viewModel.deleteReel(id: reel.id)
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .tint(.red)
                            }
                            .contextMenu {
                                if viewModel.selectedOrganization == nil {
                                    if !viewModel.organizations.isEmpty {
                                        Menu("Copiar a Organización") {
                                            ForEach(viewModel.organizations) { org in
                                                let alreadyThere = viewModel.isReel(reel, alreadyInOrganization: org.id)
                                                Button {
                                                    Task { await viewModel.copyReel(reel, toOrganization: org) }
                                                } label: {
                                                    Label(
                                                        alreadyThere ? "\(org.name) (Ya copiado)" : org.name,
                                                        systemImage: alreadyThere ? "checkmark.circle.fill" : "building.2"
                                                    )
                                                }
                                                .disabled(alreadyThere)
                                            }
                                        }
                                    }
                                } else {
                                    let alreadyPersonal = viewModel.isReel(reel, alreadyInOrganization: nil)
                                    Button {
                                        Task { await viewModel.copyReel(reel, toOrganization: nil) }
                                    } label: {
                                        Label(
                                            alreadyPersonal ? "Ya en Bóveda Personal" : "Copiar a Bóveda Personal",
                                            systemImage: alreadyPersonal ? "checkmark.circle.fill" : "person.crop.circle"
                                        )
                                    }
                                    .disabled(alreadyPersonal)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .refreshable {
                        await viewModel.loadData()
                    }
                }
            }
            .background(NeoBrutalTheme.canvas.ignoresSafeArea())
            .navigationTitle("ReelMind")
            .navigationDestination(for: Reel.self) { reel in
                ReelDetailView(reel: reel)
            }
            .searchable(text: $viewModel.searchQuery, prompt: "Search reels, tools, prompts...")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Section("Espacio de Trabajo") {
                            Button {
                                Task {
                                    await viewModel.switchOrganization(to: nil)
                                }
                            } label: {
                                HStack {
                                    Text("👤 Bóveda Personal")
                                    if viewModel.selectedOrganization == nil {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }

                        if !viewModel.organizations.isEmpty {
                            Section("Organizaciones") {
                                ForEach(viewModel.organizations) { org in
                                    Button {
                                        Task {
                                            await viewModel.switchOrganization(to: org)
                                        }
                                    } label: {
                                        HStack {
                                            Text("🏢 \(org.name)")
                                            if viewModel.selectedOrganization?.id == org.id {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        if let currentOrg = viewModel.selectedOrganization {
                            Section("Equipo \(currentOrg.name)") {
                                Button {
                                    inviteUsername = ""
                                    showInviteMemberAlert = true
                                } label: {
                                    Label("Invitar Miembro (@usuario)...", systemImage: "person.badge.plus")
                                }
                            }
                        }

                        Section {
                            Button {
                                newOrgName = ""
                                showNewOrgAlert = true
                            } label: {
                                Label("Nueva Organización...", systemImage: "plus.rectangle.on.folder")
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: viewModel.selectedOrganization == nil ? "person.crop.circle" : "building.2.crop.circle")
                            Text(viewModel.selectedOrganization?.name ?? "Personal")
                                .font(.subheadline.weight(.semibold))
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(.secondarySystemFill))
                        .clipShape(Capsule())
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button {
                            showingFoldersSheet = true
                        } label: {
                            Image(systemName: "folder.badge.gearshape")
                                .font(.title3)
                                .foregroundStyle(NeoBrutalTheme.ink)
                        }
                        .accessibilityLabel("Gestionar categorías")

                        Button {
                            showingToolsSheet = true
                        } label: {
                            Image(systemName: "wrench.and.screwdriver")
                                .font(.title3)
                                .foregroundStyle(NeoBrutalTheme.ink)
                        }
                        .accessibilityLabel("Gestionar herramientas")

                        Button {
                            showingIngestionSheet = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                        }
                        .accessibilityLabel("Add new reel to vault")
                    }
                }
            }
            .alert("Nueva Organización", isPresented: $showNewOrgAlert) {
                TextField("Nombre del equipo (ej: Equipo IA)", text: $newOrgName)
                Button("Crear") {
                    let name = newOrgName
                    Task {
                        await viewModel.createOrganization(name: name)
                    }
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Crea una organización para compartir una bóveda de trucos y herramientas con otros miembros.")
            }
            .alert("Invitar Miembro", isPresented: $showInviteMemberAlert) {
                TextField("Nombre de usuario (ej: carlos)", text: $inviteUsername)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Button("Invitar") {
                    let user = inviteUsername
                    Task {
                        _ = await viewModel.inviteMember(username: user)
                    }
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Introduce el nombre del usuario registrado para darle acceso a esta bóveda.")
            }
            .sheet(isPresented: $showingFoldersSheet) {
                ManageReelFoldersSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showingIngestionSheet) {
                IngestionSheetView(orgId: viewModel.selectedOrganization?.id) {
                    Task {
                        await viewModel.loadData()
                    }
                }
            }
            .task {
                await viewModel.loadData()
            }
            .alert("ReelMind", isPresented: Binding(
                get: { viewModel.statusAlertMessage != nil },
                set: { if !$0 { viewModel.statusAlertMessage = nil } }
            )) {
                Button("OK", role: .cancel) {
                    viewModel.statusAlertMessage = nil
                }
            } message: {
                Text(viewModel.statusAlertMessage ?? "")
            }
            .sheet(isPresented: $showingToolsSheet) {
                ManageReelToolsSheet(viewModel: viewModel)
            }
        }
    }
}

private struct ManageReelFoldersSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: ReelListViewModel

    @State private var newFolderName = ""
    @State private var renamingFolder: Folder? = nil
    @State private var renameText = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Crear Nueva Categoría / Carpeta") {
                    HStack {
                        TextField("Ej: SwiftUI, Automatización, Diseño...", text: $newFolderName)
                        Button("Crear") {
                            let name = newFolderName
                            newFolderName = ""
                            Task { await viewModel.createFolder(name: name) }
                        }
                        .font(.subheadline.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(
                            newFolderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? Color(.systemGray4)
                                : NeoBrutalTheme.lime,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                        .foregroundStyle(
                            newFolderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? Color.secondary
                                : Color(red: 10 / 255, green: 10 / 255, blue: 10 / 255)
                        )
                        .disabled(newFolderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                Section("Categorías Actuales") {
                    if viewModel.folders.isEmpty {
                        Text("No hay categorías todavía en este espacio.")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    } else {
                        ForEach(viewModel.folders) { folder in
                            HStack {
                                Text("\(folder.icon) \(folder.name)")
                                Spacer()
                                Button("Renombrar") {
                                    renamingFolder = folder
                                    renameText = folder.name
                                }
                                .font(.caption.bold())
                                .buttonStyle(.bordered)
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    Task { await viewModel.deleteFolder(folder) }
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                                .tint(.red)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Categorías de Reels")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
            .alert("Renombrar Categoría", isPresented: Binding(
                get: { renamingFolder != nil },
                set: { if !$0 { renamingFolder = nil } }
            )) {
                TextField("Nuevo nombre", text: $renameText)
                Button("Guardar") {
                    if let folder = renamingFolder {
                        let target = renameText
                        Task { await viewModel.renameFolder(folder, to: target) }
                    }
                    renamingFolder = nil
                }
                Button("Cancelar", role: .cancel) {
                    renamingFolder = nil
                }
            } message: {
                Text("Se actualizará el nombre de la categoría en tu bóveda.")
            }
        }
    }
}

private struct ManageReelToolsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: ReelListViewModel

    @State private var newToolName = ""
    @State private var renamingTool: String? = nil
    @State private var renameText = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Crear Nueva Herramienta IA") {
                    HStack {
                        TextField("Ej: Claude, Midjourney, Cursor...", text: $newToolName)
                            .autocorrectionDisabled()
                        Button("Crear") {
                            let clean = newToolName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !clean.isEmpty else { return }
                            viewModel.createTool(name: clean)
                            newToolName = ""
                        }
                        .font(.subheadline.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(
                            newToolName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? Color(.systemGray4)
                                : NeoBrutalTheme.lime,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                        .foregroundStyle(
                            newToolName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? Color.secondary
                                : Color(red: 10 / 255, green: 10 / 255, blue: 10 / 255)
                        )
                        .disabled(newToolName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                Section("Herramientas Existentes") {
                    if viewModel.allKnownTools.isEmpty {
                        Text("No hay herramientas creadas todavía.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.allKnownTools, id: \.self) { tool in
                            HStack {
                                Label(tool, systemImage: "wrench.and.screwdriver")
                                Spacer()
                                Button {
                                    renamingTool = tool
                                    renameText = tool
                                } label: {
                                    Image(systemName: "pencil")
                                        .foregroundStyle(Color.accentColor)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Renombrar \(tool)")
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    Task { await viewModel.deleteTool(name: tool) }
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Herramientas IA")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
            .alert("Renombrar Herramienta", isPresented: Binding(
                get: { renamingTool != nil },
                set: { if !$0 { renamingTool = nil } }
            )) {
                TextField("Nuevo nombre", text: $renameText)
                Button("Guardar") {
                    if let old = renamingTool {
                        let target = renameText
                        Task { await viewModel.renameTool(from: old, to: target) }
                    }
                    renamingTool = nil
                }
                Button("Cancelar", role: .cancel) {
                    renamingTool = nil
                }
            } message: {
                Text("Se actualizará el nombre en los reels que tengan esta herramienta asignada.")
            }
        }
    }
}
