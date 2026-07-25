import SwiftUI

enum LegalDocument: String, Identifiable {
    case privacy
    case terms
    case support

    var id: String { rawValue }

    var title: String {
        switch self {
        case .privacy: return AppText.text(.privacyPolicy)
        case .terms: return AppText.text(.termsOfUse)
        case .support: return AppText.text(.support)
        }
    }

    var content: String {
        switch self {
        case .privacy: return AppText.text(.privacyPolicyContent)
        case .terms: return AppText.text(.termsOfUseContent)
        case .support: return AppText.text(.supportContent)
        }
    }
}

struct LegalDocumentView: View {
    @Environment(\.dismiss) private var dismiss
    let document: LegalDocument

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(document.title)
                    .font(.title2.bold())
                Spacer()
                Button(AppText.text(.done)) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(24)

            Divider()

            ScrollView {
                Text(document.content)
                    .font(.system(size: 15))
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .frame(maxWidth: 620, alignment: .leading)
                    .padding(32)
            }
        }
    }
}
