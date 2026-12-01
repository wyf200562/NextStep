import SwiftUI

struct JobSourceCard: View {
    let job: JobPosting
    let remotiveSampleCount: Int

    private var remotiveSampleText: String {
        remotiveSampleCount > 0
            ? "数据来源 Remotive · 本机 \(remotiveSampleCount) 条样本之一"
            : "数据来源 Remotive · 本机样本之一"
    }

    var body: some View {
        DetailCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("来源")
                    .font(.headline)

                switch job.intakeMethod {
                case .remotive:
                    Text(remotiveSampleText)
                        .font(.subheadline)
                    Text("本机样本不代表 Remotive 全量岗位。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                case .manual:
                    Text("手动导入")
                        .font(.subheadline)
                    Text("这条岗位由你粘贴 JD 导入，仅保存在本机。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                case .url:
                    Text("链接导入")
                        .font(.subheadline)
                }

                if let jobURL = job.jobURL {
                    Link(destination: jobURL) {
                        Label("打开原岗位", systemImage: "arrow.up.right.square")
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
        }
    }
}

