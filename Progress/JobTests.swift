import Foundation

@main
struct Tests {
    static func main() {
        var job = Job()
        let events = ["add", "1", "日本\n語", "add", "2", "Folder", "archive", "", "Folder/a.mp4"]
        for byte in (events.joined(separator: "\0") + "\0").utf8 {
            job.consume(Data([byte]))
        }
        assert(job.rows.map(\.status) == ["wait", "run"])
        job.apply("archive", "", "日本\n語")
        assert(job.rows.map(\.status) == ["run", "done"])
        job.apply("end", "", "")
        assert(job.finished && job.rows.allSatisfy { $0.status == "done" })

        var nested = Job()
        nested.apply("add", "1", "outer.zip")
        nested.apply("run", "1", "")
        nested.apply("add", "1.1", "inner.pptx")
        nested.apply("add", "1.1.1", "media/a.png")
        nested.apply("warning", "", "brew install imagemagick")
        nested.apply("skip", "1.1.1", "ImageMagick が見つかりません")
        assert(nested.warning == "brew install imagemagick")
        assert(nested.rows[2].reason == "ImageMagick が見つかりません")
        assert(nested.rows[0].reason.isEmpty)
        nested.apply("abort", "", "")
        assert(nested.interrupted && nested.rows.map(\.status) == ["failed", "failed", "skip"])
        print("Progress model tests passed")
    }
}
