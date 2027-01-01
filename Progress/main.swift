import AppKit

let labels = ["wait":"待機中", "run":"処理中", "done":"完了", "skip":"スキップ", "failed":"失敗"]
let colors: [String:NSColor] = ["run":.systemBlue, "done":.systemGreen, "failed":.systemRed, "skip":.systemOrange]

final class Panel: NSObject, NSTableViewDataSource, NSTableViewDelegate, NSWindowDelegate {
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 560, height: 370),
                          styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
    let summary = NSTextField(labelWithString: "準備中…")
    let detail = NSTextField(labelWithString: "対象を確認しています…")
    let warning = NSTextField(wrappingLabelWithString: "")
    let bar = NSProgressIndicator()
    let table = NSTableView()
    var job = Job()
    let file: FileHandle
    let owner: pid_t

    init(_ name: String, _ owner: pid_t, _ file: FileHandle) {
        self.file = file
        self.owner = owner
        super.init()
        window.title = name
        window.delegate = self
        window.isReleasedWhenClosed = false
        let showReason = name == "Shlink"
        if showReason { window.setContentSize(NSSize(width: 800, height: 440)) }
        window.minSize = NSSize(width: showReason ? 640 : 380, height: showReason ? 320 : 220)
        warning.textColor = .systemOrange
        warning.isSelectable = true
        warning.isHidden = true
        warning.setContentCompressionResistancePriority(.required, for: .vertical)
        window.level = .floating
        summary.font = .systemFont(ofSize: 15, weight: .semibold)
        detail.textColor = .secondaryLabelColor
        detail.lineBreakMode = .byTruncatingMiddle
        detail.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        bar.isIndeterminate = false
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        table.usesAlternatingRowBackgroundColors = true
        table.rowHeight = 26
        table.allowsColumnReordering = false
        let columns = showReason ? ["ファイル", "状態", "理由"] : ["ファイル", "状態"]
        for title in columns {
            let col = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(title))
            col.title = title
            col.width = title == "状態" ? 90 : title == "理由" ? 300 : showReason ? 325 : 400
            col.resizingMask = title == "状態" ? [] : [.autoresizingMask, .userResizingMask]
            table.addTableColumn(col)
        }
        table.columnAutoresizingStyle = .firstColumnOnlyAutoresizingStyle
        table.delegate = self
        table.dataSource = self
        scroll.documentView = table
        let stack = NSStackView(views: [summary, bar, warning, detail, scroll])
        stack.orientation = .vertical
        stack.alignment = .width
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 16, left: 18, bottom: 18, right: 18)
        window.contentView = stack
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [self] timer in
            let data = file.readDataToEndOfFile()
            if !data.isEmpty { job.consume(data) }
            if !job.finished && kill(owner, 0) != 0 {
                job.consume(file.readDataToEndOfFile())
                if !job.finished { job.apply("abort", "", "") }
            }
            if !data.isEmpty || job.finished { refresh() }
            if job.finished {
                timer.invalidate()
                window.level = .normal
                let review = job.rows.contains { $0.status == "failed" || !$0.reason.isEmpty }
                if !job.interrupted && !review && job.warning.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { NSApp.terminate(nil) }
                }
            }
        }
    }

    func refresh() {
        if warning.stringValue != job.warning {
            warning.stringValue = job.warning
            warning.isHidden = job.warning.isEmpty
        }
        job.rows.sort { $0.id.compare($1.id, options: .numeric) == .orderedAscending }
        let roots = job.rows.filter { $0.depth == 0 }
        let count = roots.filter { !["wait", "run"].contains($0.status) }.count
        let errors = job.rows.filter { $0.status == "failed" }.count
        let title = job.interrupted ? "処理中断" : job.finished ? "処理終了" : "処理中"
        summary.stringValue = "\(title)    \(count) / \(roots.count) 件" + (errors > 0 ? "    失敗 \(errors) 件（内部含む）" : "")
        bar.maxValue = Double(max(1, roots.count))
        bar.doubleValue = Double(count)
        if job.finished {
            let skipped = job.rows.filter { $0.status == "skip" }.count
            detail.stringValue = "完了 \(job.rows.filter { $0.status == "done" }.count) 件 ・ スキップ \(skipped) 件（内部含む）"
        } else if !job.archivePath.isEmpty {
            detail.stringValue = job.archivePath
        } else if let row = job.rows.first(where: { $0.id == job.active }) {
            detail.stringValue = row.path
        }
        table.reloadData()
        if let i = job.rows.firstIndex(where: { $0.id == job.active }) { table.scrollRowToVisible(i) }
    }

    func numberOfRows(in tableView: NSTableView) -> Int { job.rows.count }
    func tableView(_ tableView: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? {
        let item = job.rows[row]
        if column?.title == "理由" {
            let field = NSTextField(labelWithString: item.reason)
            field.lineBreakMode = .byTruncatingTail
            field.toolTip = item.reason
            return field
        }
        let status = column?.title == "状態"
        let field = NSTextField(labelWithString: status ? labels[item.status] ?? "" :
            String(repeating: "    ", count: item.depth) + (item.depth == 0 ? (item.path as NSString).lastPathComponent : "↳ " + item.path))
        field.lineBreakMode = .byTruncatingMiddle
        field.toolTip = item.path
        if status { field.textColor = colors[item.status] ?? .secondaryLabelColor }
        if item.status == "run" { field.font = .boldSystemFont(ofSize: 13) }
        return field
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.terminate(nil)
    }
}

let args = CommandLine.arguments
guard args.count == 4, let owner = Int32(args[3]), owner > 1,
      let file = FileHandle(forReadingAtPath: args[2]) else { exit(1) }
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let panel = Panel(args[1], owner, file)
app.run()
