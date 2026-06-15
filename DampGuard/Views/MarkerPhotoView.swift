import SwiftUI

private struct PhotoRef: Identifiable {
    let id: UUID
    let roomID: UUID
    let roomName: String
    let item: PhotoItem
}

struct MarkerPhotoView: View {
    @EnvironmentObject var store: AppStore
    @State private var showAdd = false
    @State private var selected: PhotoRef?

    private var allPhotos: [PhotoRef] {
        store.rooms.flatMap { room in
            room.photos.map { PhotoRef(id: $0.id, roomID: room.id, roomName: room.name, item: $0) }
        }.sorted { $0.item.createdAt > $1.item.createdAt }
    }

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    if store.rooms.isEmpty {
                        EmptyStateView(icon: "camera", title: "No rooms",
                                       message: "Add a room before saving marker photos.")
                    } else if allPhotos.isEmpty {
                        EmptyStateView(icon: "photo.on.rectangle.angled", title: "No photos yet",
                                       message: "Capture condensation, mould or a thermal map and label it with temperature and dew point.",
                                       actionTitle: "Add Photo") { showAdd = true }
                    } else {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(allPhotos) { ref in
                                Button(action: { selected = ref }) { thumb(ref) }
                                    .buttonStyle(PressableStyle())
                            }
                        }
                    }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Marker Photos", displayMode: .large)
        .navigationBarItems(trailing: Button(action: { showAdd = true }) { Image(systemName: "plus.circle.fill") }
                                .foregroundColor(Theme.cyan).disabled(store.rooms.isEmpty))
        .sheet(isPresented: $showAdd) { MarkerPhotoEditor().environmentObject(store) }
        .sheet(item: $selected) { ref in PhotoDetailSheet(ref: ref).environmentObject(store) }
    }

    private func thumb(_ ref: PhotoRef) -> some View {
        ZStack(alignment: .bottomLeading) {
            if let img = store.image(ref.item.imageID) {
                Image(uiImage: img).resizable().scaledToFill()
                    .frame(height: 150).frame(maxWidth: .infinity).clipped()
            } else {
                Rectangle().fill(Theme.surfaceAlt).frame(height: 150)
                    .overlay(Image(systemName: "photo").foregroundColor(Theme.textMuted))
            }
            LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
                .frame(height: 150)
            VStack(alignment: .leading, spacing: 2) {
                Text(ref.roomName).font(Theme.caption(11)).foregroundColor(.white)
                if let dp = ref.item.dewPointC {
                    Text("DP \(store.tempUnit.format(c: dp))").font(Theme.caption(10)).foregroundColor(Theme.cyanHi)
                }
            }
            .padding(8)
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
    }
}

// MARK: - Detail

private struct PhotoDetailSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    let ref: PhotoRef

    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Space.m) {
                        if let img = store.image(ref.item.imageID) {
                            Image(uiImage: img).resizable().scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(ref.roomName).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                                if !ref.item.caption.isEmpty {
                                    Text(ref.item.caption).font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                                }
                                HStack(spacing: 10) {
                                    if let air = ref.item.airC {
                                        StatTile(title: "Air", value: store.tempUnit.format(c: air), icon: "thermometer.medium", tint: Theme.blue)
                                    }
                                    if let dp = ref.item.dewPointC {
                                        StatTile(title: "Dew point", value: store.tempUnit.format(c: dp), icon: "drop.fill", tint: Theme.cyan)
                                    }
                                }
                                Text(Formatters.dateTime(ref.item.createdAt)).font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                            }
                        }
                        ActionButton(title: "Delete Photo", systemImage: "trash", kind: .danger) {
                            store.deletePhoto(ref.item, from: ref.roomID)
                            presentationMode.wrappedValue.dismiss()
                        }
                    }
                    .padding(Theme.Space.m)
                }
            }
            .navigationBarTitle("Photo", displayMode: .inline)
            .navigationBarItems(trailing: Button("Done") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.cyan))
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Editor

private struct MarkerPhotoEditor: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode

    @State private var roomID: UUID?
    @State private var caption = ""
    @State private var attachConditions = true
    @State private var airDisplay: Double = 21
    @State private var rh: Double = 55
    @State private var image: UIImage?
    @State private var showPicker = false
    @State private var pickerSource: ImagePicker.Source = .library
    @State private var showSourceChoice = false
    @State private var didInit = false

    private var unit: TempUnit { store.tempUnit }
    private var dewPointC: Double { DewPointEngine.dewPoint(airC: unit.toC(airDisplay), rh: rh) }

    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Space.m) {
                        photoCard
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Room", systemImage: "house.fill")
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(store.rooms) { r in
                                            ChoiceChip(title: r.name, icon: r.kind.icon, selected: roomID == r.id, color: Theme.blue) { roomID = r.id }
                                        }
                                    }
                                }
                                TextField("Caption (optional)", text: $caption)
                                    .font(Theme.body(15)).foregroundColor(Theme.textPrimary).padding(10)
                                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                            }
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 12) {
                                Toggle(isOn: $attachConditions.animation()) {
                                    Text("Label with temperature & dew point").font(Theme.medium(15)).foregroundColor(Theme.textPrimary)
                                }.toggleStyle(SwitchToggleStyle(tint: Theme.cyan))
                                if attachConditions {
                                    NumberField(title: "Air temperature", unit: unit.symbol, value: $airDisplay,
                                                range: unit == .celsius ? -10...45 : 14...113, step: unit == .celsius ? 0.5 : 1, tint: Theme.blue)
                                    LabeledSlider(title: "Air humidity", value: $rh, range: 0...100, step: 1, unit: "%", tint: Theme.cyan)
                                    Text("Dew point: \(unit.format(c: dewPointC))").font(Theme.semibold(14)).foregroundColor(Theme.cyan)
                                }
                            }
                        }
                        ActionButton(title: "Save Photo", systemImage: "checkmark.circle.fill", kind: .cyan) { save() }
                            .disabled(roomID == nil || image == nil)
                            .opacity((roomID == nil || image == nil) ? 0.5 : 1)
                    }
                    .padding(Theme.Space.m)
                }
            }
            .navigationBarTitle("Add Photo", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .actionSheet(isPresented: $showSourceChoice) {
            ActionSheet(title: Text("Add photo"), buttons: [
                .default(Text("Camera")) { pickerSource = .camera; showPicker = true },
                .default(Text("Photo Library")) { pickerSource = .library; showPicker = true },
                .cancel()
            ])
        }
        .sheet(isPresented: $showPicker) { ImagePicker(source: pickerSource) { image = $0 } }
        .onAppear {
            guard !didInit else { return }; didInit = true
            roomID = store.rooms.first?.id
            airDisplay = (unit.fromC(21) * 2).rounded() / 2
        }
    }

    private var photoCard: some View {
        Card {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surfaceAlt).frame(height: 180)
                    if let image = image {
                        Image(uiImage: image).resizable().scaledToFill().frame(height: 180).clipped()
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
                    } else {
                        VStack(spacing: 6) {
                            Image(systemName: "camera.fill").font(.system(size: 30)).foregroundColor(Theme.cyan)
                            Text("Capture or choose a photo").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                        }
                    }
                }
                ActionButton(title: image == nil ? "Add Photo" : "Replace Photo", systemImage: "camera", kind: .secondary) { showSourceChoice = true }
            }
        }
    }

    private func save() {
        guard let roomID = roomID, let image = image else { return }
        let air = attachConditions ? unit.toC(airDisplay) : nil
        let dp = attachConditions ? dewPointC : nil
        if store.addPhoto(to: roomID, image: image, caption: caption.trimmingCharacters(in: .whitespaces), airC: air, dewPointC: dp) {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        presentationMode.wrappedValue.dismiss()
    }
}
