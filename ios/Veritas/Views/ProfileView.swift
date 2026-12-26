import PhotosUI
import SwiftUI

struct ProfileView: View {
    @ObservedObject var auth = AuthManager.shared
    @ObservedObject var theme = ThemeManager.shared
    @ObservedObject var loc = LocalizationManager.shared
    @ObservedObject var router = AppRouter.shared
    @ObservedObject var translationStore = TranslationStore.shared
    @ObservedObject var audio = AudioPlayerManager.shared
    @ObservedObject var offlineBible = OfflineBibleManager.shared
    @ObservedObject var offlineAudio = OfflineAudioManager.shared
    @ObservedObject var profileSync = UserProfileSyncManager.shared

    // Complete reading, focus, audio, notification & family preferences
    @AppStorage("veritas_reader_font_size") private var fontSize: Double = 19
    @AppStorage("veritas_reader_serif") private var useSerif: Bool = true
    @AppStorage("veritas_reader_font_style") private var fontStyle: String = "serif"
    @AppStorage("veritas_line_spacing") private var lineSpacingMode: String = "relaxed"
    @AppStorage("veritas_verse_numbers") private var showNumbers: Bool = true
    @AppStorage("veritas_red_letter") private var showRedLetter: Bool = true
    @AppStorage("veritas_oled_mode") private var oledMode: Bool = false
    @AppStorage("veritas_keep_awake") private var keepScreenAwake: Bool = true
    @AppStorage("veritas_focus_theme") private var focusThemeRaw: String = "charcoal"
    @AppStorage("veritas_focus_prose") private var focusBookProse: Bool = false
    @AppStorage("veritas_parallel_translation") private var parallelTranslation: String = "RVR1960"

    @AppStorage("veritas_audio_autoscroll") private var audioAutoScroll: Bool = true
    @AppStorage("veritas_audio_continuous") private var audioContinuous: Bool = true

    @AppStorage("veritas_goal_type") private var goalType: String = "chapters"
    @AppStorage("veritas_goal_target") private var goalTarget: Int = 3
    @AppStorage("veritas_notif_votd") private var notifVotd: Bool = true
    @AppStorage("veritas_notif_plan") private var notifPlan: Bool = true
    @AppStorage("veritas_notif_prayer") private var notifPrayer: Bool = true
    @AppStorage("veritas_notif_votd_hour") private var notifVotdHour: Int = 7
    @AppStorage("veritas_notif_prayer_hour") private var notifPrayerHour: Int = 20
    @AppStorage("veritas_quiet_mode") private var quietMode: Bool = false
    @AppStorage("veritas_family_mode") private var familyMode: Bool = false

    // Profile Hero Card & Photo Cropper states
    @State private var showEditIdentitySheet: Bool = false
    @State private var nameDraft: String = ""
    @State private var titleDraft: String = ""
    @State private var savingIdentity: Bool = false

    @State private var avatarPickerItem: PhotosPickerItem? = nil
    @State private var heroPickerItem: PhotosPickerItem? = nil
    @State private var cropPayload: CropImagePayload? = nil
    @State private var showCoverSelectorSheet: Bool = false

    @State private var isExporting: Bool = false
    @State private var statusToast: String? = nil
    @State private var showDeleteAccountAlert: Bool = false

    private var es: Bool { loc.language == .es }

    var body: some View {
        List {
            // 1. Original-Style Luxury Profile Hero Card (Cover Selector + Croppable Avatar + Editable Name)
            Section {
                profileHeroCard
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            if let statusToast {
                Section {
                    Label(statusToast, systemImage: "checkmark.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(VeritasPalette.sage)
                }
            }

            accountActionsSection
            appearanceSection
            readingSection
            audioSection
            remindersSection
            offlineSection
            privacyDataSection
            aboutLegalSection
        }
        .navigationTitle(loc.s("profileSettings"))
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            offlineBible.refreshInventory()
            offlineAudio.refreshInventory()
        }
        .sheet(isPresented: $showEditIdentitySheet) { editIdentitySheet }
        .sheet(isPresented: $showCoverSelectorSheet) { coverSelectorSheet }
        .fullScreenCover(item: $cropPayload) { payload in
            VeritasPhotoCropSheet(
                sourceImage: payload.image,
                isCircular: payload.kind == .avatar,
                title: payload.kind == .avatar
                    ? (es ? "Recortar Foto de Perfil" : "Crop Profile Photo")
                    : (es ? "Ajustar Portada" : "Adjust Cover Photo")
            ) { cropped in
                if payload.kind == .avatar {
                    profileSync.saveCroppedAvatar(cropped)
                    statusToast = es ? "Foto de perfil actualizada" : "Profile photo updated"
                } else {
                    profileSync.saveCustomHeroImage(cropped)
                    statusToast = es ? "Portada actualizada" : "Cover photo updated"
                }
                cropPayload = nil
            } onCancel: {
                cropPayload = nil
            }
        }
        .onChange(of: avatarPickerItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    cropPayload = CropImagePayload(kind: .avatar, image: img)
                }
                avatarPickerItem = nil
            }
        }
        .onChange(of: heroPickerItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    showCoverSelectorSheet = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        cropPayload = CropImagePayload(kind: .hero, image: img)
                    }
                }
                heroPickerItem = nil
            }
        }
        .alert(es ? "Cerrar cuenta" : "Request Account Closure", isPresented: $showDeleteAccountAlert) {
            Button(loc.s("cancel"), role: .cancel) {}
            Button(es ? "Enviar solicitud" : "Send Request", role: .destructive) {
                Task {
                    let payload: [String: Any] = [
                        "user_email": auth.user?.email ?? "",
                        "user_id": auth.user?.id ?? "",
                        "requested_at": ISO8601DateFormatter().string(from: Date()),
                        "reason": "User requested account closure from iOS app"
                    ]
                    let _: GenericEntity? = try? await Base44Client.shared.createEntity("AccountClosureRequest", data: payload)
                    statusToast = es ? "Solicitud registrada. Nuestro equipo confirmará por correo." : "Request submitted. Support will confirm via email."
                }
            }
        } message: {
            Text(es ? "¿Deseas solicitar la eliminación permanente de tu cuenta y datos?" : "Would you like to request permanent deletion of your account and synced data?")
        }
        .onChange(of: theme.mode) { _, _ in syncPrefs(cloud: true) }
        .onChange(of: fontSize) { _, _ in syncPrefs(cloud: true) }
        .onChange(of: fontStyle) { _, newVal in
            useSerif = (newVal == "serif")
            syncPrefs(cloud: true)
        }
        .onChange(of: showNumbers) { _, _ in syncPrefs(cloud: true) }
        .onChange(of: showRedLetter) { _, _ in syncPrefs(cloud: true) }
        .onChange(of: persistenceFingerprint) { _, _ in
            syncPrefs(cloud: false)
            PushManager.shared.scheduleLocalDevotionalReminders(
                votdEnabled: notifVotd,
                votdHour: notifVotdHour,
                planEnabled: notifPlan,
                prayerEnabled: notifPrayer,
                prayerHour: notifPrayerHour,
                quietMode: quietMode,
                language: loc.language
            )
        }
        .onAppear {
            // Ensure Pickers never hold a stale/null translation code
            let codes = Set(translationStore.translations.map(\.code))
            if !codes.contains(router.readerTranslation), let first = translationStore.translations.first?.code {
                router.readerTranslation = first
            }
            if !codes.contains(parallelTranslation) {
                parallelTranslation = codes.contains("RVR1960") ? "RVR1960" : (translationStore.translations.first?.code ?? "KJV")
            }
        }
    }

    private var persistenceFingerprint: String {
        "\(lineSpacingMode)|\(oledMode)|\(keepScreenAwake)|\(focusThemeRaw)|\(focusBookProse)|\(audioAutoScroll)|\(audioContinuous)|\(goalType)|\(goalTarget)|\(notifVotd)|\(notifPlan)|\(notifPrayer)|\(notifVotdHour)|\(notifPrayerHour)|\(quietMode)|\(familyMode)|\(parallelTranslation)"
    }

    private func syncPrefs(cloud: Bool) {
        UserProfileSyncManager.shared.persistCurrentState(syncToCloud: cloud)
    }

    // MARK: - 1. Luxury Profile Hero Card (Cover + Superposed Avatar + Editable Name)

    private var profileHeroCard: some View {
        let displayName = profileSync.resolvedDisplayName(fallback: loc.s("beloved"))
        let subtitle = profileSync.customProfileTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let coverPhotoId = profileSync.profileHeroPhotoId

        return ZStack(alignment: .bottom) {
            // Hero Cover Background (Custom Uploaded OR Any of 28 Curated Photos)
            if let customHero = profileSync.profileHeroImage {
                GeometryReader { geo in
                    Image(uiImage: customHero)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
            } else if let urlStr = VeritasPhotoCatalog.urls[coverPhotoId] ?? VeritasPhotoCatalog.urls["starfield"] {
                CachedPhotoBackground(urlString: urlStr, grayscale: false, contrast: 1.04)
            } else {
                Color(hex: "#141210")
            }

            // Editorial Dark Gradient Veil
            LinearGradient(
                colors: [Color.black.opacity(0.28), Color.black.opacity(0.54), Color.black.opacity(0.90)],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            // Top-Right "Change Cover" Button
            VStack {
                HStack {
                    Spacer()
                    Button {
                        showCoverSelectorSheet = true
                    } label: {
                        Label(es ? "Portada" : "Cover", systemImage: "photo.on.rectangle.angled")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .foregroundStyle(Color.white)
                            .veritasFullBleedButton(cornerRadius: 10, fill: Color.black.opacity(0.62))
                    }
                    .buttonStyle(.plain)
                }
                .padding(14)
                Spacer()
            }

            // Superposed Profile Avatar + Editable Display Name + Subtitle
            VStack(spacing: 12) {
                ZStack(alignment: .bottomTrailing) {
                    Group {
                        if let avatar = profileSync.profileAvatarImage {
                            Image(uiImage: avatar)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } else {
                            ZStack {
                                Color(hex: "#1C1A17")
                                Text(profileSync.resolvedInitial())
                                    .font(.system(size: 42, weight: .bold, design: .serif))
                                    .foregroundStyle(VeritasPalette.gold)
                            }
                        }
                    }
                    .frame(width: 104, height: 104)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color(hex: "#D9B77E"), lineWidth: 2.5))

                    PhotosPicker(selection: $avatarPickerItem, matching: .images) {
                        Image(systemName: "camera.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.black)
                            .frame(width: 34, height: 34)
                            .background(Color(hex: "#D9B77E"))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.black.opacity(0.45), lineWidth: 1.5))
                    }
                }

                VStack(spacing: 4) {
                    Button {
                        nameDraft = displayName
                        titleDraft = subtitle
                        showEditIdentitySheet = true
                    } label: {
                        HStack(spacing: 6) {
                            Text(displayName)
                                .font(.system(size: 24, weight: .semibold, design: .serif))
                                .foregroundStyle(Color.white)
                                .lineLimit(1)
                            Image(systemName: "pencil")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color(hex: "#D9B77E"))
                                .frame(width: 26, height: 26)
                                .background(Color.black.opacity(0.5))
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        }
                    }
                    .buttonStyle(.plain)

                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color(hex: "#D9B77E"))
                    }

                    if let email = auth.user?.email {
                        Text(email)
                            .font(.caption2)
                            .foregroundStyle(Color.white.opacity(0.75))
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 22)
        }
        .frame(height: 272)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(VeritasGoldPulseOverlay(cornerRadius: 20, intensity: 0.9))
    }

    // MARK: - Edit Name & Title Sheet (Syncs Live to Home Greeting!)

    private var editIdentitySheet: some View {
        NavigationStack {
            Form {
                Section(es ? "Nombre que aparece en tu perfil y saludo" : "Name shown on your profile & Home greeting") {
                    TextField(es ? "Tu nombre" : "Display Name", text: $nameDraft)
                    TextField(es ? "Título o rol (ej. Pastor, Estudiante)" : "Subtitle (e.g. Pastor, Student)", text: $titleDraft)
                }
            }
            .navigationTitle(es ? "Editar Perfil" : "Edit Identity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showEditIdentitySheet = false
                    } label: {
                        Text(loc.s("cancel"))
                            .font(.subheadline.weight(.medium))
                            .veritasCleanPill(prominent: false, horizontalPadding: 13, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            savingIdentity = true
                            await profileSync.updateDisplayNameAndTitle(name: nameDraft, title: titleDraft)
                            savingIdentity = false
                            showEditIdentitySheet = false
                            statusToast = es ? "Nombre actualizado en perfil e inicio" : "Name updated across profile & Home"
                        }
                    } label: {
                        Text(savingIdentity ? "..." : loc.s("save"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                    .disabled(savingIdentity || nameDraft.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Cover Photo Selector Sheet (28 Curated Photos + Custom Library Photo with Cropper)

    private var coverSelectorSheet: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    PhotosPicker(selection: $heroPickerItem, matching: .images) {
                        HStack(spacing: 12) {
                            Image(systemName: "photo.badge.plus")
                                .font(.title3)
                                .foregroundStyle(VeritasPalette.gold)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(es ? "Subir foto desde mi iPhone" : "Upload Custom Photo from Library")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(VeritasPalette.foreground)
                                Text(es ? "Recorta y ajusta tu propia imagen de portada" : "Crop and position your own cover image")
                                    .font(.caption)
                                    .foregroundStyle(VeritasPalette.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(VeritasPalette.gold)
                        }
                        .padding(14)
                        .veritasFullBleedButton(cornerRadius: 14, fill: VeritasPalette.card)
                    }

                    Text(es ? "FOTOS CURADAS (\(VeritasPhotoCatalog.items.count))" : "CURATED COVER PHOTOS (\(VeritasPhotoCatalog.items.count))")
                        .font(.caption.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(VeritasPalette.muted)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(VeritasPhotoCatalog.items) { photo in
                            let selected = (profileSync.profileHeroImage == nil && profileSync.profileHeroPhotoId == photo.id)
                            Button {
                                profileSync.selectCuratedHeroPhoto(id: photo.id)
                                showCoverSelectorSheet = false
                                statusToast = es ? "Portada actualizada" : "Cover updated"
                            } label: {
                                ZStack(alignment: .bottomLeading) {
                                    CachedPhotoBackground(urlString: photo.url, grayscale: false, contrast: 1.0)
                                        .frame(height: 98)
                                    LinearGradient(colors: [.clear, Color.black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                                    Text(photo.label(loc.language))
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Color.white)
                                        .padding(8)
                                }
                                .frame(height: 98)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(selected ? VeritasPalette.gold : VeritasPalette.hairline, lineWidth: selected ? 2.5 : 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
            }
            .background(VeritasPalette.background.ignoresSafeArea())
            .navigationTitle(es ? "Elegir Portada" : "Choose Cover Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCoverSelectorSheet = false
                    } label: {
                        Text(loc.s("done"))
                            .font(.subheadline.weight(.semibold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 14, verticalPadding: 6)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 2. Account Actions

    private var accountActionsSection: some View {
        Section(es ? "Cuenta y Seguridad" : "Account & Security") {
            if auth.isAuthenticated, let user = auth.user {
                Button {
                    nameDraft = profileSync.resolvedDisplayName(fallback: loc.s("beloved"))
                    titleDraft = profileSync.customProfileTitle
                    showEditIdentitySheet = true
                } label: {
                    Label(es ? "Editar nombre y título" : "Edit Display Name & Title", systemImage: "person.text.rectangle")
                }

                Button {
                    Task {
                        if let email = user.email {
                            try? await Base44Client.shared.requestPasswordReset(email: email)
                            statusToast = es ? "Enlace enviado a \(email)" : "Password reset link sent to \(email)"
                        }
                    }
                } label: {
                    Label(es ? "Cambiar o restablecer contraseña" : "Send Password Reset Email", systemImage: "lock.rotation")
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text(es ? "Inicia sesión en Veritas" : "Sign in to Veritas").font(.headline)
                    Text(es ? "Sincroniza tus subrayados, marcadores, notas de estudio, diario de oración y planes en iPhone y web." : "Sync highlights, bookmarks, study notes, prayer journal, and reading plans across iPhone and web.")
                        .font(.caption)
                        .foregroundStyle(VeritasPalette.muted)
                    Button {
                        auth.showAuthSheet = true
                    } label: {
                        Text(loc.s("signIn"))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(VeritasPalette.gold)
                            .foregroundStyle(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: - 3. Appearance & Language

    private var appearanceSection: some View {
        Section("\(loc.s("theme")) & \(loc.s("language"))") {
            Picker(loc.s("theme"), selection: $theme.mode) {
                ForEach(VeritasThemeMode.allCases) { m in
                    Label(m.label, systemImage: m.icon).tag(m)
                }
            }
            Picker(es ? "Papel en Modo Enfoque" : "Focus Mode Paper", selection: $focusThemeRaw) {
                Text(es ? "Pergamino claro" : "Warm Parchment").tag("parchment")
                Text(es ? "Sepia clásico" : "Classic Sepia").tag("sepia")
                Text(es ? "Carbón suave" : "Soft Charcoal").tag("charcoal")
                Text(es ? "Negro OLED puro" : "Pure OLED Black").tag("oled")
            }
            Toggle(es ? "Modo Negro Puro OLED" : "Pure Black OLED Reader", isOn: $oledMode)
            Picker(loc.s("language"), selection: $loc.language) {
                ForEach(AppLanguage.allCases) { l in
                    Text(l.label).tag(l)
                }
            }
        }
    }

    // MARK: - 4. Bible & Reading Experience

    private var readingSection: some View {
        Section(es ? "Biblia y Experiencia de Lectura" : "Bible & Reading Experience") {
            Picker(es ? "Biblia principal (\(translationStore.translations.count))" : "Default Bible (\(translationStore.translations.count))", selection: $router.readerTranslation) {
                ForEach(translationStore.translations) { tr in
                    Text("\(tr.code) — \(tr.name)").tag(tr.code)
                }
            }
            Picker(es ? "Biblia paralela" : "Parallel Bible Version", selection: $parallelTranslation) {
                ForEach(translationStore.translations) { tr in
                    Text("\(tr.code) — \(tr.name)").tag(tr.code)
                }
            }
            VStack(alignment: .leading) {
                HStack {
                    Text(es ? "Tamaño de letra" : "Scripture Font Size")
                    Spacer()
                    Text("\(Int(fontSize)) pt").foregroundStyle(VeritasPalette.muted)
                }
                Slider(value: $fontSize, in: 14...32, step: 1).tint(VeritasPalette.gold)
            }
            Picker(es ? "Estilo de tipografía" : "Font Family", selection: $fontStyle) {
                Text("Serif").tag("serif")
                Text("Clean Sans").tag("sans")
                Text("Rounded").tag("rounded")
            }
            Picker(es ? "Espaciado entre líneas" : "Line Spacing", selection: $lineSpacingMode) {
                Text(es ? "Compacto" : "Compact").tag("compact")
                Text(es ? "Equilibrado" : "Relaxed").tag("relaxed")
                Text(es ? "Amplio" : "Spacious").tag("spacious")
            }
            Toggle(es ? "Prosa literaria en Modo Enfoque" : "Book Prose Layout in Focus Mode", isOn: $focusBookProse)
            Toggle(es ? "Mostrar números de versículo" : "Show Verse Numbers", isOn: $showNumbers)
            Toggle(es ? "Palabras de Jesús en rojo" : "Red-Letter Words of Jesus", isOn: $showRedLetter)
            Toggle(es ? "Mantener pantalla encendida al leer" : "Keep Screen Awake While Reading", isOn: $keepScreenAwake)
        }
    }

    // MARK: - 5. Audio Bible & Studio Narration

    private var audioSection: some View {
        let sleepBinding = Binding<Int>(
            get: { audio.sleepTimerMinutes },
            set: { audio.setSleepTimer(minutes: $0) }
        )

        return Section(es ? "Biblia en Audio y Narración" : "Audio Bible & Studio Narration") {
            Picker(es ? "Velocidad de lectura" : "Narration Speed", selection: $audio.playbackRate) {
                Text("0.75x").tag(Float(0.75))
                Text("0.9x").tag(Float(0.9))
                Text("1.0x").tag(Float(1.0))
                Text("1.15x").tag(Float(1.15))
                Text("1.25x").tag(Float(1.25))
                Text("1.5x").tag(Float(1.5))
            }
            Picker(es ? "Temporizador de sueño" : "Sleep Timer", selection: sleepBinding) {
                Text(es ? "Desactivado" : "Off").tag(0)
                Text("10 min").tag(10)
                Text("15 min").tag(15)
                Text("30 min").tag(30)
                Text("60 min").tag(60)
            }
            Toggle(es ? "Resaltar y seguir el versículo activo" : "Highlight & Auto-Scroll Active Verse", isOn: $audioAutoScroll)
            Toggle(es ? "Reproducción continua versículo a versículo" : "Continuous Verse-by-Verse Playback", isOn: $audioContinuous)
        }
    }

    // MARK: - 6. Reading Goal & Reminders

    private var remindersSection: some View {
        Section(es ? "Meta de Lectura y Recordatorios" : "Reading Goal & Reminders") {
            Picker(es ? "Unidad de meta" : "Goal Unit", selection: $goalType) {
                Text(loc.s("chapters").capitalized).tag("chapters")
                Text(loc.s("verses").capitalized).tag("verses")
            }
            Stepper(es ? "Meta diaria: \(goalTarget)" : "Daily Target: \(goalTarget)", value: $goalTarget, in: 1...100)
            Toggle(es ? "Versículo del Día" : "Daily Verse Reminder", isOn: $notifVotd)
            if notifVotd {
                Stepper(es ? "Hora matutina: \(notifVotdHour):00" : "Morning Hour: \(notifVotdHour):00", value: $notifVotdHour, in: 5...12)
            }
            Toggle(es ? "Recordatorio de Plan de Lectura" : "Reading Plan Reminder", isOn: $notifPlan)
            Toggle(es ? "Recordatorio de Oración" : "Prayer Journal Reminder", isOn: $notifPrayer)
            if notifPrayer {
                Stepper(es ? "Hora nocturna: \(notifPrayerHour):00" : "Evening Hour: \(notifPrayerHour):00", value: $notifPrayerHour, in: 16...23)
            }
            Toggle(es ? "Modo Silencioso (sin alertas)" : "Quiet Mode (Mute Alerts)", isOn: $quietMode)
            Button {
                PushManager.shared.requestPermissionAndRegister()
                PushManager.shared.scheduleLocalDevotionalReminders(
                    votdEnabled: notifVotd,
                    votdHour: notifVotdHour,
                    planEnabled: notifPlan,
                    prayerEnabled: notifPrayer,
                    prayerHour: notifPrayerHour,
                    quietMode: quietMode,
                    language: loc.language
                )
                statusToast = quietMode
                    ? (es ? "Modo silencioso activo: alertas pausadas" : "Quiet Mode active: alerts muted")
                    : (es ? "Recordatorios diarios programados en tu iPhone" : "Daily iPhone reminders scheduled")
            } label: {
                Label(es ? "Activar y programar notificaciones" : "Enable & Schedule Reminders", systemImage: "bell.badge")
            }
        }
    }

    // MARK: - 7. Offline Library & Storage

    private var offlineSection: some View {
        let totalBytes = offlineBible.totalStorageBytes + offlineAudio.totalAudioBytes
        let sizeStr = ByteCountFormatter.string(fromByteCount: totalBytes, countStyle: .file)

        return Section(es ? "Descargas Sin Conexión" : "Offline Library & Storage") {
            NavigationLink {
                OfflineDownloadsView()
            } label: {
                HStack {
                    Label(loc.s("offlineBiblesAudio"), systemImage: "arrow.down.circle.fill")
                        .foregroundStyle(VeritasPalette.gold)
                    Spacer()
                    Text(sizeStr)
                        .font(.caption)
                        .foregroundStyle(VeritasPalette.muted)
                }
            }
        }
    }

    // MARK: - 8. Privacy, Family & Data

    private var privacyDataSection: some View {
        Section(es ? "Privacidad, Familia y Datos" : "Privacy, Family & Data") {
            Toggle(es ? "Modo Familiar" : "Family-Safe Mode", isOn: $familyMode)

            HStack {
                Label(es ? "Sincronización en la nube" : "Base44 Cloud Sync", systemImage: "checkmark.icloud.fill")
                    .foregroundStyle(VeritasPalette.sage)
                Spacer()
                Text(BrandConfig.shared.primaryHost)
                    .font(.caption)
                    .foregroundStyle(VeritasPalette.muted)
            }

            Button {
                Task { await exportMyLibrary() }
            } label: {
                HStack {
                    Label(es ? "Exportar mis notas, subrayados y oraciones" : "Export My Library (Notes & Prayers)", systemImage: "square.and.arrow.up")
                    Spacer()
                    if isExporting { ProgressView() }
                }
            }
            .disabled(isExporting)

            Button {
                URLCache.shared.removeAllCachedResponses()
                statusToast = es ? "Caché local limpiado" : "Local cache cleared"
            } label: {
                Label(es ? "Limpiar caché temporal" : "Clear Local Cache", systemImage: "trash.circle")
            }

            if auth.isAuthenticated {
                Button(role: .destructive) {
                    auth.signOut()
                } label: {
                    Label(loc.s("signOut"), systemImage: "rectangle.portrait.and.arrow.right")
                }

                Button(role: .destructive) {
                    showDeleteAccountAlert = true
                } label: {
                    Label(es ? "Solicitar cierre de cuenta" : "Request Account Closure", systemImage: "person.crop.circle.badge.xmark")
                }
            }
        }
    }

    // MARK: - 9. About Veritas & Legal (App Store Compliance)

    private var aboutLegalSection: some View {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "3.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"

        return Section(es ? "Acerca de Veritas y Legal" : "About Veritas & Legal") {
            if let privacyURL = URL(string: "https://\(BrandConfig.shared.primaryHost)/privacy") {
                Link(destination: privacyURL) {
                    Label(es ? "Política de Privacidad" : "Privacy Policy", systemImage: "hand.raised.fill")
                }
            }
            if let termsURL = URL(string: "https://\(BrandConfig.shared.primaryHost)/terms") {
                Link(destination: termsURL) {
                    Label(es ? "Términos de Servicio" : "Terms of Service", systemImage: "doc.plaintext")
                }
            }
            if let mailURL = URL(string: "mailto:support@\(BrandConfig.shared.primaryHost)") {
                Link(destination: mailURL) {
                    Label(es ? "Soporte Técnico" : "Contact Support", systemImage: "envelope")
                }
            }
            HStack {
                Text(es ? "Versión" : "Version")
                    .foregroundStyle(VeritasPalette.muted)
                Spacer()
                Text("Veritas \(version) (\(build))")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(VeritasPalette.gold)
            }
        }
    }

    private func exportMyLibrary() async {
        isExporting = true
        defer { isExporting = false }

        async let hTask: [UserHighlight] = (try? Base44Client.shared.listEntities("UserHighlight", sort: "-created_date", limit: 200)) ?? []
        async let nTask: [StudyNote] = (try? Base44Client.shared.listEntities("StudyNote", sort: "-created_date", limit: 100)) ?? []
        async let uTask: [UserNote] = (try? Base44Client.shared.listEntities("UserNote", sort: "-created_date", limit: 200)) ?? []
        async let pTask: [PrayerEntry] = (try? Base44Client.shared.listEntities("PrayerJournal", sort: "-created_date", limit: 100)) ?? []
        let (highlights, studyNotes, verseNotes, prayers) = await (hTask, nTask, uTask, pTask)

        var md = "# Veritas Personal Library\n\n"
        md += "## Study Notes (\(studyNotes.count))\n"
        for n in studyNotes { md += "### \(n.title)\n\(n.content)\n\n" }
        md += "## Verse Notes (\(verseNotes.count))\n"
        for v in verseNotes { md += "- **\(v.verse_ref)**: \(v.note_text)\n" }
        md += "\n## Highlights (\(highlights.count))\n"
        for h in highlights { md += "- \(h.verse_ref) (\(h.color))\n" }
        md += "\n## Prayer Journal (\(prayers.count))\n"
        for p in prayers {
            let ref = p.verse_ref.map { " (\($0))" } ?? ""
            md += "- \(p.prayer_text)\(ref)\n"
        }

        presentSystemShareSheet(items: [md])
    }
}

// MARK: - Interactive Native SwiftUI Photo Cropper (Pan + Pinch-to-Zoom + Zoom Slider)

private struct CropImagePayload: Identifiable {
    enum Kind { case avatar, hero }
    let id = UUID()
    let kind: Kind
    let image: UIImage
}

struct VeritasPhotoCropSheet: View {
    let sourceImage: UIImage
    let isCircular: Bool
    let title: String
    let onSave: (UIImage) -> Void
    let onCancel: () -> Void

    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    private var cropBoxSize: CGSize {
        isCircular ? CGSize(width: 280, height: 280) : CGSize(width: 340, height: 210)
    }

    var body: some View {
        ZStack {
            Color(hex: "#0B0A08").ignoresSafeArea()

            VStack(spacing: 20) {
                HStack {
                    Button(action: onCancel) {
                        Text(LocalizationManager.shared.s("cancel"))
                            .font(.subheadline.weight(.medium))
                            .veritasCleanPill(prominent: false, horizontalPadding: 14, verticalPadding: 7)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    Text(title)
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    Spacer()
                    Button {
                        onSave(renderCroppedImage())
                    } label: {
                        Text(LocalizationManager.shared.s("save"))
                            .font(.subheadline.weight(.bold))
                            .veritasCleanPill(prominent: true, horizontalPadding: 15, verticalPadding: 7)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)

                Spacer()

                // Interactive Pan & Pinch Crop Viewport
                ZStack {
                    Image(uiImage: sourceImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: cropBoxSize.width, height: cropBoxSize.height)
                        .scaleEffect(scale)
                        .offset(offset)
                        .frame(width: cropBoxSize.width, height: cropBoxSize.height)
                        .clipped()
                        .clipShape(isCircular ? AnyShape(Circle()) : AnyShape(RoundedRectangle(cornerRadius: 20, style: .continuous)))
                        .overlay(
                            isCircular
                                ? AnyView(Circle().stroke(Color(hex: "#D9B77E"), lineWidth: 2.5))
                                : AnyView(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color(hex: "#D9B77E"), lineWidth: 2.5))
                        )
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    offset = CGSize(
                                        width: lastOffset.width + value.translation.width,
                                        height: lastOffset.height + value.translation.height
                                    )
                                }
                                .onEnded { _ in lastOffset = offset }
                        )
                        .simultaneousGesture(
                            MagnificationGesture()
                                .onChanged { value in
                                    scale = max(1.0, min(4.0, lastScale * value))
                                }
                                .onEnded { _ in lastScale = scale }
                        )
                }

                // Precision Zoom Slider + Reset
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: "minus.magnifyingglass").foregroundStyle(Color.white.opacity(0.7))
                        Slider(value: $scale, in: 1.0...4.0)
                            .tint(Color(hex: "#D9B77E"))
                            .onChange(of: scale) { _, val in lastScale = val }
                        Image(systemName: "plus.magnifyingglass").foregroundStyle(Color(hex: "#D9B77E"))
                    }
                    .padding(.horizontal, 28)

                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            scale = 1.0; lastScale = 1.0; offset = .zero; lastOffset = .zero
                        }
                    } label: {
                        Text("Reset")
                            .font(.caption.weight(.semibold))
                            .veritasCleanPill(prominent: false, horizontalPadding: 16, verticalPadding: 7)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()
            }
        }
    }

    @MainActor
    private func renderCroppedImage() -> UIImage {
        let content = Image(uiImage: sourceImage)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: cropBoxSize.width, height: cropBoxSize.height)
            .scaleEffect(scale)
            .offset(offset)
            .frame(width: cropBoxSize.width, height: cropBoxSize.height)
            .clipped()

        let renderer = ImageRenderer(content: content)
        renderer.scale = isCircular ? (640.0 / cropBoxSize.width) : (1200.0 / cropBoxSize.width)
        return renderer.uiImage ?? sourceImage
    }
}

/// Reusable UIKit share-sheet helper (avoids SwiftUI ShareLink's iOS 26 dark circle chrome AND safely configures iPad popover!).
@MainActor
func presentSystemShareSheet(items: [Any]) {
    let av = UIActivityViewController(activityItems: items, applicationActivities: nil)
    let activeScene = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .first(where: { $0.activationState == .foregroundActive })
        ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    if let root = activeScene?.windows.first(where: { $0.isKeyWindow })?.rootViewController ?? activeScene?.windows.first?.rootViewController {
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        if let popover = av.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1, height: 1)
            popover.permittedArrowDirections = []
        }
        top.present(av, animated: true)
    }
}
