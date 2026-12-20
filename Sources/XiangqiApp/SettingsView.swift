import SwiftUI
import XiangqiGame

struct SettingsView: View {
    @Bindable var settings: AppSettings

    var body: some View {
        Form {
            Section("引擎") {
                Picker("最强档思考时间", selection: $settings.maxThinkTimeSeconds) {
                    ForEach([3, 5, 10, 20], id: \.self) { seconds in
                        Text("\(seconds) 秒").tag(seconds)
                    }
                }

                Stepper(
                    "引擎线程数：\(settings.threads)",
                    value: $settings.threads,
                    in: 1...8
                )

                Stepper(
                    "哈希大小：\(settings.hashMB) MB",
                    value: $settings.hashMB,
                    in: 64...2_048,
                    step: 64
                )
            }

            Section("声音") {
                Toggle("走子音效", isOn: $settings.soundEnabled)
                Toggle("语音提醒", isOn: $settings.voiceEnabled)
            }

            Section {
                Text("线程数与哈希改动将在下次启动 App 时生效。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding(20)
        .frame(width: 440, height: 360)
    }
}
