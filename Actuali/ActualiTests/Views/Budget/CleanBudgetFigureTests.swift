import SwiftUI
import Testing
@testable import Actuali

/// The number Clean leads with, in its header and in the title once scrolled.
@MainActor
struct CleanBudgetFigureTests {
    private let locale = Locale(identifier: "en")

    @Test func toBudgetIsPlainGrayAtZeroAndRedBelow() {
        let store = BudgetStore.previewInstance()
        let wasHidden = store.hideBalances
        defer { store.hideBalances = wasHidden }
        store.hideBalances = false
        func figure(_ toBudget: Int) -> CleanBudgetFigure {
            CleanBudgetFigure(BudgetMonth(month: "2026-08", categoryBudgets: [], toBudget: toBudget), store: store, locale: locale)
        }

        #expect(figure(100).title == "To Budget")
        #expect(figure(100).color(store) == .primary)
        #expect(figure(0).color(store) == .secondary)
        #expect(figure(-100).title == "Overbudgeted")
        #expect(figure(-100).color(store) == store.categoryStatusDotColor(for: .overspent))

        // Hide Balances gives nothing away (GH #913).
        store.hideBalances = true
        #expect(figure(0).color(store) == .primary)
        #expect(figure(-100).color(store) == .primary)
        #expect(figure(-100).title == "To Budget")
    }

    /// A tracking budget has no figure at all with the overview off, so the
    /// title mustn't keep one.
    @Test func overviewOffLeavesOnlyToBudget() {
        let store = BudgetStore.previewInstance()
        let wasShown = store.showCleanBudgetOverview
        defer { store.showCleanBudgetOverview = wasShown }
        let envelope = BudgetMonth(month: "2026-08", categoryBudgets: [], toBudget: 100)
        let tracking = BudgetMonth(month: "2026-08", categoryBudgets: [])

        store.showCleanBudgetOverview = true
        #expect(CleanBudgetFigure.isShown(for: envelope, store: store))
        #expect(CleanBudgetFigure.isShown(for: tracking, store: store))
        store.showCleanBudgetOverview = false
        #expect(CleanBudgetFigure.isShown(for: envelope, store: store))
        #expect(!CleanBudgetFigure.isShown(for: tracking, store: store))
    }

    /// Past months say what was kept, the rest what the budget will keep.
    @Test func trackingBudgetLeadsWithSavings() {
        let store = BudgetStore.previewInstance()
        let wasHidden = store.hideBalances
        defer { store.hideBalances = wasHidden }
        store.hideBalances = false
        func figure(month: String, received: Int) -> CleanBudgetFigure {
            let pay = IncomeCategory(month: month, categoryId: "pay", categoryName: "Pay", groupName: "Income", sortOrder: 0, budgeted: 7000, received: received)
            return CleanBudgetFigure(BudgetMonth(month: month, categoryBudgets: [], incomeCategories: [pay]), store: store, locale: locale)
        }

        #expect(figure(month: "2020-01", received: 5000).title == "Saved")
        #expect(figure(month: "2020-01", received: 5000).amount == 5000)
        #expect(figure(month: "2020-01", received: -5000).title == "Overspent")
        #expect(figure(month: "2999-01", received: 5000).title == "Projected savings")
        #expect(figure(month: "2999-01", received: 5000).amount == 7000)

        store.hideBalances = true
        #expect(figure(month: "2020-01", received: -5000).title == "Saved")
    }
}
