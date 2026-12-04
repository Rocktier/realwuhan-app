import SwiftUI

/// Shown once on first launch. The three things that actually block a foreign
/// traveller in the first hour: a payment app that accepts a foreign card, a
/// data plan that works, and knowing the guide itself needs no network.
struct OnboardingChecklistView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("hasSeenArrivalChecklist") private var hasSeenChecklist = false

    private struct Item: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let detail: String
    }

    private let items: [Item] = [
        Item(
            icon: "creditcard",
            title: "Link a foreign card",
            detail: "Alipay and WeChat Pay accept Visa and Mastercard. Set this up before you fly."
        ),
        Item(
            icon: "antenna.radiowaves.left.and.right",
            title: "Sort out data",
            detail: "A travel eSIM or a local SIM at the airport. Google services need a VPN here."
        ),
        Item(
            icon: "arrow.down.circle",
            title: "Nothing to download",
            detail: "Every story, place and the offline map ship inside this app. Test it in airplane mode."
        ),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignSystem.Space.md) {
                    Text("Before you land")
                        .font(DesignSystem.Typeface.title)
                        .foregroundStyle(DesignSystem.textPrimary)
                    Text("Three minutes now saves an hour at the airport.")
                        .font(DesignSystem.Typeface.body)
                        .foregroundStyle(DesignSystem.textSecondary)

                    ForEach(items) { item in
                        HStack(alignment: .top, spacing: DesignSystem.Space.sm) {
                            Image(systemName: item.icon)
                                .font(.body.weight(.medium))
                                .foregroundStyle(DesignSystem.accent)
                                .frame(width: 38, height: 38)
                                .background(Circle().fill(DesignSystem.accentLight))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title)
                                    .font(DesignSystem.Typeface.subheadline.weight(.semibold))
                                    .foregroundStyle(DesignSystem.textPrimary)
                                Text(item.detail)
                                    .font(DesignSystem.Typeface.caption)
                                    .foregroundStyle(DesignSystem.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(DesignSystem.Space.md)
                        .nothingCard(cornerRadius: DesignSystem.Radius.md)
                    }

                    Button {
                        hasSeenChecklist = true
                        dismiss()
                    } label: {
                        Text("Start exploring")
                            .font(DesignSystem.Typeface.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                                    .fill(DesignSystem.accent)
                            )
                            .foregroundStyle(DesignSystem.textOnAccent)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, DesignSystem.Space.sm)
                }
                .padding(DesignSystem.Space.lg)
            }
            .modernListBackground()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Skip") {
                        hasSeenChecklist = true
                        dismiss()
                    }
                }
            }
        }
    }
}
