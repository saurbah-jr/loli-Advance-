import Vision
import AVFoundation
import Combine

class FocusDetector: ObservableObject {
    @Published var isFocused = false

    private var lastDetectionTime: Date = .distantPast
    private let detectionInterval: TimeInterval = 0.5
    private let sequenceHandler = VNSequenceRequestHandler()
    private let processQueue = DispatchQueue(label: "focus.detector")

    /// Called on CameraManager's camera.frames queue (single writer).
    /// Reject frames here before any async dispatch so we don't churn the queue
    /// at 30fps when we only want ~2 detections per second.
    func processFrame(_ sampleBuffer: CMSampleBuffer) {
        let now = Date()
        guard now.timeIntervalSince(lastDetectionTime) >= detectionInterval else { return }
        lastDetectionTime = now

        processQueue.async { [weak self] in
            self?.doProcessFrame(sampleBuffer)
        }
    }

    private func doProcessFrame(_ sampleBuffer: CMSampleBuffer) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let request = VNDetectFaceRectanglesRequest { [weak self] request, _ in
            guard let results = request.results as? [VNFaceObservation],
                  let face = results.first else {
                DispatchQueue.main.async { self?.isFocused = false }
                return
            }

            let focused = self?.evaluateFocus(face: face) ?? false
            DispatchQueue.main.async { self?.isFocused = focused }
        }

        try? sequenceHandler.perform([request], on: pixelBuffer, orientation: .leftMirrored)
    }

    private func evaluateFocus(face: VNFaceObservation) -> Bool {
        // Face present + large enough in frame = user at screen.
        // Dropped landmarks/eye-openness check — too noisy on blinks and ~10× CPU cost.
        return face.boundingBox.width > 0.08
    }
}
