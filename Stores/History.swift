import Foundation
struct Sample:Identifiable {
    let id: Date
    let watts: Double
    let segment: Int
}
struct History {
    private(set) var samples=[Sample]()
    private(set) var latest:Date?
    private var segment=0
    mutating func breakLine() { segment += 1 }
    mutating func add(_ watts:Double?,at time:Date) {
        latest=time
        if let last=samples.last {
            let interval=time.timeIntervalSince(last.id)
            if interval <= 0 { samples.removeAll() }
            if interval > 22 { breakLine() }
        }
        samples.removeAll {time.timeIntervalSince($0.id)>900}
        guard let watts, watts.isFinite else { breakLine(); return }
        samples.append(Sample(id:time,watts:watts,segment:segment))
        if samples.count>901 { samples.removeFirst(samples.count-901) }
    }
    func isStale(at time:Date)->Bool {
        guard let last=samples.last else { return true }
        return time.timeIntervalSince(last.id)>22
    }
}
