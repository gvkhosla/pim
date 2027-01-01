import XCTest

/// Walks the app against `test/demo.ts`. The link comes from `TEST_RUNNER_ROAM_LINK`; without one it is skipped.
final class RoamUITests: XCTestCase {
    @MainActor
    func testSignsIn() throws {
        let app = try launch(signedIn: false)
        let field = app.textFields["Sign-in link"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("https://example.com/\n")
        XCTAssertTrue(app.staticTexts["That isn’t a Pi sign-in link."].waitForExistence(timeout: 5))
    }

    @MainActor
    func testRunsManySessions() throws {
        let app = try launch(signedIn: true)

        // Home: the question first, answered in place.
        XCTAssertTrue(app.staticTexts["Which hotel should I hold?"].waitForExistence(timeout: 20))
        shot("1-home")
        app.buttons["Pension Nossek, 95 €"].tap()
        XCTAssertTrue(app.staticTexts["Which hotel should I hold?"].waitForNonExistence(timeout: 10))

        // A session at work, its subagents, and one of them.
        app.staticTexts["Compare three shop systems"].firstMatch.tap()
        let bar = app.buttons.matching(NSPredicate(format: "label CONTAINS '3 agents'")).firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 15))
        shot("2-swarm")
        bar.tap()
        XCTAssertTrue(app.staticTexts["Reviews"].waitForExistence(timeout: 5))
        shot("3-agents")
        app.staticTexts["Reviews"].tap()
        XCTAssertTrue(app.navigationBars["Reviews"].waitForExistence(timeout: 5))
        XCTAssertTrue(field(app, "Message Reviews").waitForExistence(timeout: 10))
        back(app)
        XCTAssertTrue(app.buttons["Stop"].waitForExistence(timeout: 10))
        app.buttons["Stop"].tap()
        XCTAssertTrue(app.buttons["Stop"].waitForNonExistence(timeout: 15))
        back(app)

        // The chief: made in every space, then what is asked goes to it.
        app.swipeUp()
        let setUp = app.staticTexts["Set up a chief"]
        XCTAssertTrue(setUp.waitForExistence(timeout: 5))
        setUp.tap()
        XCTAssertTrue(app.buttons["Create"].waitForExistence(timeout: 5))
        shot("4-chief")
        app.buttons["Create"].tap()
        XCTAssertTrue(app.staticTexts["Hands out work and keeps track"].waitForExistence(timeout: 20))
        shot("5-home-spaces")
        let ask = field(app, "Ask your chief")
        XCTAssertTrue(ask.waitForExistence(timeout: 5))
        ask.tap()
        ask.typeText("Get the beds ready for spring")
        shot("6-ready")
        app.buttons["Send"].tap()
        allowNotifications()
        XCTAssertTrue(app.navigationBars["Chief"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Order of work"].waitForExistence(timeout: 20))
        shot("7-chief-chat")
        back(app)

        // A space: its session, goal and document, and a new session on a model picked for it.
        let garden = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Garden, '")).firstMatch
        XCTAssertTrue(garden.waitForExistence(timeout: 5))
        garden.tap()
        XCTAssertTrue(app.staticTexts["What grows where"].waitForExistence(timeout: 5))
        shot("8-space")
        app.buttons["Model"].firstMatch.tap()
        XCTAssertTrue(app.buttons["faux-thinking"].firstMatch.waitForExistence(timeout: 10))
        app.buttons["faux-thinking"].firstMatch.tap()
        app.buttons["Done"].tap()
        let inGarden = field(app, "Ask Pi in Garden")
        inGarden.tap()
        inGarden.typeText("Draw the path")
        app.buttons["Send"].tap()
        XCTAssertTrue(app.navigationBars["Draw the path"].waitForExistence(timeout: 20))
        let runsOn = app.buttons.matching(NSPredicate(format: "label == 'Model' AND value == 'faux-thinking'")).firstMatch
        XCTAssertTrue(runsOn.waitForExistence(timeout: 10))
    }

    @MainActor
    func testManagesSessionsAndGoals() throws {
        let app = try launch(signedIn: true)
        app.tabBars.buttons["Goals"].tap()
        XCTAssertTrue(app.staticTexts["Raised beds"].firstMatch.waitForExistence(timeout: 20))
        app.staticTexts["Raised beds"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["1 of 4 done"].waitForExistence(timeout: 10))
        app.buttons["Order the timber"].tap()
        XCTAssertTrue(app.staticTexts["2 of 4 done"].waitForExistence(timeout: 10))
        shot("9-goal")
        app.buttons["Order the timber"].tap()
        XCTAssertTrue(app.staticTexts["1 of 4 done"].waitForExistence(timeout: 10))
        back(app)

        app.tabBars.buttons["All"].tap()
        let seeds = app.staticTexts["Order seeds for spring"]
        XCTAssertTrue(seeds.waitForExistence(timeout: 5))
        seeds.tap()
        app.buttons["Session"].tap()
        app.buttons["Rename"].tap()
        let name = app.alerts.textFields.firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.typeText(" and summer")
        app.alerts.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["Order seeds for spring and summer"].waitForExistence(timeout: 25))
        back(app)

        // Two at once: written to, then archived, then restored.
        app.buttons["Select"].tap()
        app.staticTexts["Order seeds for spring and summer"].tap()
        app.staticTexts["Write the launch note"].tap()
        XCTAssertTrue(app.navigationBars["2 selected"].waitForExistence(timeout: 5))
        shot("10-select")
        app.buttons["Message"].tap()
        let all = field(app, "Message 2 sessions")
        XCTAssertTrue(all.waitForExistence(timeout: 5))
        all.tap()
        all.typeText("Where do you stand?")
        app.buttons["Send"].tap()
        XCTAssertTrue(app.buttons["Select"].waitForExistence(timeout: 15))
        app.staticTexts["Write the launch note"].tap()
        XCTAssertTrue(app.staticTexts["Where do you stand?"].waitForExistence(timeout: 15))
        back(app)
        app.buttons["Select"].tap()
        app.staticTexts["Order seeds for spring and summer"].tap()
        app.buttons["Archive"].tap()
        XCTAssertTrue(app.staticTexts["Order seeds for spring and summer"].waitForNonExistence(timeout: 15))
        app.buttons["Archived"].tap()
        XCTAssertTrue(app.buttons["Restore"].waitForExistence(timeout: 10))
        app.buttons["Restore"].tap()
        XCTAssertTrue(app.staticTexts["Nothing archived"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testLooksInsideAndBeyond() throws {
        let app = try launch(signedIn: true)
        app.tabBars.buttons["All"].tap()
        let beds = app.staticTexts["Plan the raised beds"]
        XCTAssertTrue(beds.waitForExistence(timeout: 20))
        beds.tap()

        // The ```mermaid block of the answer is drawn as a diagram, and read out as its kind and its words.
        let diagram = app.descendants(matching: .any).matching(identifier: "mermaid-diagram").firstMatch
        XCTAssertTrue(diagram.waitForExistence(timeout: 20))
        XCTAssertTrue(diagram.label.contains("Flowchart"))
        XCTAssertTrue(((diagram.value as? String) ?? "").contains("Dig the edges"))

        // The steps: a line for all, each on its own, one whole.
        let steps = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Ran 2 commands'")).firstMatch
        XCTAssertTrue(steps.waitForExistence(timeout: 15))
        steps.tap()
        let echo = app.buttons.matching(NSPredicate(format: "label CONTAINS 'three beds'")).firstMatch
        XCTAssertTrue(echo.waitForExistence(timeout: 5))
        shot("11-steps")
        echo.tap()
        XCTAssertTrue(app.staticTexts["Input"].waitForExistence(timeout: 10))
        shot("12-step")
        app.buttons["Close"].tap()

        // Where it works, and Pi Roam's own page, signed in.
        app.buttons["Session"].tap()
        app.buttons["Works on"].tap()
        XCTAssertTrue(app.navigationBars["Works on"].waitForExistence(timeout: 5))
        shot("13-works-on")
        app.buttons["Cancel"].tap()
        if #available(iOS 26.2, *) {
            app.buttons["Session"].tap()
            app.buttons["Open in Pi Roam"].tap()
            XCTAssertTrue(app.webViews.staticTexts["Order of work"].firstMatch.waitForExistence(timeout: 40))
            shot("14-page")
            app.buttons["Done"].tap()
        }
        back(app)

        app.tabBars.buttons["Home"].tap()
        app.buttons["Account"].tap()
        app.buttons["Machines"].tap()
        XCTAssertTrue(app.buttons["Server over SSH"].waitForExistence(timeout: 10))
        shot("15-machines")
        app.buttons["Server over SSH"].tap()
        let address = field(app, "203.0.113.7 or box.example.com")
        address.tap()
        address.typeText("127.0.0.1")
        field(app, "22").tap()
        field(app, "22").typeText("9")
        app.buttons["Check"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'reached over SSH'")).firstMatch.waitForExistence(timeout: 20))
        shot("16-server")
    }

    /// The app, signed in with the link or out. A link works once: the sign-in stays for the tests after.
    @MainActor
    private func launch(signedIn: Bool) throws -> XCUIApplication {
        continueAfterFailure = false
        guard let link = ProcessInfo.processInfo.environment["ROAM_LINK"] else { throw XCTSkip("no ROAM_LINK") }
        let app = XCUIApplication()
        app.launchEnvironment["ROAM_LINK"] = signedIn ? link : nil
        app.launchEnvironment["ROAM_SIGNED_OUT"] = signedIn ? nil : "1"
        app.launch()
        return app
    }

    @MainActor
    private func field(_ app: XCUIApplication, _ prompt: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "placeholderValue == %@", prompt)).firstMatch
    }

    @MainActor
    private func back(_ app: XCUIApplication) { app.navigationBars.buttons.firstMatch.tap() }

    /// The system's question, asked once after the first message.
    @MainActor
    private func allowNotifications() {
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
    }

    @MainActor
    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 1)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
