import CoreGraphics
nonisolated struct OnDeviceAnalyzer: PhotoAnalyzing {
    func analyze(_ image: CGImage, knownPlaces: [String]) -> AsyncThrowingStream<AnalysisEvent, any Error> {
        AsyncThrowingStream { $0.yield(.finished(.empty)); $0.finish() }
    }
}
