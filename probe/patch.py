import sys
def ed(p,*prs):
    s=open(p).read()
    for a,b in prs:
        assert s.count(a)>=1,(p,a); s=s.replace(a,b,1)
    open(p,'w').write(s)
r=sys.argv[1]+'/Aidoku/'
ed(r+'App/SceneDelegate.swift',('            window.makeKeyAndVisible()\n','            window.makeKeyAndVisible()\n            if CommandLine.arguments.contains("-probe") { Task { await ProbeLog.open(in: window) } }\n'))
p=r+'Features/Reader/ReaderViewController.swift'
ed(p,
('    private func setCurrentPages(_ pages: ClosedRange<Int>, position: Double? = nil) {\n','    private func setCurrentPages(_ pages: ClosedRange<Int>, position: Double? = nil) {\n        ProbeLog.add("PAGE \\(pages) of \\(chapter.chapterNumber ?? 0) total=\\(toolbarView.totalPages ?? -1)")\n'),
('        guard chapter != self.chapter else { return }\n','        guard chapter != self.chapter else { return }\n        ProbeLog.add("CHAPTER -> \\(chapter.chapterNumber ?? 0) while page=\\(currentPage)")\n'),
('    func setCompleted() {\n','    func setCompleted() {\n        ProbeLog.add("COMPLETED \\(chaptersToMark.map { $0.chapterNumber ?? 0 })")\n'),
('        await HistoryManager.shared.setProgress(\n','        ProbeLog.add("SAVE page \\(currentPage) in \\(chapter.chapterNumber ?? 0)")\n        await HistoryManager.shared.setProgress(\n'),
('    override func viewWillDisappear(_ animated: Bool) {\n','    override func viewWillDisappear(_ animated: Bool) {\n        ProbeLog.add("CLOSING")\n        Task { try? await Task.sleep(nanoseconds: 2_000_000_000); await ProbeLog.dump(manga) }\n'),
)
open(p,'a').write('''
@MainActor
enum ProbeLog {
    private static let start = Date()
    private static let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("probe.log")
    nonisolated static func add(_ s: String) {
        let f = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("probe.log")
        let line = Data((String(format: "%.2f ", Date().timeIntervalSince1970.truncatingRemainder(dividingBy: 1000)) + s + "\\n").utf8)
        if let h = try? FileHandle(forWritingTo: f) { h.seekToEndOfFile(); h.write(line); try? h.close() } else { try? line.write(to: f) }
    }
    static func open(in window: UIWindow) async {
        let arg = UserDefaults.standard
        add("=== \\(arg.string(forKey: "probeName") ?? "") mode=\\(arg.string(forKey: "Reader.readingMode") ?? "")")
        for (n, s) in [(UIScene.willDeactivateNotification, "willDeactivate"), (UIScene.didEnterBackgroundNotification, "background"), (UIScene.willEnterForegroundNotification, "foreground"), (UIScene.didActivateNotification, "active")] {
            NotificationCenter.default.addObserver(forName: n, object: nil, queue: nil) { _ in add("-- " + s) }
        }
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        let source = AidokuRunner.Source.local()
        await LocalFileManager.shared.scanLocalFiles()
        guard var manga = await LocalFileDataManager.shared.fetchLocalSeries().first else { return add("no series") }
        manga.chapters = await LocalFileDataManager.shared.fetchChapters(mangaId: manga.key)
        add("chapters \\((manga.chapters ?? []).map { $0.chapterNumber ?? -1 })")
        await HistoryManager.shared.removeHistory(mangaId: manga.identifier)
        guard let chapter = manga.chapters?.first(where: { $0.chapterNumber == 2 }) else { return add("no chapter") }
        let reader = ReaderViewController(source: source, manga: manga, chapter: chapter, startPage: max(arg.integer(forKey: "probeStart"), 1))
        let nav = ReaderNavigationController(readerViewController: reader)
        nav.modalPresentationStyle = .fullScreen
        window.rootViewController?.present(nav, animated: true)
        add("OPEN")
        Task {
            while window.windowScene?.activationState != .background { try? await Task.sleep(nanoseconds: 50_000_000) }
            while window.windowScene?.activationState != .foregroundActive { try? await Task.sleep(nanoseconds: 50_000_000) }
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            reader.close()
        }
    }
    static func dump(_ manga: AidokuRunner.Manga) async {
        let history = await CoreDataManager.shared.getReadingHistory(mangaId: manga.identifier)
        let all = (manga.chapters ?? []).reversed().map { c in "ch\\(Int(c.chapterNumber ?? 0))=" + (history[c.key].map { $0.page == -1 ? "READ" : "p\\($0.page)" } ?? "unread") }
        add("RESULT " + all.joined(separator: " "))
    }
}
''')
