import SwiftUI

public struct SavedPromptsView: View {
    @State private var viewModel = SavedPromptsViewModel()
    @State private var showingEditor = false
    @State private var showingCategoriesSheet = false
    @State private var editingPrompt: SavedPrompt? = nil

    public init() {}

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !viewModel.filterBarCategories.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Button {
                                viewModel.selectedCategoryFilter = nil
                            } label: {
                                Text("Todos")
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .foregroundStyle(NeoBrutalTheme.ink)
                                    .neoBrutalPill(background: viewModel.selectedCategoryFilter == nil ? NeoBrutalTheme.lime : NeoBrutalTheme.card)
                            }

                            ForEach(viewModel.filterBarCategories, id: \.self) { category in
                                Button {
                                    viewModel.selectedCategoryFilter = (viewModel.selectedCategoryFilter == category) ? nil : category
                                } label: {
                                    Label(category, systemImage: "folder.fill")
                                        .font(.caption.weight(.bold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .foregroundStyle(NeoBrutalTheme.ink)
                                        .neoBrutalPill(background: viewModel.selectedCategoryFilter == category ? NeoBrutalTheme.lime : NeoBrutalTheme.card)
                                }
                            }

                            Button {
                                showingCategoriesSheet = true
                            } label: {
                                Label("Gestionar", systemImage: "folder.badge.plus")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .foregroundStyle(NeoBrutalTheme.ink)
                                    .background(NeoBrutalTheme.canvas, in: Capsule())
                                    .overlay(Capsule().stroke(NeoBrutalTheme.ink.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])))
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    }
                }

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
                            Task { await viewModel.loadPrompts() }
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

                if viewModel.isLoading && viewModel.prompts.isEmpty {
                    Spacer()
                    ProgressView("Cargando prompts...")
                    Spacer()
                } else if viewModel.filteredPrompts.isEmpty {
                    Spacer()
                    VStack(spacing: 14) {
                        Image(systemName: "text.book.closed.fill")
                            .font(.system(size: 46))
                            .foregroundStyle(NeoBrutalTheme.muted)

                        Text("Sin prompts refinados aún")
                            .font(.headline.weight(.heavy))
                            .foregroundStyle(NeoBrutalTheme.ink)

                        Text("Sintetiza los aprendizajes de tus vídeos y guarda aquí tus prompts definitivos listos para copiar y pegar.")
                            .font(.subheadline)
                            .foregroundStyle(NeoBrutalTheme.muted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)

                        Button {
                            editingPrompt = nil
                            showingEditor = true
                        } label: {
                            Label("Nuevo Prompt", systemImage: "plus")
                                .font(.subheadline.weight(.heavy))
                                .foregroundStyle(NeoBrutalTheme.ink)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 10)
                                .neoBrutalCard(background: NeoBrutalTheme.lime, cornerRadius: 12, shadowOffset: 3)
                        }
                        .padding(.top, 4)
                    }
                    Spacer()
                } else {
                    List {
                        ForEach(viewModel.filteredPrompts) { prompt in
                            SavedPromptCard(
                                prompt: prompt,
                                isInOrganization: viewModel.selectedOrganization != nil,
                                organizations: viewModel.organizations,
                                isAlreadyInPersonal: viewModel.isPrompt(prompt, alreadyInOrganization: nil),
                                isAlreadyInAllOrgs: viewModel.isPromptInAllOrganizations(prompt),
                                isInOrg: { orgId in viewModel.isPrompt(prompt, alreadyInOrganization: orgId) },
                                onCopy: { viewModel.copyPrompt(prompt.content) },
                                onCopyEnglish: { viewModel.copyPrompt(prompt.englishContent) },
                                onToggleFavorite: {
                                    Task { await viewModel.toggleFavorite(for: prompt) }
                                },
                                onEdit: {
                                    editingPrompt = prompt
                                    showingEditor = true
                                },
                                onTransfer: { targetOrg in
                                    Task { await viewModel.copyPrompt(prompt, toOrganization: targetOrg) }
                                }
                            )
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task { await viewModel.deletePrompt(id: prompt.id) }
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                                .tint(.red)
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .refreshable {
                        await viewModel.loadPrompts()
                    }
                }
            }
            .background(NeoBrutalTheme.canvas.ignoresSafeArea())
            .navigationTitle("Mis Prompts")
            .searchable(text: $viewModel.searchQuery, prompt: "Buscar prompts, tema, modelo o etiquetas...")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            Task { await viewModel.switchOrganization(to: nil) }
                        } label: {
                            HStack {
                                Text("👤 Bóveda Personal")
                                if viewModel.selectedOrganization == nil {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }

                        if !viewModel.organizations.isEmpty {
                            Section("Organizaciones") {
                                ForEach(viewModel.organizations) { org in
                                    Button {
                                        Task { await viewModel.switchOrganization(to: org) }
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
                            showingCategoriesSheet = true
                        } label: {
                            Image(systemName: "folder.badge.gearshape")
                                .font(.title3)
                                .foregroundStyle(NeoBrutalTheme.ink)
                        }
                        .accessibilityLabel("Gestionar categorías")

                        Button {
                            editingPrompt = nil
                            showingEditor = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                        }
                        .accessibilityLabel("Nuevo prompt refinado")
                    }
                }
            }
            .sheet(isPresented: $showingCategoriesSheet) {
                ManageCategoriesSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showingEditor) {
                PromptEditorSheet(
                    existing: editingPrompt,
                    availableCategories: viewModel.allKnownCategories
                ) { title, content, englishContent, model, category, tags in
                    Task {
                        await viewModel.savePrompt(
                            existing: editingPrompt,
                            title: title,
                            content: content,
                            englishContent: englishContent,
                            targetModel: model,
                            category: category,
                            tagsText: tags
                        )
                    }
                }
            }
            .sensoryFeedback(.success, trigger: viewModel.copyAlert)
            .alert("¡Prompt copiado!", isPresented: $viewModel.copyAlert) {
                Button("OK", role: .cancel) {}
            }
            .alert("Prompts", isPresented: Binding(
                get: { viewModel.statusAlertMessage != nil },
                set: { if !$0 { viewModel.statusAlertMessage = nil } }
            )) {
                Button("OK", role: .cancel) {
                    viewModel.statusAlertMessage = nil
                }
            } message: {
                Text(viewModel.statusAlertMessage ?? "")
            }
            .task {
                await viewModel.loadPrompts()
            }
        }
    }
}

private struct SavedPromptCard: View {
    let prompt: SavedPrompt
    let isInOrganization: Bool
    let organizations: [Organization]
    let isAlreadyInPersonal: Bool
    let isAlreadyInAllOrgs: Bool
    let isInOrg: (String) -> Bool
    let onCopy: () -> Void
    let onCopyEnglish: () -> Void
    let onToggleFavorite: () -> Void
    let onEdit: () -> Void
    let onTransfer: (Organization?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "folder.fill")
                    Text(prompt.category.uppercased())
                }
                .font(.caption2.weight(.heavy))
                .foregroundStyle(NeoBrutalTheme.ink)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(NeoBrutalTheme.yellow, in: Capsule())
                .overlay(Capsule().stroke(NeoBrutalTheme.ink, lineWidth: 1.5))

                Text(prompt.targetModel)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(NeoBrutalTheme.muted)

                Spacer()

                Button(action: onToggleFavorite) {
                    Image(systemName: prompt.isFavorite ? "heart.fill" : "heart")
                        .foregroundStyle(prompt.isFavorite ? .red : NeoBrutalTheme.ink)
                        .font(.subheadline.weight(.bold))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(prompt.isFavorite ? "Quitar de favoritos" : "Marcar como favorito")
            }

            Text(prompt.title)
                .font(.headline.weight(.heavy))
                .foregroundStyle(NeoBrutalTheme.ink)

            Text(prompt.content)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(NeoBrutalTheme.ink.opacity(0.85))
                .lineLimit(5)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(prompt.englishContent.isEmpty ? NeoBrutalTheme.canvas : NeoBrutalTheme.lime.opacity(0.16))
                .clipShape(.rect(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(prompt.englishContent.isEmpty ? NeoBrutalTheme.ink.opacity(0.25) : NeoBrutalTheme.lime.opacity(0.75), lineWidth: 1)
                )

            if !prompt.englishContent.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ENGLISH · MENOS TOKENS")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(NeoBrutalTheme.muted)
                    Text(prompt.englishContent)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(NeoBrutalTheme.ink.opacity(0.9))
                        .lineLimit(4)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(NeoBrutalTheme.yellow.opacity(0.22))
                        .clipShape(.rect(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(NeoBrutalTheme.ink.opacity(0.35), lineWidth: 1)
                        )
                }
            }

            if !prompt.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(prompt.tags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(NeoBrutalTheme.lime, in: Capsule())
                                .overlay(Capsule().stroke(NeoBrutalTheme.ink, lineWidth: 1))
                                .foregroundStyle(NeoBrutalTheme.ink)
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: onEdit) {
                    Label("Editar", systemImage: "pencil")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(NeoBrutalTheme.muted)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .buttonStyle(.plain)

                if isInOrganization {
                    Button {
                        onTransfer(nil)
                    } label: {
                        Label(
                            isAlreadyInPersonal ? "En Personal" : "A Personal",
                            systemImage: isAlreadyInPersonal ? "checkmark.circle.fill" : "person.crop.circle"
                        )
                        .font(.caption.weight(.bold))
                        .foregroundStyle(isAlreadyInPersonal ? NeoBrutalTheme.muted : NeoBrutalTheme.ink)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    }
                    .buttonStyle(.plain)
                    .disabled(isAlreadyInPersonal)
                } else if !organizations.isEmpty {
                    Menu {
                        ForEach(organizations) { org in
                            let alreadyThere = isInOrg(org.id)
                            Button {
                                onTransfer(org)
                            } label: {
                                Label(
                                    alreadyThere ? "\(org.name) (Ya copiado)" : org.name,
                                    systemImage: alreadyThere ? "checkmark.circle.fill" : "building.2"
                                )
                            }
                            .disabled(alreadyThere)
                        }
                    } label: {
                        Label(
                            isAlreadyInAllOrgs ? "En Org" : "A Org",
                            systemImage: isAlreadyInAllOrgs ? "checkmark.circle.fill" : "building.2"
                        )
                        .font(.caption.weight(.bold))
                        .foregroundStyle(isAlreadyInAllOrgs ? NeoBrutalTheme.muted : NeoBrutalTheme.ink)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    }
                    .disabled(isAlreadyInAllOrgs)
                }

                Spacer(minLength: 4)

                if !prompt.englishContent.isEmpty {
                    Button(action: onCopyEnglish) {
                        HStack(spacing: 4) {
                            Image(systemName: "doc.on.doc.fill")
                            Text("EN")
                        }
                        .font(.caption.weight(.heavy))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(Color(red: 10 / 255, green: 10 / 255, blue: 10 / 255))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .neoBrutalPill(background: NeoBrutalTheme.yellow, shadowOffset: 2)
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onCopy) {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.on.doc.fill")
                        Text(prompt.englishContent.isEmpty ? "Copiar" : "ES")
                    }
                    .font(.caption.weight(.heavy))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(Color(red: 10 / 255, green: 10 / 255, blue: 10 / 255))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .neoBrutalPill(background: NeoBrutalTheme.lime, shadowOffset: 2)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
        }
        .padding(16)
        .neoBrutalCard(background: NeoBrutalTheme.card, cornerRadius: 14, shadowOffset: 4)
        .contentShape(Rectangle())
        .onTapGesture(perform: onEdit)
    }
}

private struct PromptEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existing: SavedPrompt?
    let availableCategories: [String]
    let onSave: (String, String, String, String, String, String) -> Void

    @State private var title: String
    @State private var content: String
    @State private var englishContent: String
    @State private var targetModel: String
    @State private var category: String
    @State private var customCategory: String = ""
    @State private var tagsText: String
    @State private var isTranslating = false
    @State private var translationError: String? = nil

    private let customTag = "__custom__"
    private let models = [
        "Claude / ChatGPT",
        "Gemini",
        "Midjourney v6.1",
        "Flux 1.1 Pro",
        "DALL-E 3",
        "Cursor / Coding",
        "Otro"
    ]

    init(
        existing: SavedPrompt?,
        availableCategories: [String],
        onSave: @escaping (String, String, String, String, String, String) -> Void
    ) {
        self.existing = existing
        self.availableCategories = availableCategories
        self.onSave = onSave
        _title = State(initialValue: existing?.title ?? "")
        _content = State(initialValue: existing?.content ?? "")
        _englishContent = State(initialValue: existing?.englishContent ?? "")
        _targetModel = State(initialValue: existing?.targetModel ?? "Claude / ChatGPT")
        let initialCat = existing?.category ?? "Diseño"
        if availableCategories.contains(initialCat) {
            _category = State(initialValue: initialCat)
        } else {
            _category = State(initialValue: "__custom__")
            _customCategory = State(initialValue: initialCat)
        }
        _tagsText = State(initialValue: existing?.tags.joined(separator: ", ") ?? "")
    }

    private var resolvedCategory: String {
        if category == customTag {
            let trimmed = customCategory.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "General" : trimmed
        }
        return category
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Tema / Carpeta") {
                    Picker("Carpeta", selection: $category) {
                        ForEach(availableCategories, id: \.self) { cat in
                            Text(cat).tag(cat)
                        }
                        Text("+ Nueva carpeta...").tag(customTag)
                    }

                    if category == customTag {
                        TextField("Nombre del tema (ej: Arquitectura, SwiftUI...)", text: $customCategory)
                    }
                }

                Section("Detalles del Prompt") {
                    TextField("Título (opcional: se genera automático)", text: $title)

                    Picker("IA de destino", selection: $targetModel) {
                        ForEach(models, id: \.self) { model in
                            Text(model).tag(model)
                        }
                    }

                    TextField("Etiquetas separadas por coma (ej: ios, ui)", text: $tagsText)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }

                Section("Prompt en Español") {
                    TextEditor(text: $content)
                        .frame(minHeight: 150)
                        .font(.system(.subheadline, design: .monospaced))
                }

                Section {
                    Button {
                        Task {
                            isTranslating = true
                            translationError = nil
                            let hasSpanish = !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            let sourceText = hasSpanish ? content : englishContent
                            do {
                                let meta = try await VaultRepository.shared.analyzeAndTranslatePrompt(
                                    sourceText,
                                    categories: availableCategories
                                )
                                if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !meta.title.isEmpty {
                                    title = meta.title
                                }
                                if !meta.category.isEmpty {
                                    if availableCategories.contains(where: { $0.caseInsensitiveCompare(meta.category) == .orderedSame }) {
                                        category = availableCategories.first(where: { $0.caseInsensitiveCompare(meta.category) == .orderedSame }) ?? meta.category
                                    } else {
                                        category = customTag
                                        customCategory = meta.category
                                    }
                                }
                                if let es = meta.spanish_content?.trimmingCharacters(in: .whitespacesAndNewlines),
                                   !es.isEmpty,
                                   content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    content = es
                                }
                                if !meta.english_content.isEmpty && englishContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    englishContent = meta.english_content
                                }
                            } catch {
                                translationError = error.localizedDescription
                            }
                            isTranslating = false
                        }
                    } label: {
                        HStack {
                            if isTranslating {
                                ProgressView()
                                    .padding(.trailing, 4)
                                Text("Generando título, carpeta y traducción...")
                            } else {
                                Label("Auto-titular, Categorizar y Traducir (ES ↔ EN)", systemImage: "sparkles")
                            }
                        }
                    }
                    .disabled(
                        (content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                         englishContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) ||
                        isTranslating
                    )

                    if let translationError {
                        Text(translationError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    TextEditor(text: $englishContent)
                        .frame(minHeight: 140)
                        .font(.system(.subheadline, design: .monospaced))
                } header: {
                    Text("Prompt en Inglés (Ahorro de tokens)")
                } footer: {
                    Text("Puedes escribir en español o en inglés; la IA completará el otro idioma, el título corto y la carpeta.")
                }
            }
            .navigationTitle(existing == nil ? "Nuevo Prompt" : "Editar Prompt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        onSave(title, content, englishContent, targetModel, resolvedCategory, tagsText)
                        dismiss()
                    }
                    .disabled(
                        content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                        englishContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    )
                }
            }
        }
    }
}

private struct ManageCategoriesSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: SavedPromptsViewModel

    @State private var newCategoryName = ""
    @State private var renamingCategory: String? = nil
    @State private var renameText = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Crear Nueva Categoría") {
                    HStack {
                        TextField("Ej: SwiftUI, Finanzas, Copy...", text: $newCategoryName)
                        Button("Crear") {
                            viewModel.createCategory(name: newCategoryName)
                            newCategoryName = ""
                        }
                        .font(.subheadline.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(
                            newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? Color(.systemGray4)
                                : NeoBrutalTheme.lime,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                        .foregroundStyle(
                            newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? Color.secondary
                                : Color(red: 10 / 255, green: 10 / 255, blue: 10 / 255)
                        )
                        .disabled(newCategoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                Section("Categorías Disponibles") {
                    ForEach(viewModel.allKnownCategories, id: \.self) { cat in
                        HStack {
                            Label(cat, systemImage: "folder.fill")
                            Spacer()
                            Button("Renombrar") {
                                renamingCategory = cat
                                renameText = cat
                            }
                            .font(.caption.bold())
                            .buttonStyle(.bordered)
                        }
                        .swipeActions(edge: .trailing) {
                            if cat != "General" {
                                Button(role: .destructive) {
                                    Task { await viewModel.deleteCategory(name: cat) }
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                                .tint(.red)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Categorías de Prompts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
            .alert("Renombrar Categoría", isPresented: Binding(
                get: { renamingCategory != nil },
                set: { if !$0 { renamingCategory = nil } }
            )) {
                TextField("Nuevo nombre", text: $renameText)
                Button("Guardar") {
                    if let old = renamingCategory {
                        let target = renameText
                        Task { await viewModel.renameCategory(from: old, to: target) }
                    }
                    renamingCategory = nil
                }
                Button("Cancelar", role: .cancel) {
                    renamingCategory = nil
                }
            } message: {
                Text("Se actualizarán todos los prompts de esta categoría en el espacio actual.")
            }
        }
    }
}
