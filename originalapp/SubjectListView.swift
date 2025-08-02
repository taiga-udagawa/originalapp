//
//  ContentView.swift
//  originalapp
//
//  Created by Tiger Udagawa on 2025/07/19.
//

import SwiftUI

struct Subject: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var classrooms: [String] = []
}

struct SubjectListView: View {
    @State private var subjects: [Subject] = []
    @State private var selection = Set<UUID>()
    @State private var subjectEditMode: EditMode = .inactive
    @State private var showingAddSubjectAlert = false
    @State private var newSubjectName = ""

    var body: some View {
        NavigationView {
            List(selection: $selection) {
                ForEach(subjects.indices, id: \.self) { index in
                    NavigationLink(destination: ClassroomListView(subject: $subjects[index])) {
                        HStack {
                            Text(subjects[index].name)
                            Spacer()
                            Text("教室")
                                .foregroundColor(.gray)
                        }
                    }
                    .tag(subjects[index].id)
                }
            }
            .navigationTitle("教科一覧")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarLeading) {
                    Button(action: toggleSubjectEditMode) {
                        Text(subjectEditMode == .active ? "完了" : "選択")
                    }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    if subjectEditMode == .active {
                        Button(action: deleteSelectedSubjects) {
                            Image(systemName: "trash")
                        }
                        .disabled(selection.isEmpty)
                    } else {
                        Button(action: { showingAddSubjectAlert = true }) {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .environment(\.editMode, $subjectEditMode)
            .alert("作成する教科名を入力してください", isPresented: $showingAddSubjectAlert) {
                TextField("教科名", text: $newSubjectName)
                Button("作成", action: addSubject)
                Button("キャンセル", role: .cancel) { newSubjectName = "" }
            }
        }
    }

    private func toggleSubjectEditMode() {
        withAnimation {
            subjectEditMode = (subjectEditMode == .active) ? .inactive : .active
            if subjectEditMode == .inactive {
                selection.removeAll()
            }
        }
    }

    private func deleteSelectedSubjects() {
        subjects.removeAll { selection.contains($0.id) }
        selection.removeAll()
    }

    private func addSubject() {
        if !newSubjectName.isEmpty {
            subjects.append(Subject(name: newSubjectName))
            newSubjectName = ""
        }
    }
}

struct ClassroomListView: View {
    @Binding var subject: Subject
    @State private var showingAddRoomAlert = false
    @State private var newRoomName = ""
    @State private var roomSelection = Set<String>()
    @State private var roomEditMode: EditMode = .inactive

    var body: some View {
        List(selection: $roomSelection) {
            if roomEditMode == .active {
                ForEach(subject.classrooms, id: \.self) { room in
                    Text(room)
                        .tag(room)
                }
            } else {
                ForEach(subject.classrooms, id: \.self) { room in
                    Text(room)
                        .tag(room)
                }
                .onDelete(perform: deleteRooms)
            }
        }
        .navigationTitle(subject.name + " 教室")
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button(action: toggleRoomEditMode) {
                    Text(roomEditMode == .active ? "完了" : "選択")
                }
                if roomEditMode == .active {
                    Button(action: deleteSelectedRooms) {
                        Image(systemName: "trash")
                    }
                    .disabled(roomSelection.isEmpty)
                } else {
                    Button(action: { showingAddRoomAlert = true }) {
                        Image(systemName: "plus")
                    }
                    .disabled(subject.classrooms.count >= 10)
                }
            }
        }
        .environment(\.editMode, $roomEditMode)
        .alert("実施される教室を入力してください", isPresented: $showingAddRoomAlert) {
            TextField("教室名", text: $newRoomName)
            Button("決定", action: addRoom)
            Button("キャンセル", role: .cancel) { newRoomName = "" }
        }
    }

    private func toggleRoomEditMode() {
        withAnimation {
            roomEditMode = (roomEditMode == .active) ? .inactive : .active
            if roomEditMode == .inactive {
                roomSelection.removeAll()
            }
        }
    }

    private func deleteSelectedRooms() {
        subject.classrooms.removeAll { roomSelection.contains($0) }
        roomSelection.removeAll()
    }

    private func deleteRooms(at offsets: IndexSet) {
        subject.classrooms.remove(atOffsets: offsets)
    }

    private func addRoom() {
        if !newRoomName.isEmpty && subject.classrooms.count < 10 {
            subject.classrooms.append(newRoomName)
            newRoomName = ""
        }
    }
}

struct SubjectListView_Previews: PreviewProvider {
    static var previews: some View {
        SubjectListView()
    }
}

