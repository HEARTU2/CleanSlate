import CoreGraphics

/// Works out which displays need a cover added, removed or resized.
struct DisplayPlan {
    let add: Set<CGDirectDisplayID>
    let remove: Set<CGDirectDisplayID>
    let move: Set<CGDirectDisplayID>

    init(current: [CGDirectDisplayID: CGRect], wanted: [CGDirectDisplayID: CGRect]) {
        add = Set(wanted.keys).subtracting(current.keys)
        remove = Set(current.keys).subtracting(wanted.keys)
        move = Set(wanted.filter { current[$0.key].map { [frame = $0.value] in $0 != frame } ?? false }.keys)
    }
}
