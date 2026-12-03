import AVFoundation

/// Makes the stereo narrower or wider: the middle (what both ears share) stays, the sides (the difference) are scaled.
/// 0 = mono, 1 = as recorded, 2 = twice as wide. iOS has no such effect, so it is a small audio unit of our own.
final class StereoWidthUnit: AUAudioUnit {
    static let description = AudioComponentDescription(componentType: kAudioUnitType_Effect, componentSubType: fourCC("wdth"),
                                                       componentManufacturer: fourCC("Voln"), componentFlags: 0, componentFlagsMask: 0)
    private static var registered = false

    /// Once, before the first unit is made.
    static func register() {
        guard !registered else { return }
        registered = true
        AUAudioUnit.registerSubclass(StereoWidthUnit.self, as: description, name: "Volna: stereo width", version: 1)
    }

    private static func fourCC(_ s: String) -> FourCharCode { s.utf8.reduce(0) { $0 << 8 | FourCharCode($1) } }

    private var inputs: AUAudioUnitBusArray!
    private var outputs: AUAudioUnitBusArray!
    /// Read by the sound thread on every piece of sound; a plain number is enough for it.
    private let widthBox = UnsafeMutablePointer<Float>.allocate(capacity: 1)

    var width: Float {
        get { widthBox.pointee }
        set { widthBox.pointee = max(0, min(2, newValue)) }
    }

    override init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws {
        widthBox.initialize(to: 1)
        try super.init(componentDescription: componentDescription, options: options)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        inputs = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [try AUAudioUnitBus(format: format)])
        outputs = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [try AUAudioUnitBus(format: format)])
        maximumFramesToRender = 4096
    }

    deinit { widthBox.deallocate() }

    override var inputBusses: AUAudioUnitBusArray { inputs }
    override var outputBusses: AUAudioUnitBusArray { outputs }
    override var canProcessInPlace: Bool { true }
    override var channelCapabilities: [NSNumber]? { [2, 2] }

    override var internalRenderBlock: AUInternalRenderBlock {
        let box = widthBox
        return { flags, time, frames, _, output, _, pull in
            guard let pull else { return kAudioUnitErr_NoConnection }
            var pullFlags = AudioUnitRenderActionFlags()
            let status = pull(&pullFlags, time, frames, 0, output)
            guard status == noErr else { return status }
            let k = box.pointee
            if k == 1 { return noErr }
            let list = UnsafeMutableAudioBufferListPointer(output)
            guard list.count >= 2, let l = list[0].mData?.assumingMemoryBound(to: Float.self),
                  let r = list[1].mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            for i in 0..<Int(frames) {
                let mid = (l[i] + r[i]) * 0.5, side = (l[i] - r[i]) * 0.5 * k
                // wider means louder sides: the middle gives way a little so that nothing clips
                let m = k > 1 ? mid * (1 - (k - 1) * 0.15) : mid
                l[i] = m + side
                r[i] = m - side
            }
            return noErr
        }
    }
}

/// The reverberation presets of iOS that suit music, in the order they are shown.
enum ReverbRoom: String, CaseIterable, Identifiable {
    case small, room, hall, large, cathedral, plate
    var id: String { rawValue }

    var name: String {
        switch self {
        case .small: tr("Маленькая комната")
        case .room: tr("Комната")
        case .hall: tr("Зал")
        case .large: tr("Большой зал")
        case .cathedral: tr("Собор")
        case .plate: tr("Пластина")
        }
    }

    var preset: AVAudioUnitReverbPreset {
        switch self {
        case .small: .smallRoom
        case .room: .mediumRoom
        case .hall: .mediumHall
        case .large: .largeHall
        case .cathedral: .cathedral
        case .plate: .plate
        }
    }
}
