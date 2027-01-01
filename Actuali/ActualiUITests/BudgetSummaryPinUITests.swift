import XCTest

/// What's left to budget stays in view while the table scrolls (GH #155):
/// Compact pins its summary over the table, Clean lets it scroll away and puts
/// the amount under the month. Neither works with a navigation bar that resizes
/// with the scroll — a large title stretching on overscroll, or collapsing on
/// scroll-up — so assert the bar stays a fixed height (GH #253).
final class BudgetSummaryPinUITests: XCTestCase {
    @MainActor
    func testUncategorizedBarOffersGroceriesForWholeFoods() {
        let app = XCUIApplication()
        app.launchArguments = ["-loadDemoData", "-seedUncategorized", "-initialTab", "1", "-uncategorizedTapAction", "categoryPicker"]
        app.launch()

        let bar = app.descendants(matching: .any).matching(identifier: "budgetUncategorized").firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 15))
        bar.tap()
        let row = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS 'Suggested category: Groceries'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()

        let suggestion = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'categoryPicker.suggestion.'")).firstMatch
        XCTAssertTrue(suggestion.waitForExistence(timeout: 5))
        XCTAssertEqual(suggestion.label, "Groceries")
        suggestion.tap()
        XCTAssertTrue(app.staticTexts["All Categorized"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testBudgetNavigationBarDoesNotResizeWithScrolling() {
        let app = XCUIApplication()
        // Pin the style: "Details for Groceries" is the Clean row's exact
        // label; Compact appends the category's status to it.
        app.launchArguments = ["-loadDemoData", "-budgetDisplayStyle", "clean"]
        app.launch()

        app.tabBars.buttons["Budget"].tap()

        let groceries = app.buttons["Details for Groceries"].firstMatch
        XCTAssertTrue(groceries.waitForExistence(timeout: 10),
                      "demo data should show the Essentials categories")

        let navBar = app.navigationBars.firstMatch
        XCTAssertTrue(navBar.waitForExistence(timeout: 10),
                      "the Budget tab should have a navigation bar")
        let restingHeight = navBar.frame.height

        app.swipeUp()
        XCTAssertEqual(navBar.frame.height, restingHeight, accuracy: 1,
                       "a collapsing large title drags the pinned summary up with it")

        app.swipeDown()
        XCTAssertEqual(navBar.frame.height, restingHeight, accuracy: 1,
                       "pulling to refresh must not stretch the bar over the summary")
    }

    /// The header reads as one column: the amount, and what needs a look.
    @MainActor
    func testCleanSummaryAndNoticesShareALeftEdge() {
        let app = XCUIApplication()
        app.launchArguments = ["-loadDemoData", "-budgetDisplayStyle", "clean", "-showCleanBudgetOverview", "YES",
                               "-showBudgetedAmounts", "YES", "-seedUncategorized", "-initialTab", "1"]
        app.launch()

        let summary = app.buttons["budgetToBudgetAction"]
        XCTAssertTrue(summary.waitForExistence(timeout: 10))
        for part in ["To Budget", "spent", "budgeted"] {
            XCTAssertTrue(summary.label.contains(part), "the summary should say '\(part)', it says: \(summary.label)")
        }
        let notice = app.descendants(matching: .any).matching(identifier: "budgetUncategorized").firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 10))
        // The summary's text sits 4 pt inside its tap target.
        XCTAssertEqual(notice.frame.minX, summary.frame.minX + 4, accuracy: 1)
        XCTAssertLessThan(notice.frame.midX, app.windows.firstMatch.frame.midX)
        XCTAssertGreaterThanOrEqual(notice.frame.height, 43.999, "the notice needs a full-size tap target")
    }

    @MainActor
    func testToBudgetMovesIntoTheTitleWhileScrolled() {
        let app = XCUIApplication()
        app.launchArguments = ["-loadDemoData", "-budgetDisplayStyle", "clean", "-showCleanBudgetOverview", "YES",
                               "-collapsedBudgetGroups", "", "-initialTab", "1"]
        app.launch()

        let summary = app.buttons["budgetToBudgetAction"]
        XCTAssertTrue(summary.waitForExistence(timeout: 10))
        let title = app.buttons["budget.monthStepper"]
        func titleShowsAmount(_ shows: Bool) -> Bool {
            let holdsIt = NSPredicate(format: shows ? "value CONTAINS 'To Budget'" : "NOT value CONTAINS 'To Budget'")
            let change = XCTNSPredicateExpectation(predicate: holdsIt, object: title)
            return XCTWaiter().wait(for: [change], timeout: 5) == .completed
        }
        XCTAssertTrue(titleShowsAmount(false), "at the top the summary has the amount to itself")

        app.swipeUp()
        XCTAssertTrue(titleShowsAmount(true), "the title takes over once the summary is gone")
        XCTAssertFalse(summary.exists && summary.isHittable)

        for _ in 0..<4 where !(summary.exists && summary.isHittable) {
            app.swipeDown()
        }
        XCTAssertTrue(titleShowsAmount(false), "and hands it back at the top")
    }

    @MainActor
    func testMonthStepperStaysReachableAfterScrolling() {
        let app = XCUIApplication()
        app.launchArguments = ["-loadDemoData"]
        app.launch()

        app.tabBars.buttons["Budget"].tap()

        let monthStepper = app.buttons["budget.monthStepper"]
        XCTAssertTrue(monthStepper.waitForExistence(timeout: 10),
                      "the month picker lives in the pinned header")

        app.swipeUp()
        XCTAssertTrue(monthStepper.isHittable,
                      "the pinned header keeps the month picker tappable while scrolled")
    }

    @MainActor
    func testMonthStepperIsCenteredInTheHeader() {
        let app = XCUIApplication()
        app.launchArguments = ["-loadDemoData", "-budgetDisplayStyle", "clean", "-initialTab", "1"]
        app.launch()

        assertMonthStepperIsCentered(app)
    }

    @MainActor
    func testLocalizedMonthStepperStaysCenteredAtLargerTextSizes() {
        for language in ["de", "pt-BR"] {
            for size in ["UICTContentSizeCategoryL", "UICTContentSizeCategoryXXXL"] {
                let app = XCUIApplication()
                app.launchArguments = [
                    "-loadDemoData", "-budgetDisplayStyle", "clean", "-initialTab", "1",
                    "-AppleLanguages", "(\(language))", "-AppleLocale", language,
                    "-UIPreferredContentSizeCategoryName", size,
                ]
                app.launch()

                assertMonthStepperIsCentered(app)
                app.terminate()
            }
        }
    }

    @MainActor private func assertMonthStepperIsCentered(_ app: XCUIApplication) {
        let header = app.buttons["budget.monthStepper"]
        XCTAssertTrue(header.waitForExistence(timeout: 10))
        XCTAssertTrue(header.isHittable)
        XCTAssertEqual(header.frame.midX, app.windows.firstMatch.frame.midX, accuracy: 2)
        let navBar = app.navigationBars.firstMatch
        XCTAssertGreaterThanOrEqual(header.frame.minY, navBar.frame.minY - 1)
        XCTAssertLessThanOrEqual(header.frame.maxY, navBar.frame.maxY + 1)
        XCTAssertFalse(navBar.staticTexts["Budget"].exists)
        XCTAssertLessThanOrEqual(app.buttons["budget.switchBudget"].frame.maxX, header.frame.minX)
        // By position, as its label follows the language.
        XCTAssertTrue(navBar.buttons.allElementsBoundByIndex.contains { $0.frame.minX >= header.frame.maxX },
                      "the More menu sits in the corner, after the month")

        let restingFrame = header.frame
        app.swipeUp()
        // Clean adds the amount under the month, so it may grow, not move.
        XCTAssertTrue(header.isHittable)
        XCTAssertEqual(header.frame.midX, restingFrame.midX, accuracy: 2, "the month must stay centered while scrolling")
        XCTAssertGreaterThanOrEqual(header.frame.minY, navBar.frame.minY - 1)
        XCTAssertLessThanOrEqual(header.frame.maxY, navBar.frame.maxY + 1, "both lines must fit the bar")
        XCTAssertLessThanOrEqual(app.buttons["budget.switchBudget"].frame.maxX, header.frame.minX)
    }

    @MainActor
    func testTopBoxInsetsMatchBetweenBudgetAndAccounts() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-loadDemoData",
            "-budgetDisplayStyle", "clean",
            "-showCompactBudgetOverview", "YES",
            "-showCleanBudgetOverview", "YES",
            "-initialTab", "1",
        ]
        app.launch()

        app.tabBars.buttons["Budget"].tap()
        let budgetBox = app.descendants(matching: .any)
            .matching(identifier: "budget.topBox")
            .firstMatch
        XCTAssertTrue(budgetBox.waitForExistence(timeout: 10),
                      "the clean budget summary should be visible")
        let budgetNavBar = app.navigationBars.firstMatch
        XCTAssertTrue(budgetNavBar.exists)
        let budgetFrame = budgetBox.frame
        let budgetWindow = app.windows.firstMatch.frame
        let monthHeader = app.descendants(matching: .any)["budget.monthStepper"]
        XCTAssertTrue(monthHeader.exists)
        let budgetTopGap = budgetFrame.minY - budgetNavBar.frame.maxY
        let budgetLeadingInset = budgetFrame.minX - budgetWindow.minX
        let budgetTrailingInset = budgetWindow.maxX - budgetFrame.maxX

        app.tabBars.buttons["Accounts"].tap()
        let accountsBox = app.descendants(matching: .any)
            .matching(identifier: "accounts.topBox")
            .firstMatch
        XCTAssertTrue(accountsBox.waitForExistence(timeout: 10),
                      "the accounts summary should be visible")
        let accountsNavBar = app.navigationBars.firstMatch
        XCTAssertTrue(accountsNavBar.exists)
        let accountsFrame = accountsBox.frame
        let accountsWindow = app.windows.firstMatch.frame

        // Budget's is bare text, which sits a little lower than a card.
        XCTAssertEqual(accountsFrame.minY - accountsNavBar.frame.maxY + 8,
                       budgetTopGap, accuracy: 2,
                       "the summary should keep its toolbar gap")
        XCTAssertEqual(accountsFrame.minX - accountsWindow.minX,
                       budgetLeadingInset, accuracy: 2,
                       "the summaries should share a leading inset")
        XCTAssertEqual(accountsWindow.maxX - accountsFrame.maxX,
                       budgetTrailingInset, accuracy: 2,
                       "the summaries should share a trailing inset")
    }

    /// Uncategorized transactions are a line under Clean's summary, and leave
    /// with it. Demo data is fully categorized on-budget, so
    /// `-seedUncategorized` seeds the transaction that makes the line render.
    @MainActor
    func testUncategorizedNoticeSitsUnderTheSummary() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-loadDemoData",
            "-budgetDisplayStyle", "clean",
            "-seedUncategorized",
            "-showCleanBudgetOverview", "YES",
            // It isn't a filter, so it stays when those are off.
            "-showBudgetCheckInStrip", "NO",
            "-collapsedBudgetGroups", "",
        ]
        app.launch()

        app.tabBars.buttons["Budget"].tap()

        let notice = app.descendants(matching: .any)
            .matching(identifier: "budgetUncategorized").firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 10),
                      "the seeded uncategorized transaction should render the notice")
        let box = app.descendants(matching: .any)
            .matching(identifier: "budget.topBox").firstMatch
        XCTAssertTrue(box.waitForExistence(timeout: 10))

        XCTAssertGreaterThanOrEqual(notice.frame.minY, box.frame.maxY - 1)
        XCTAssertEqual(box.frame.minY - app.navigationBars.firstMatch.frame.maxY, 16, accuracy: 2,
                       "the summary must keep its gap below the bar")

        app.swipeUp()
        XCTAssertFalse(notice.exists && notice.isHittable, "the notice scrolls away with the summary")
    }

    /// With the filters on, as by default, the top surface depends on the
    /// style. Clean's is the summary, bare text 16 pt below the bar. Compact's
    /// is the status strip, whose 44 pt targets hold their own space around the
    /// chips, so it starts right under the bar.
    @MainActor
    func testTopSurfaceKeepsItsGutterWithFiltersOn() {
        for (style, gutter) in [("clean", 16.0), ("compact", 0.0)] {
            let app = XCUIApplication()
            app.launchArguments = [
                "-loadDemoData",
                "-budgetDisplayStyle", style,
                "-showCleanBudgetOverview", "YES",
                "-showBudgetCheckInStrip", "YES",
            ]
            app.launch()

            app.tabBars.buttons["Budget"].tap()

            let top = style == "clean"
                ? app.descendants(matching: .any).matching(identifier: "budget.topBox").firstMatch
                : app.buttons["budgetFilter-all"]
            XCTAssertTrue(top.waitForExistence(timeout: 10), "\(style) has no top surface")
            let navBar = app.navigationBars.firstMatch
            XCTAssertTrue(navBar.exists)
            XCTAssertEqual(top.frame.minY - navBar.frame.maxY, gutter, accuracy: 2,
                           "\(style) must keep its top gutter")
        }
    }
}
