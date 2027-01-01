import Foundation

struct Row {
    let id: String
    let path: String
    var status = "wait"
    var reason = ""
    var depth: Int { id.filter { $0 == "." }.count }
}

struct Job {
    var rows: [Row] = []
    var finished = false
    var active = ""
    var archivePath = ""
    var interrupted = false
    var warning = ""
    private var pending = Data()
    private var fields: [String] = []

    // Three NUL-terminated UTF-8 fields. A poll may end in the middle of a character.
    mutating func consume(_ bytes: Data) {
        pending.append(bytes)
        var start = pending.startIndex
        for end in pending.indices where pending[end] == 0 {
            fields.append(String(decoding: pending[start..<end], as: UTF8.self))
            start = end + 1
            if fields.count == 3 {
                apply(fields[0], fields[1], fields[2])
                fields.removeAll(keepingCapacity: true)
            }
        }
        pending.removeSubrange(..<start)
    }

    mutating func apply(_ event: String, _ id: String, _ value: String) {
        switch event {
        case "warning":
            warning = value
        case "add":
            rows.append(Row(id: id, path: value))
        case "archive":
            // 7-Zip may reorder inputs. Match descendants to their selected directory.
            archivePath = value
            let path = value.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if let row = rows.first(where: { path == $0.path || path.hasPrefix($0.path + "/") }) {
                if active != row.id {
                    if !active.isEmpty { apply("done", active, "") }
                    apply("run", row.id, "")
                }
            }
        case "end", "abort":
            finished = true
            interrupted = event == "abort"
            for i in rows.indices where ["run", "wait"].contains(rows[i].status) {
                rows[i].status = interrupted ? "failed" : "done"
            }
            active = ""
            archivePath = ""
        default:
            guard let i = rows.lastIndex(where: { $0.id == id }) else { return }
            rows[i].status = event
            rows[i].reason = value
            if event == "run" { active = id }
        }
    }
}
