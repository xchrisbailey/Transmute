import SwiftUI
import TransmuteCore
import TransmuteLogUI
import TransmuteUI

enum SidebarSection: String, CaseIterable, Identifiable {
    case today, plan, log, progress

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .today: LogCopy.today
        case .plan: LogCopy.plan
        case .log: HistoryCopy.title
        case .progress: MacCopy.progress
        }
    }

    var symbol: String {
        switch self {
        case .today: "flame"
        case .plan: "calendar"
        case .log: "list.bullet.rectangle"
        case .progress: "chart.line.uptrend.xyaxis"
        }
    }

    var shortcut: KeyEquivalent {
        switch self {
        case .today: "1"
        case .plan: "2"
        case .log: "3"
        case .progress: "4"
        }
    }
}

struct SidebarView: View {
    @Binding var section: SidebarSection
    let profile: Profile
    /// Weeks in the current streak. `nil` hides the line.
    let streakWeeks: Int?
    let onProfile: () -> Void

    /// A list selection can be empty; the window always shows a section.
    private var selection: Binding<SidebarSection?> {
        Binding {
            section
        } set: {
            section = $0 ?? section
        }
    }

    var body: some View {
        List(selection: selection) {
            ForEach(SidebarSection.allCases) { section in
                Label {
                    Text(section.title)
                } icon: {
                    Image(systemName: section.symbol)
                }
                .tag(section)
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: Space.s3) {
                if let streakWeeks {
                    Label {
                        Text(Copy.streak(weeks: streakWeeks))
                    } icon: {
                        Image(systemName: "flame.fill")
                    }
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.accentText)
                }
                Divider()
                ProfileFooter(profile: profile, action: onProfile)
            }
            .padding(.horizontal, Space.s3)
            .padding(.bottom, Space.s3)
        }
    }
}

private struct ProfileFooter: View {
    let profile: Profile
    let action: () -> Void

    private var accountName: String {
        let name = NSFullUserName()
        return name.isEmpty ? String(localized: ProfileCopy.profile) : name
    }

    private var detail: String {
        let units = Units(profile)
        let days = String(localized: MacCopy.daysPerWeek(profile.schedule.daysPerWeek))
        guard let kg = profile.latestBodyweightKg else { return days }
        return "\(units.formatWeight(kg: kg)) · \(days)"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s2) {
                Image(systemName: "person.crop.circle")
                    .bedrockType(.title2)
                    .foregroundStyle(Colors.textMuted)
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text(verbatim: accountName)
                        .bedrockType(.callout)
                        .foregroundStyle(Colors.text)
                    Text(verbatim: detail)
                        .bedrockType(.caption)
                        .foregroundStyle(Colors.textMuted)
                }
                Spacer(minLength: 0)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text(ProfileCopy.profile))
    }
}
