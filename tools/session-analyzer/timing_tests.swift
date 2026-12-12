import Foundation

@main
struct TimingTests {
    static func main() throws {
        let sample = AutocompleteTimingSample(
            buildID: "test", published: true, armed: true,
            requestedAt: 1, serviceStartedAt: 1.002, preparedAt: 1.005,
            dequeuedAt: 1.012, engineMs: 4, completedAt: 1.018, deliveredAt: 1.025)
        let parts = [sample.taskWaitMs, sample.preparationMs, sample.queueWaitMs,
                     sample.engineMs, sample.otherServiceMs, sample.deliveryMs]
        for (actual, expected) in zip(parts, [2.0, 3, 7, 4, 2, 7]) {
            precondition(abs(actual - expected) < 0.001)
        }
        precondition(abs(parts.reduce(0, +) - sample.requestToDeliveryMs) < 0.001)
        let discarded = AutocompleteTimingSample(
            buildID: "test", published: false, armed: true,
            requestedAt: nil, serviceStartedAt: 1, preparedAt: 1,
            dequeuedAt: 1, engineMs: 0, completedAt: 1, deliveredAt: 1.01)
        precondition(!discarded.armed)
        precondition(discarded.taskWaitMs == 0)
        // Explicit allowlist: new fields require a deliberate privacy review.
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(sample)) as! [String: Any]
        precondition(Set(json.keys) == Set([
            "schema", "buildID", "published", "armed", "taskWaitMs", "preparationMs",
            "queueWaitMs", "engineMs", "otherServiceMs", "deliveryMs", "requestToDeliveryMs",
        ]))
        print("PASS — timing stages, discarded-result semantics, content-free schema")
    }
}
