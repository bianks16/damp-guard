import SwiftUI

final class AppStore: ObservableObject {
    @Published private(set) var data: AppData
    @Published var tempUnit: TempUnit
    @Published var strictness: RiskStrictness

    private let persistence = PersistenceManager.shared
    private let photos = PhotoStore.shared
    private let notifications = NotificationManager.shared

    init() {
        self.data = persistence.load()
        let unitRaw = UserDefaults.standard.string(forKey: DefaultsKey.tempUnit) ?? TempUnit.celsius.rawValue
        self.tempUnit = TempUnit(rawValue: unitRaw) ?? .celsius
        let strictRaw = UserDefaults.standard.string(forKey: DefaultsKey.riskStrictness) ?? RiskStrictness.standard.rawValue
        self.strictness = RiskStrictness(rawValue: strictRaw) ?? .standard
    }

    // MARK: - Risk config

    var config: RiskConfig { RiskConfig(strictness: strictness, season: data.season) }

    // MARK: - Persistence

    func save() { persistence.save(data); objectWillChange.send() }
    func flush() { persistence.flush(data) }
    func exportFileURL() -> URL? { persistence.exportFileURL(data) }

    // MARK: - Settings

    func setTempUnit(_ unit: TempUnit) {
        tempUnit = unit
        UserDefaults.standard.set(unit.rawValue, forKey: DefaultsKey.tempUnit)
    }

    func setStrictness(_ s: RiskStrictness) {
        strictness = s
        UserDefaults.standard.set(s.rawValue, forKey: DefaultsKey.riskStrictness)
    }

    func setSeason(_ s: Season) {
        data.season = s
        save()
    }

    func setConcern(_ c: Concern) { data.concern = c; save() }
    func setMeasureSource(_ m: MeasureSource) { data.measureSource = m; save() }

    private var masterNotificationsEnabled: Bool {
        UserDefaults.standard.object(forKey: DefaultsKey.notificationsEnabled) as? Bool ?? true
    }

    // MARK: - Onboarding

    func setupFromOnboarding(concern: Concern, source: MeasureSource, season: Season, roomKinds: [RoomKind]) {
        data.concern = concern
        data.measureSource = source
        data.season = season
        data.rooms = roomKinds.map { Room(name: Presets.defaultName(for: $0), kind: $0) }
        data.reminders = Presets.defaultReminders(for: season)
        if data.costBook.lines.isEmpty { data.costBook.lines = Presets.defaultCostLines() }
        data.hasSeeded = true
        for r in data.rooms { log(.roomAdded, "Added \(r.name)", room: r.name) }
        save()
        notifications.syncAll(data.reminders, masterEnabled: masterNotificationsEnabled)
    }

    // MARK: - Rooms

    var rooms: [Room] { data.rooms.sorted { $0.createdAt < $1.createdAt } }

    func room(_ id: UUID?) -> Room? {
        guard let id = id else { return nil }
        return data.rooms.first { $0.id == id }
    }

    func addRoom(name: String, kind: RoomKind) {
        let r = Room(name: name.isEmpty ? kind.label : name, kind: kind)
        data.rooms.append(r)
        log(.roomAdded, "Added \(r.name)", room: r.name)
        save()
    }

    func updateRoom(_ room: Room) {
        if let i = data.rooms.firstIndex(where: { $0.id == room.id }) {
            data.rooms[i] = room
        } else {
            data.rooms.append(room)
        }
        save()
    }

    func renameRoom(_ id: UUID, to name: String) {
        guard let i = data.rooms.firstIndex(where: { $0.id == id }) else { return }
        data.rooms[i].name = name.isEmpty ? data.rooms[i].kind.label : name
        save()
    }

    func deleteRoom(_ room: Room) {
        for p in room.photos { photos.delete(p.imageID) }
        for m in room.mould { if let id = m.imageID { photos.delete(id) }; notifications.cancelMouldRecheck(spotID: m.id) }
        data.rooms.removeAll { $0.id == room.id }
        save()
    }

    func roomBinding(_ id: UUID) -> Binding<Room> {
        Binding(
            get: { self.data.rooms.first(where: { $0.id == id }) ?? Room(name: "Room", kind: .other) },
            set: { self.updateRoom($0) }
        )
    }

    // MARK: - Readings

    func addReading(to roomID: UUID, _ reading: Reading) {
        guard let i = data.rooms.firstIndex(where: { $0.id == roomID }) else { return }
        data.rooms[i].readings.append(reading)
        let roomName = data.rooms[i].name
        log(.readingAdded, "Reading at \(reading.pointLabel)", room: roomName)
        let level = reading.result(config: config).level
        if level >= .high {
            log(.dewPointFlagged,
                level == .condensation
                    ? "Condensation at \(reading.pointLabel)"
                    : "High mould risk at \(reading.pointLabel)",
                room: roomName)
        }
        save()
    }

    func deleteReading(_ reading: Reading, from roomID: UUID) {
        guard let i = data.rooms.firstIndex(where: { $0.id == roomID }) else { return }
        data.rooms[i].readings.removeAll { $0.id == reading.id }
        save()
    }

    // MARK: - Mould

    func addMould(to roomID: UUID, _ spot: MouldSpot) {
        guard let i = data.rooms.firstIndex(where: { $0.id == roomID }) else { return }
        data.rooms[i].mould.append(spot)
        log(.mouldLogged, "Mould logged at \(spot.pointLabel) (\(Int(spot.areaCm2)) cm²)", room: data.rooms[i].name)
        if let date = spot.recheckDate {
            notifications.scheduleMouldRecheck(spotID: spot.id, roomName: data.rooms[i].name, at: date)
        }
        save()
    }

    func updateMould(_ spot: MouldSpot, in roomID: UUID) {
        guard let i = data.rooms.firstIndex(where: { $0.id == roomID }),
              let j = data.rooms[i].mould.firstIndex(where: { $0.id == spot.id }) else { return }
        let wasResolved = data.rooms[i].mould[j].resolved
        let oldImage = data.rooms[i].mould[j].imageID
        if let oldImage = oldImage, oldImage != spot.imageID { photos.delete(oldImage) }
        data.rooms[i].mould[j] = spot
        if spot.resolved && !wasResolved {
            log(.mouldResolved, "Mould resolved at \(spot.pointLabel)", room: data.rooms[i].name)
            notifications.cancelMouldRecheck(spotID: spot.id)
        } else if let date = spot.recheckDate, !spot.resolved {
            notifications.scheduleMouldRecheck(spotID: spot.id, roomName: data.rooms[i].name, at: date)
        }
        save()
    }

    func deleteMould(_ spot: MouldSpot, from roomID: UUID) {
        guard let i = data.rooms.firstIndex(where: { $0.id == roomID }) else { return }
        if let id = spot.imageID { photos.delete(id) }
        notifications.cancelMouldRecheck(spotID: spot.id)
        data.rooms[i].mould.removeAll { $0.id == spot.id }
        save()
    }

    // MARK: - Fixes

    func addFix(to roomID: UUID, _ fix: FixItem) {
        guard let i = data.rooms.firstIndex(where: { $0.id == roomID }) else { return }
        data.rooms[i].fixes.append(fix)
        save()
    }

    func toggleFix(_ fix: FixItem, in roomID: UUID) {
        guard let i = data.rooms.firstIndex(where: { $0.id == roomID }),
              let j = data.rooms[i].fixes.firstIndex(where: { $0.id == fix.id }) else { return }
        data.rooms[i].fixes[j].done.toggle()
        if data.rooms[i].fixes[j].done {
            log(.fixDone, "Done: \(fix.title)", room: data.rooms[i].name)
        }
        save()
    }

    func deleteFix(_ fix: FixItem, from roomID: UUID) {
        guard let i = data.rooms.firstIndex(where: { $0.id == roomID }) else { return }
        data.rooms[i].fixes.removeAll { $0.id == fix.id }
        save()
    }

    // MARK: - Photos

    @discardableResult
    func addPhoto(to roomID: UUID, image: UIImage, caption: String, airC: Double?, dewPointC: Double?) -> Bool {
        guard let i = data.rooms.firstIndex(where: { $0.id == roomID }),
              let id = photos.save(image) else { return false }
        let item = PhotoItem(imageID: id, caption: caption, airC: airC, dewPointC: dewPointC)
        data.rooms[i].photos.append(item)
        save()
        return true
    }

    func deletePhoto(_ photo: PhotoItem, from roomID: UUID) {
        guard let i = data.rooms.firstIndex(where: { $0.id == roomID }) else { return }
        photos.delete(photo.imageID)
        data.rooms[i].photos.removeAll { $0.id == photo.id }
        save()
    }

    func image(_ id: String?) -> UIImage? { photos.load(id) }

    /// Save a standalone image (e.g. a mould photo) and return its id.
    func storePhoto(_ image: UIImage) -> String? { photos.save(image) }

    // MARK: - Reminders

    func addReminder(_ reminder: ReminderItem) {
        data.reminders.append(reminder)
        log(.reminderSet, "Reminder set: \(reminder.kind.title)", room: nil)
        save()
        notifications.syncAll(data.reminders, masterEnabled: masterNotificationsEnabled)
    }

    func updateReminder(_ reminder: ReminderItem) {
        if let i = data.reminders.firstIndex(where: { $0.id == reminder.id }) {
            data.reminders[i] = reminder
        }
        save()
        notifications.syncAll(data.reminders, masterEnabled: masterNotificationsEnabled)
    }

    func deleteReminder(_ reminder: ReminderItem) {
        notifications.cancel(reminder)
        data.reminders.removeAll { $0.id == reminder.id }
        save()
        notifications.syncAll(data.reminders, masterEnabled: masterNotificationsEnabled)
    }

    func resyncNotifications() {
        notifications.syncAll(data.reminders, masterEnabled: masterNotificationsEnabled)
    }

    // MARK: - Cost book

    func addCostLine(_ line: CostLine) { data.costBook.lines.append(line); save() }
    func updateCostLine(_ line: CostLine) {
        if let i = data.costBook.lines.firstIndex(where: { $0.id == line.id }) { data.costBook.lines[i] = line }
        save()
    }
    func deleteCostLine(_ line: CostLine) { data.costBook.lines.removeAll { $0.id == line.id }; save() }
    func setCurrency(_ symbol: String) { data.costBook.currencySymbol = symbol; save() }

    func costBinding(_ id: UUID) -> Binding<CostLine>? {
        guard data.costBook.lines.contains(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { self.data.costBook.lines.first(where: { $0.id == id }) ?? CostLine(title: "", category: .material, unit: "unit", unitPrice: 0, qty: 0) },
            set: { self.updateCostLine($0) }
        )
    }

    // MARK: - History

    func log(_ kind: HistoryKind, _ text: String, room: String?) {
        data.history.insert(HistoryEvent(kind: kind, text: text, roomName: room), at: 0)
        if data.history.count > 300 { data.history = Array(data.history.prefix(300)) }
    }

    var history: [HistoryEvent] { data.history }

    func clearHistory() { data.history.removeAll(); save() }

    // MARK: - Derived summaries

    /// Latest reading across all rooms (most recent in time).
    var latestReadingOverall: Reading? {
        data.rooms.flatMap { $0.readings }.max { $0.date < $1.date }
    }

    var worstRoom: Room? {
        data.rooms.max { $0.dampIndex(config: config) < $1.dampIndex(config: config) }
    }

    /// The single worst zone across the home, with its room.
    func worstZone() -> (room: Room, reading: Reading)? {
        var best: (Room, Reading, Int)?
        for room in data.rooms {
            for r in room.latestPerPoint {
                let idx = r.result(config: config).index
                if best == nil || idx > best!.2 { best = (room, r, idx) }
            }
        }
        guard let b = best else { return nil }
        return (b.0, b.1)
    }

    /// Rooms with a chronic (multi-day) damp streak.
    func chronicRooms() -> [(room: Room, streak: Int)] {
        data.rooms
            .map { ($0, $0.riskStreakDays(config: config)) }
            .filter { $0.1 >= 2 }
            .sorted { $0.1 > $1.1 }
            .map { (room: $0.0, streak: $0.1) }
    }

    var totalActiveMould: Int { data.rooms.reduce(0) { $0 + $1.activeMould.count } }
    var totalReadings: Int { data.rooms.reduce(0) { $0 + $1.readings.count } }

    // MARK: - Demo / reset

    func loadDemo() {
        data.rooms = Presets.demoRooms()
        data.history = Presets.demoHistory()
        if data.reminders.isEmpty { data.reminders = Presets.defaultReminders(for: data.season) }
        if data.costBook.lines.isEmpty { data.costBook.lines = Presets.defaultCostLines() }
        data.hasSeeded = true
        save()
        notifications.syncAll(data.reminders, masterEnabled: masterNotificationsEnabled)
    }

    func resetAll() {
        for r in data.rooms {
            for p in r.photos { photos.delete(p.imageID) }
            for m in r.mould { if let id = m.imageID { photos.delete(id) }; notifications.cancelMouldRecheck(spotID: m.id) }
        }
        for rem in data.reminders { notifications.cancel(rem) }
        let season = data.season
        data = AppData()
        data.season = season
        data.costBook.lines = Presets.defaultCostLines()
        data.hasSeeded = true
        save()
    }
}
