public enum CameraError: Error, Equatable {
    case notFound
    case noInterface
    case noVideo
    case calibrationReadFailed(received: Int, expected: Int)
    case invalidCalibration(tables: Int)
    case shutterDidNotClose
    case noReferenceFrame
}
