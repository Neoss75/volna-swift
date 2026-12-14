import AVFoundation
import CoreBluetooth
import Foundation
import Combine

/// Audio routes and Core Bluetooth peripherals have different identifiers.
struct HeadphoneBatteryRoute: Equatable {
    let id: String
    let name: String

    init?(port: AVAudioSession.Port, name: String, uid: String) {
        switch port {
        case .bluetoothA2DP, .bluetoothHFP, .bluetoothLE: break
        default: return nil
        }
        // The audio session can add different suffixes for calls and music.
        let suffix = ["-tacl", "-tsco"].first { uid.hasSuffix($0) }
        let id = suffix.map { String(uid.dropLast($0.count)) } ?? uid
        guard !id.isEmpty, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        self.id = id
        self.name = name
    }

    func matches(_ candidate: String?) -> Bool {
        guard let candidate else { return false }
        let trim = CharacterSet.whitespacesAndNewlines
        return name.trimmingCharacters(in: trim).caseInsensitiveCompare(candidate.trimmingCharacters(in: trim)) == .orderedSame
    }
}

struct HeadphoneBatteryReading {
    let route: HeadphoneBatteryRoute
    let percent: Int

    init?(route: HeadphoneBatteryRoute, data: Data?) {
        guard let data, data.count == 1, let byte = data.first, byte <= 100 else { return nil }
        self.route = route
        percent = Int(byte)
    }

    func percent(for route: HeadphoneBatteryRoute?) -> Int? {
        self.route == route ? percent : nil
    }
}

/// Only used while the headphones page is visible. The user confirms the match once;
/// names are a discovery filter, not a persistent identifier.
@MainActor
final class HeadphoneBattery: NSObject, ObservableObject, @preconcurrency CBCentralManagerDelegate, @preconcurrency CBPeripheralDelegate {
    enum Phase: Equatable { case idle, searching, confirm, reading, available, unavailable, ambiguous, bluetoothOff, denied }
    private enum Request { case find, read(UUID) }

    @Published private(set) var phase = Phase.idle
    @Published private(set) var reading: HeadphoneBatteryReading?

    private let serviceID = CBUUID(string: "180F")
    private let levelID = CBUUID(string: "2A19")
    private let storageKey = "volna.headphoneBatteryLinks"
    private var route: HeadphoneBatteryRoute?
    private var central: CBCentralManager?
    private var request: Request?
    private var found: [UUID: CBPeripheral] = [:]
    private var device: CBPeripheral?
    private var delay: Task<Void, Never>?
    private var poll: Task<Void, Never>?

    private var links: [String: String] {
        get { UserDefaults.standard.dictionary(forKey: storageKey) as? [String: String] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: storageKey) }
    }

    var isLinked: Bool { savedDevice != nil }

    private var savedDevice: UUID? {
        route.flatMap { links[$0.id] }.flatMap { UUID(uuidString: $0) }
    }

    func show(_ route: HeadphoneBatteryRoute?) {
        guard self.route != route else { return }
        reset()
        self.route = route
        if let savedDevice { start(.read(savedDevice)) }
    }

    func check() {
        guard route != nil else { return }
        if let savedDevice { start(.read(savedDevice)) }
        else { start(.find) }
    }

    func confirm() {
        guard phase == .confirm, let central, central.state == .poweredOn, found.count == 1,
              let candidate = found.values.first else { return }
        found.removeAll()
        connect(candidate, on: central)
    }

    func cancel() { reset() }

    func forget() {
        if let route { links.removeValue(forKey: route.id) }
        reset()
    }

    private func start(_ request: Request) {
        reset()
        self.request = request
        switch request {
        case .find: phase = .searching
        case .read: phase = .reading
        }
        central = CBCentralManager(delegate: self, queue: .main,
                                   options: [CBCentralManagerOptionShowPowerAlertKey: false])
    }

    private func reset(to phase: Phase = .idle) {
        delay?.cancel()
        delay = nil
        poll?.cancel()
        poll = nil
        central?.delegate = nil
        if central?.state == .poweredOn {
            central?.stopScan()
            if let device { central?.cancelPeripheralConnection(device) }
        }
        device?.delegate = nil
        device = nil
        central = nil
        request = nil
        found.removeAll()
        reading = nil
        self.phase = phase
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard self.central === central else { return }
        switch central.state {
        case .poweredOn:
            guard let request else { return }
            self.request = nil
            switch request {
            case .find:
                for p in central.retrieveConnectedPeripherals(withServices: [serviceID]) {
                    if route?.matches(p.name) == true { found[p.identifier] = p }
                }
                central.scanForPeripherals(withServices: [serviceID])
                delay = Task { [weak self] in
                    try? await Task.sleep(for: .seconds(5))
                    guard !Task.isCancelled else { return }
                    self?.finishSearch()
                }
            case .read(let id):
                guard let p = central.retrievePeripherals(withIdentifiers: [id]).first else {
                    reset(to: .unavailable)
                    return
                }
                connect(p, on: central)
            }
        case .unknown: break
        case .unauthorized: reset(to: .denied)
        case .poweredOff: reset(to: .bluetoothOff)
        default: reset(to: .unavailable)
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard self.central === central, phase == .searching,
              route?.matches(peripheral.name) == true ||
                route?.matches(advertisementData[CBAdvertisementDataLocalNameKey] as? String) == true else { return }
        found[peripheral.identifier] = peripheral
    }

    private func finishSearch() {
        guard phase == .searching else { return }
        central?.stopScan()
        switch found.count {
        case 0: reset(to: .unavailable)
        case 1: phase = .confirm
        default: reset(to: .ambiguous)
        }
    }

    private func connect(_ peripheral: CBPeripheral, on central: CBCentralManager) {
        phase = .reading
        device = peripheral
        peripheral.delegate = self
        timeOutRead()
        // A system connection is not necessarily a connection for this central.
        central.connect(peripheral)
    }

    private func timeOutRead() {
        delay?.cancel()
        delay = Task { [weak self] in
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled else { return }
            self?.reset(to: .unavailable)
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard self.central === central, device === peripheral else { return }
        peripheral.discoverServices([serviceID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard self.central === central, device === peripheral else { return }
        reset(to: .unavailable)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard self.central === central, device === peripheral else { return }
        reset(to: .unavailable)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard device === peripheral else { return }
        let services = peripheral.services?.filter { $0.uuid == serviceID } ?? []
        // A single badge cannot accurately describe several separate batteries.
        guard error == nil, services.count == 1, let service = services.first else { reset(to: .unavailable); return }
        peripheral.discoverCharacteristics([levelID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard device === peripheral, service.uuid == serviceID else { return }
        let levels = service.characteristics?.filter { $0.uuid == levelID && $0.properties.contains(.read) } ?? []
        guard error == nil, levels.count == 1, let level = levels.first else { reset(to: .unavailable); return }
        peripheral.readValue(for: level)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard device === peripheral, characteristic.uuid == levelID else { return }
        guard error == nil, let route, let value = HeadphoneBatteryReading(route: route, data: characteristic.value) else {
            reset(to: .unavailable)
            return
        }
        delay?.cancel()
        delay = nil
        if savedDevice != peripheral.identifier { links[route.id] = peripheral.identifier.uuidString }
        reading = value
        phase = .available

        // Refresh only while this page is open, without keeping Bluetooth discovery running.
        poll?.cancel()
        poll = Task { [weak self, weak peripheral, weak characteristic] in
            try? await Task.sleep(for: .seconds(60))
            guard !Task.isCancelled, let self, let peripheral, let characteristic, device === peripheral else { return }
            timeOutRead()
            peripheral.readValue(for: characteristic)
        }
    }
}
