import AVFoundation
import AppKit

class CameraManager: NSObject, ObservableObject {
    let captureSession = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "camera.session")
    private var isConfigured = false
    var onFrame: ((CMSampleBuffer) -> Void)?

    @Published var isAuthorized = AVCaptureDevice.authorizationStatus(for: .video) == .authorized

    /// Request permission only. Does NOT start capturing — call start() separately.
    func requestAccess() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)

        switch status {
        case .authorized:
            DispatchQueue.main.async { self.isAuthorized = true }
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async { self?.isAuthorized = granted }
            }
        default:
            DispatchQueue.main.async { self.isAuthorized = false }
        }
    }

    /// Re-check permission (e.g. after user toggles in System Settings).
    func recheckAuthorization() {
        let authorized = AVCaptureDevice.authorizationStatus(for: .video) == .authorized
        DispatchQueue.main.async {
            if authorized != self.isAuthorized {
                self.isAuthorized = authorized
            }
        }
    }

    /// Start capturing frames. If permission hasn't been decided yet, request it first
    /// and retry after grant. No-op if already running or permission denied.
    func start() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            startSessionOnQueue()
        case .notDetermined:
            // TCC dialog never got a response yet — ask now, then retry on grant.
            NSApp.activate(ignoringOtherApps: true)
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    self?.isAuthorized = granted
                    if granted { self?.startSessionOnQueue() }
                }
            }
        default:
            // Denied or restricted — nothing we can do without user intervention.
            return
        }
    }

    private func startSessionOnQueue() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard !captureSession.isRunning else { return }
            if !isConfigured { configure() }
            captureSession.startRunning()
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            self?.captureSession.stopRunning()
        }
    }

    private func configure() {
        captureSession.beginConfiguration()
        captureSession.sessionPreset = .low

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let input = try? AVCaptureDeviceInput(device: camera) else {
            captureSession.commitConfiguration()
            return
        }

        if captureSession.canAddInput(input) {
            captureSession.addInput(input)
        }

        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "camera.frames"))
        videoOutput.alwaysDiscardsLateVideoFrames = true
        if captureSession.canAddOutput(videoOutput) {
            captureSession.addOutput(videoOutput)
        }

        // Cap capture at 10fps — but only if the device supports it.
        // Some cameras (DAL devices, external) are locked at a single rate (e.g. 30fps)
        // and throw NSInvalidArgumentException if you try to override.
        let targetFps = 10.0
        let ranges = camera.activeFormat.videoSupportedFrameRateRanges
        let canTarget10 = ranges.contains { $0.minFrameRate <= targetFps && $0.maxFrameRate >= targetFps }
        if canTarget10, (try? camera.lockForConfiguration()) != nil {
            let fps = CMTime(value: 1, timescale: Int32(targetFps))
            camera.activeVideoMinFrameDuration = fps
            camera.activeVideoMaxFrameDuration = fps
            camera.unlockForConfiguration()
        }
        // If we can't cap FPS here, detector's 0.25s interval still skips ~7/8 frames on a 30fps stream.

        captureSession.commitConfiguration()
        isConfigured = true
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        onFrame?(sampleBuffer)
    }
}
