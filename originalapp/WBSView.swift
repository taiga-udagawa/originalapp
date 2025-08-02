//
//  WBSView.swift
//  originalapp
//
//  Created by Tiger Udagawa on 2025/07/26.
//

import SwiftUI

enum Priority: Int, Comparable {
    case one = 1
    case two = 2
    case three = 3

    var label: String {
        switch self {
        case .one: return "教科"
        case .two: return "課題"
        case .three: return "作業"
        }
    }

    static func < (lhs: Priority, rhs: Priority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var color: Color {
        switch self {
        case .one: return Color.blue.opacity(0.85)
        case .two: return Color.orange.opacity(0.85)
        case .three: return Color.green.opacity(0.85)
        }
    }

    func nextLower() -> Priority? {
        switch self {
        case .one: return .two
        case .two: return .three
        case .three: return nil
        }
    }
}

enum Status: String, CaseIterable, Equatable {
    case notStarted = "未着手"
    case inProgress = "進行中"
    case completed = "完了"
}

class Task: Identifiable, ObservableObject {
    let id = UUID()
    @Published var name: String
    @Published var start: Date
    @Published var end: Date
    @Published var status: Status {
        didSet {
            if oldValue == .inProgress && status != .inProgress {
                switch status {
                case .notStarted: progress = 0
                case .completed: progress = 100
                default: break
                }
            }
        }
    }
    @Published var progress: Double {
        didSet {
            if priority == .one { return }
            if progress > 0 && progress < 100 {
                if status != .inProgress {
                    status = .inProgress
                }
            } else if progress <= 0 {
                status = .notStarted
            } else if progress >= 100 {
                status = .completed
            }
        }
    }
    @Published var children: [Task]
    @Published var isExpanded: Bool = true
    let priority: Priority
    weak var parent: Task?

    init(name: String, start: Date, end: Date, priority: Priority, status: Status = .notStarted, progress: Double = 0, children: [Task] = []) {
        self.name = name
        self.start = start
        self.end = end
        self.priority = priority
        self.status = status
        self.progress = progress
        self.children = children
        for child in children {
            child.parent = self
        }
        if priority == .one {
            self.status = computedSubjectStatus()
            self.progress = computedSubjectProgress()
        } else {
            self.progress = progress
            self.status = status
        }
    }

    var isEditableDates: Bool {
        priority != .one
    }

    func computedSubjectProgress(reference: Date = Date()) -> Double {
        guard priority == .one else { return progress }
        if reference < start { return 0 }
        if reference >= end { return 100 }
        let total = end.timeIntervalSince(start)
        guard total > 0 else { return 100 }
        let elapsed = reference.timeIntervalSince(start)
        return min(100, max(0, (elapsed / total) * 100))
    }

    func computedSubjectStatus(reference: Date = Date()) -> Status {
        guard priority == .one else { return status }
        let prog = computedSubjectProgress(reference: reference)
        if prog <= 0 { return .notStarted }
        if prog >= 100 { return .completed }
        return .inProgress
    }

    func refreshSubjectDerived() {
        guard priority == .one else { return }
        let newProg = computedSubjectProgress()
        let newStatus = computedSubjectStatus()
        progress = newProg
        status = newStatus
    }
}

final class RootTasks: ObservableObject {
    @Published var tasks: [Task] = []
}

struct WBSView: View {
    @StateObject private var rootTasksHolder = RootTasks()
    @State private var showDetail: Task? = nil
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(rootTasksHolder.tasks) { task in
                        TaskRow(task: task, onTap: { tapped in showDetail = tapped })
                    }
                }
                .padding()
            }
            .navigationTitle("WBS")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: addSampleSubjectTask) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(item: $showDetail) { task in
                TaskDetailView(task: task) {
                    showDetail = nil
                }
            }
            .onReceive(timer) { _ in
                for subject in rootTasksHolder.tasks where subject.priority == .one {
                    subject.refreshSubjectDerived()
                }
            }
        }
    }

    private func addSampleSubjectTask() {
        let calendar = Calendar.current
        let now = Date()
        let yearComponent = calendar.component(.year, from: now)
        let startOfSchoolYear = calendar.date(from: DateComponents(year: yearComponent, month: 4, day: 1))!
        let endOfSchoolYear = calendar.date(from: DateComponents(year: yearComponent + 1, month: 3, day: 31))!

        let subject = Task(name: "数学", start: startOfSchoolYear, end: endOfSchoolYear, priority: .one)
        let assignment = Task(name: "単元1 課題", start: startOfSchoolYear, end: calendar.date(byAdding: .month, value: 3, to: startOfSchoolYear)!, priority: .two)
        let work1 = Task(name: "問題演習", start: startOfSchoolYear, end: calendar.date(byAdding: .day, value: 20, to: startOfSchoolYear)!, priority: .three)
        let work2 = Task(name: "確認テスト準備", start: calendar.date(byAdding: .day, value: 21, to: startOfSchoolYear)!, end: calendar.date(byAdding: .day, value: 40, to: startOfSchoolYear)!, priority: .three)
        assignment.children = [work1, work2]
        work1.parent = assignment
        work2.parent = assignment
        subject.children = [assignment]
        assignment.parent = subject
        rootTasksHolder.tasks.append(subject)
    }
}

struct TaskRow: View {
    @ObservedObject var task: Task
    let onTap: (Task) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                if !task.children.isEmpty {
                    disclosureButton
                } else {
                    Spacer().frame(width: 24)
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(task.name)
                            .font(.headline)
                        Spacer()
                        Text(task.priority.label)
                            .font(.caption2)
                            .padding(6)
                            .background(task.priority.color.opacity(0.8))
                            .cornerRadius(5)
                            .foregroundColor(.white)
                    }
                    HStack(spacing: 8) {
                        Text(dateRangeText)
                            .font(.caption2)
                        statusView
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    onTap(task)
                }
            }
            progressBar
            if task.isExpanded && !task.children.isEmpty {
                ForEach(task.children) { child in
                    TaskRow(task: child, onTap: onTap)
                        .padding(.leading, 16)
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.gray.opacity(0.25)))
    }

    private var disclosureButton: some View {
        Button(action: {
            withAnimation {
                task.isExpanded.toggle()
            }
        }) {
            Image(systemName: task.isExpanded ? "chevron.down" : "chevron.right")
                .foregroundColor(.gray)
                .frame(width: 24, height: 24)
        }
        .buttonStyle(.plain)
    }

    private var dateRangeText: String {
        let f = DateFormatter()
        f.dateFormat = "M/d"
        return "\(f.string(from: task.start)) - \(f.string(from: task.end))"
    }

    private var statusView: some View {
        HStack(spacing: 4) {
            Circle()
                .frame(width: 10, height: 10)
                .foregroundColor(colorForStatus)
            Text(displayedStatus)
                .font(.caption2)
        }
    }

    private var displayedStatus: String {
        if task.priority == .one {
            return task.computedSubjectStatus().rawValue
        } else {
            return task.status.rawValue
        }
    }

    private var colorForStatus: Color {
        let statusToUse: Status = task.priority == .one ? task.computedSubjectStatus() : task.status
        switch statusToUse {
        case .notStarted: return Color.gray
        case .inProgress: return Color.yellow
        case .completed: return Color.green
        }
    }

    private var progressBar: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let progressValue: Double = task.priority == .one ? task.computedSubjectProgress() : task.progress
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.1))
                    .frame(height: 14)
                RoundedRectangle(cornerRadius: 4)
                    .fill(task.priority.color)
                    .frame(width: max(1, CGFloat(progressValue / 100) * width), height: 14)
                    .overlay(
                        Text("\(Int(progressValue))%")
                            .font(.caption2)
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .offset(x: 4)
                    )
            }
        }
        .frame(height: 20)
    }
}

struct TaskDetailView: View {
    @ObservedObject var task: Task
    @State private var showingCreation = false
    var onDismiss: () -> Void

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("基本情報")) {
                    HStack {
                        Text("名前")
                        Spacer()
                        TextField("", text: $task.name)
                            .multilineTextAlignment(.trailing)
                    }
                    if task.priority != .one {
                        DatePicker("開始日", selection: $task.start, displayedComponents: .date)
                        DatePicker("終了日", selection: $task.end, displayedComponents: .date)
                    } else {
                        HStack {
                            Text("期間")
                            Spacer()
                            Text("\(shortDate(task.start)) 〜 \(shortDate(task.end))")
                                .font(.subheadline)
                        }
                    }
                }

                Section(header: Text("進捗 / ステータス")) {
                    HStack {
                        Text("進捗率")
                        Spacer()
                        Text("\(Int(displayedProgress))%")
                    }
                    HStack {
                        Text("ステータス")
                        Spacer()
                        Text(displayedStatus)
                    }
                    if task.priority != .one {
                        Picker("ステータス変更", selection: $task.status) {
                            ForEach(Status.allCases, id: \.self) { s in
                                Text(s.rawValue).tag(s)
                            }
                        }
                        HStack {
                            Text("進捗率調整")
                            Spacer()
                            Text("\(Int(task.progress))%")
                        }
                        Slider(value: $task.progress, in: 0...100, step: 1)
                    }
                }

                if let next = task.priority.nextLower() {
                    Button {
                        showingCreation = true
                    } label: {
                        Text("小タスクを作成")
                    }
                    .sheet(isPresented: $showingCreation) {
                        TaskCreationView(parent: task) {
                            showingCreation = false
                        }
                    }
                }

                if task.priority != .one {
                    Button(role: .destructive) {
                        confirmDelete()
                    } label: {
                        Text("タスクを削除")
                    }
                }
            }
            .navigationTitle(task.name)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") {
                        onDismiss()
                    }
                }
            }
        }
    }

    private var displayedProgress: Double {
        task.priority == .one ? task.computedSubjectProgress() : task.progress
    }

    private var displayedStatus: String {
        task.priority == .one ? task.computedSubjectStatus().rawValue : task.status.rawValue
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "M/d"
        return f.string(from: d)
    }

    private func confirmDelete() {
        if let parent = task.parent {
            parent.children.removeAll { $0.id == task.id }
            onDismiss()
        }
    }
}

struct TaskCreationView: View {
    @ObservedObject var parent: Task
    @State private var name: String = ""
    @State private var start: Date
    @State private var end: Date
    @Environment(\.dismiss) private var dismiss
    var onComplete: () -> Void

    init(parent: Task, onComplete: @escaping () -> Void) {
        self.parent = parent
        self.onComplete = onComplete
        _start = State(initialValue: parent.start)
        _end = State(initialValue: parent.end)
        switch parent.priority {
        case .one:
            _name = State(initialValue: "新しい課題")
        case .two:
            _name = State(initialValue: "新しい作業")
        default:
            _name = State(initialValue: "小タスク")
        }
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("タスク情報")) {
                    TextField("タスク名", text: $name)
                    DatePicker("開始日", selection: $start, displayedComponents: .date)
                    DatePicker("終了日", selection: $end, displayedComponents: .date)
                }
                Section {
                    Button("作成") {
                        guard let lower = parent.priority.nextLower() else { return }
                        let newTask = Task(name: name, start: start, end: end, priority: lower)
                        newTask.parent = parent
                        parent.children.append(newTask)
                        onComplete()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || start > end)
                    Button("キャンセル", role: .cancel) {
                        dismiss()
                    }
                }
            }
            .navigationTitle("小タスク作成")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct WBSView_Previews: PreviewProvider {
    static var previews: some View {
        WBSView()
    }
}
