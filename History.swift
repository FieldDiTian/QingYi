import SwiftUI

struct HistoryView: View {
  @State private var entries = [Entry]()
  @State private var search = ""
  @State private var stars = false
  @State private var confirm = false
  @State private var failure = false
  func reload(_ edit: (Notebook) throws -> Void = { _ in }) {
    do {
      let db = try Notebook()
      try edit(db)
      entries = try db.all()
    } catch { failure = true }
  }
  var body: some View {
    let matches = entries.filter { row in
      (!stars || row.starred)
        && (search.isEmpty
          || [row.word, row.meaning, row.example, row.translation].contains {
            $0.localizedCaseInsensitiveContains(search)
          })
    }
    VStack(spacing: 0) {
      HStack(spacing: 12) {
        Image(systemName: "book.closed.fill").foregroundStyle(.teal).font(.title2)
        Text("单词本").font(.title2.bold())
        Spacer()
        Picker("", selection: $stars) {
          Text("全部记录").tag(false)
          Text("已收藏   " + String(entries.filter { $0.starred }.count)).tag(true)
        }.pickerStyle(.segmented).labelsHidden().frame(width: 196)
        HStack {
          Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
          TextField("单词、释义或例句", text: $search).textFieldStyle(.plain)
          if !search.isEmpty {
            Button {
              search = ""
            } label: {
              Image(systemName: "xmark.circle.fill")
            }.buttonStyle(.plain)
          }
        }.padding(8).frame(width: 205).background(
          .quaternary, in: RoundedRectangle(cornerRadius: 10))
      }.padding()
      Divider()
      if matches.isEmpty {
        ContentUnavailableView(
          search.isEmpty ? (stars ? "还没有收藏" : "还没有查询记录") : "没有匹配的记录",
          systemImage: "book.closed", description: Text("重压查词后，点星标收藏单词和例句。"))
      } else {
        List(matches) { row in
          VStack(alignment: .leading, spacing: 7) {
            HStack {
              Text(row.word).font(.title3.bold()).textSelection(.enabled)

              Spacer()
              Text(row.date, format: .dateTime.year().month().day().hour().minute()).font(.caption)
                .foregroundStyle(.secondary)
              Button {
                reload { try $0.star(row, !row.starred) }
              } label: {
                Image(systemName: row.starred ? "star.fill" : "star").foregroundStyle(
                  row.starred ? Color.orange : Color.secondary)
              }.help(row.starred ? "取消收藏" : "收藏")
              Button {
                reload { try $0.remove(row) }
              } label: {
                Image(systemName: "trash")
              }.help("删除记录")
            }.buttonStyle(.borderless)
            Text(row.meaning).foregroundStyle(.teal).font(.headline).textSelection(.enabled)
            Text(row.example).font(.body).textSelection(.enabled).padding(.top, 3)
            Text(row.translation).foregroundStyle(.secondary).textSelection(.enabled)
          }.padding(16).background(
            Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14)
          )
          .listRowSeparator(.hidden).listRowBackground(Color.clear)
        }.listStyle(.plain).scrollContentBackground(.hidden).padding(.vertical, 6)
      }
      Divider()
      HStack {
        Text("共 \(matches.count) 条").foregroundStyle(.secondary)
        Spacer()
        Button("清除未收藏记录…") { confirm = true }.disabled(!entries.contains { !$0.starred })
      }.padding()
    }.frame(minWidth: 600, minHeight: 380)
      .onAppear { reload() }
      .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) {
        _ in reload()
      }
      .alert("清除所有未收藏的查询记录？", isPresented: $confirm) {
        Button("取消", role: .cancel) {}
        Button("清除", role: .destructive) { reload { try $0.clear() } }
      }
      .alert("无法读写本机单词本", isPresented: $failure) { Button("好") {} }
  }
}
func makeHistory() -> NSWindow {
  let window = NSWindow(contentViewController: NSHostingController(rootView: HistoryView()))
  window.title = "单词本 · 查询历史"
  window.styleMask = [.titled, .closable, .resizable, .miniaturizable]
  window.setContentSize(NSSize(width: 740, height: 540))
  window.isReleasedWhenClosed = false
  window.center()
  return window
}
