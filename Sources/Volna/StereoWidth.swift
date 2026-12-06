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

    /// Crossfeed for headphones: how much of the other channel, low-passed, is mixed in (0 = off).
    private let feedBox = UnsafeMutablePointer<Float>.allocate(capacity: 1)
    /// The cut-off of the low-pass in Hz, and the sample rate it is computed for.
    private let cutBox = UnsafeMutablePointer<Float>.allocate(capacity: 2)
    /// The low-passed left and right of the last sample, kept between pieces of sound.
    private let state = UnsafeMutablePointer<Float>.allocate(capacity: 2)

    var width: Float {
        get { widthBox.pointee }
        set { widthBox.pointee = max(0, min(2, newValue)) }
    }

    var crossfeed: Crossfeed = .off {
        didSet {
            feedBox.pointee = crossfeed.gain
            cutBox[0] = crossfeed.cutoff
        }
    }

    override init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws {
        widthBox.initialize(to: 1)
        feedBox.initialize(to: 0)
        cutBox.initialize(to: 700)
        cutBox[1] = 44100
        state.initialize(to: 0)
        state[1] = 0
        try super.init(componentDescription: componentDescription, options: options)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        inputs = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [try AUAudioUnitBus(format: format)])
        outputs = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [try AUAudioUnitBus(format: format)])
        maximumFramesToRender = 4096
    }

    deinit {
        widthBox.deallocate()
        feedBox.deallocate()
        cutBox.deallocate()
        state.deallocate()
    }

    override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        cutBox[1] = Float(outputBusses[0].format.sampleRate)
        state[0] = 0
        state[1] = 0
    }

    override var inputBusses: AUAudioUnitBusArray { inputs }
    override var outputBusses: AUAudioUnitBusArray { outputs }
    override var canProcessInPlace: Bool { true }
    override var channelCapabilities: [NSNumber]? { [2, 2] }

    override var internalRenderBlock: AUInternalRenderBlock {
        let box = widthBox, feedBox = feedBox, cutBox = cutBox, state = state
        return { flags, time, frames, _, output, _, pull in
            guard let pull else { return kAudioUnitErr_NoConnection }
            var pullFlags = AudioUnitRenderActionFlags()
            let status = pull(&pullFlags, time, frames, 0, output)
            guard status == noErr else { return status }
            let k = box.pointee, g = feedBox.pointee
            if k == 1, g == 0 { return noErr }
            let list = UnsafeMutableAudioBufferListPointer(output)
            guard list.count >= 2, let l = list[0].mData?.assumingMemoryBound(to: Float.self),
                  let r = list[1].mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            // crossfeed: each ear also hears the other channel, softened (low-passed) and quieter, as from speakers in a room
            let a = g > 0 ? expf(-2 * Float.pi * cutBox[0] / max(8000, cutBox[1])) : 0, norm = 1 / (1 + g)
            var lpL = state[0], lpR = state[1]
            for i in 0..<Int(frames) {
                var left = l[i], right = r[i]
                if k != 1 {
                    let mid = (left + right) * 0.5, side = (left - right) * 0.5 * k
                    // wider means louder sides: the middle gives way a little so that nothing clips
                    let m = k > 1 ? mid * (1 - (k - 1) * 0.15) : mid
                    left = m + side
                    right = m - side
                }
                if g > 0 {
                    lpL = (1 - a) * left + a * lpL
                    lpR = (1 - a) * right + a * lpR
                    let newLeft = (left + g * lpR) * norm
                    right = (right + g * lpL) * norm
                    left = newLeft
                }
                l[i] = left
                r[i] = right
            }
            state[0] = lpL
            state[1] = lpR
            return noErr
        }
    }
}

/// Crossfeed strengths, after the classic Bauer settings: how much of the other ear and up to which frequency.
enum Crossfeed: Int, CaseIterable, Identifiable {
    case off, light, medium, strong
    var id: Int { rawValue }

    var name: String {
        switch self {
        case .off: tr("Выключен")
        case .light: tr("Лёгкий")
        case .medium: tr("Средний")
        case .strong: tr("Сильный")
        }
    }

    /// −9.5, −6 and −4.5 dB.
    var gain: Float {
        switch self {
        case .off: 0
        case .light: 0.335
        case .medium: 0.5
        case .strong: 0.6
        }
    }

    var cutoff: Float { self == .light ? 650 : 700 }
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
