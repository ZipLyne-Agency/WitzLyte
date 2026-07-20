import Foundation

enum IntensityPolicy {
    static let identity: CGFloat = 1.0
    static let snapDistance: CGFloat = 0.08

    static func normalized(_ value: CGFloat, minimum: CGFloat, maximum: CGFloat) -> CGFloat {
        let lowerBound = minimum.isFinite ? minimum : 0.2
        let upperBound = maximum.isFinite ? max(maximum, identity) : identity
        guard value.isFinite else { return identity }

        let snapped = abs(value - identity) < snapDistance ? identity : value
        return max(lowerBound, min(upperBound, snapped))
    }

    static func maximumHeadroom(from values: [CGFloat]) -> CGFloat {
        let reported = values.filter { $0.isFinite && $0 > 0 }.max() ?? identity
        return max(reported, identity)
    }

    static func normalized(
        _ value: CGFloat,
        minimum: CGFloat,
        reportedHeadroomValues: [CGFloat]
    ) -> CGFloat {
        normalized(
            value,
            minimum: minimum,
            maximum: maximumHeadroom(from: reportedHeadroomValues)
        )
    }
}
