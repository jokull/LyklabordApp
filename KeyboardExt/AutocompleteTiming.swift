#if DEVELOPER_RECORDING && DEBUG
import Foundation

/// Content-free, monotonic request-to-publication timing. No input, candidate,
/// key identity, field identity, or persistent user identifier belongs here.
struct AutocompleteTimingSample: Encodable {
    let schema = "lyklabord.autocomplete-timing.v1"
    let buildID: String
    let published: Bool
    let armed: Bool
    let taskWaitMs: Double
    let preparationMs: Double
    let queueWaitMs: Double
    let engineMs: Double
    let otherServiceMs: Double
    let deliveryMs: Double
    let requestToDeliveryMs: Double

    init(buildID: String, published: Bool, armed: Bool,
         requestedAt: TimeInterval?, serviceStartedAt: TimeInterval,
         preparedAt: TimeInterval, dequeuedAt: TimeInterval,
         engineMs: Double, completedAt: TimeInterval, deliveredAt: TimeInterval) {
        self.buildID = buildID
        self.published = published
        self.armed = published && armed
        func ms(_ start: TimeInterval, _ end: TimeInterval) -> Double {
            max(0, (end - start) * 1000)
        }
        let start = requestedAt ?? serviceStartedAt
        taskWaitMs = ms(start, serviceStartedAt)
        preparationMs = ms(serviceStartedAt, preparedAt)
        queueWaitMs = ms(preparedAt, dequeuedAt)
        self.engineMs = max(0, engineMs)
        otherServiceMs = max(0, ms(dequeuedAt, completedAt) - self.engineMs)
        deliveryMs = ms(completedAt, deliveredAt)
        requestToDeliveryMs = ms(start, deliveredAt)
    }
}
#endif
