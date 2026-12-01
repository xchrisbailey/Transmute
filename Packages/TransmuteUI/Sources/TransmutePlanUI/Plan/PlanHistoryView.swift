import SwiftData
import SwiftUI
import TransmuteCore
import TransmuteIntelligence
import TransmuteUI

struct PlanHistoryView: View {
    let profile: Profile
    let service: any IntelligenceService
    let device: String

    @Environment(\.modelContext) private var context
    @Query(sort: \Plan.createdAt, order: .reverse) private var plans: [Plan]

    var body: some View {
        BrandList {
            Section {
                NavigationLink {
                    BrewPlanView(profile: profile, service: service, device: device)
                } label: {
                    Label {
                        Text(PlanCopy.newPlan)
                            .bedrockType(.body)
                    } icon: {
                        Image(systemName: "sparkles")
                    }
                }
            }
            Section {
                ForEach(plans) { plan in
                    HStack {
                        VStack(alignment: .leading, spacing: Space.s1) {
                            Text(verbatim: plan.name)
                                .bedrockType(.title3)
                                .foregroundStyle(Colors.text)
                            Text(plan.createdAt, format: .dateTime.day().month().year())
                                .bedrockType(.caption)
                                .foregroundStyle(Colors.textMuted)
                        }
                        Spacer()
                        if plan.isActive {
                            Badge(text: PlanCopy.active, kind: .primary)
                        } else {
                            Button {
                                try? PlanEditor.activate(plan, in: context)
                            } label: {
                                Text(PlanCopy.makeActive)
                                    .bedrockType(.body)
                                    .foregroundStyle(Colors.primaryText)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text(PlanCopy.earlierPlans)
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
        }
        .navigationTitle(Text(PlanCopy.plans))
    }
}
