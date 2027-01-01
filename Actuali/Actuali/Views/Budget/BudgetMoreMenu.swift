import SwiftUI

/// The items of the Budget tab's More menu, most used first. Presentations
/// belong to `BudgetView`: one attached in here would go with the menu when it
/// closes.
struct BudgetMoreMenu: View {
    @EnvironmentObject private var budgetStore: BudgetStore
    @Environment(\.locale) private var locale

    @Binding var filter: BudgetCategoryFilter
    let canAddCategory: Bool
    let monthNote: EntityNote
    let perform: (BudgetMenuAction) -> Void

    var body: some View {
        if let budget = budgetStore.currentBudgetMonth {
            Section {
                Button("New Category", systemImage: "tag") { perform(.newCategory) }
                    .disabled(!canAddCategory)
                Button("New Group", systemImage: "folder.badge.plus") { perform(.newGroup) }
                Button("Reorder", systemImage: "arrow.up.arrow.down") { perform(.reorder) }
            }

            Section {
                if monthNote.supported {
                    Button {
                        perform(.editMonthNote)
                    } label: {
                        Label("Month Note", systemImage: "note.text")
                        if !monthNote.isEmpty {
                            Text(monthNote.text)
                        }
                    }
                }
                Button("Copy Last Month's Budget", systemImage: "doc.on.doc") { perform(.copyLastMonth) }
                Button("Set Budgets to Zero", systemImage: "0.circle") { perform(.setToZero) }
                BudgetTemplatesMenu(offersCleanup: !budget.isTrackingBudget, perform: perform)
            }
        }

        Section {
            // Compact has these as chips; Clean's header only points out what
            // needs a look.
            if let budget = budgetStore.currentBudgetMonth,
               budgetStore.budgetDisplayStyle == .clean, budgetStore.showBudgetCheckInStrip {
                Picker("Filter", systemImage: "line.3.horizontal.decrease", selection: $filter) {
                    ForEach(BudgetCategoryFilter.allCases) { filter in
                        Text(filter.title(
                            count: budget.categoryBudgets.count(where: filter.includes),
                            isTrackingBudget: budget.isTrackingBudget,
                            locale: locale
                        ))
                    }
                }
                .pickerStyle(.menu)
            }
            BudgetViewMenu(perform: perform)
        }
    }
}

#Preview {
    NavigationStack {
        Text("Budget")
            .toolbar {
                MoreToolbarMenu {
                    BudgetMoreMenu(filter: .constant(.all), canAddCategory: true, monthNote: .unsupported, perform: { _ in })
                }
            }
    }
    .environmentObject(BudgetStore.previewInstance())
}
