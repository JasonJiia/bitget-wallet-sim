import SwiftUI

struct ProfileView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("模拟器") {
                    NavigationLink("演示数据控制台") {
                        DemoDataConsoleView()
                    }
                }

                Section("关于") {
                    LabeledContent("版本", value: "1.0 (1)")
                    LabeledContent("目标机型", value: "iPhone 13 Pro · 390×844pt")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
