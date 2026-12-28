import Foundation
import SwiftData

public enum SampleDataSeeder {
    @discardableResult
    public static func seedIfNeeded(context: ModelContext, now: Date = Date()) -> Bool {
        let descriptor = FetchDescriptor<Project>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0
        guard existingCount == 0 else { return false }

        let calendar = Calendar.current
        func daysFromNow(_ days: Int) -> Date {
            calendar.date(byAdding: .day, value: days, to: now) ?? now
        }

        // Project 1: Personal Website v2
        let website = Project(
            name: "Personal Website v2",
            colorHex: "#525866",
            iconName: "globe",
            sortOrder: 0,
            createdAt: daysFromNow(-12)
        )
        context.insert(website)

        let websiteTasks: [(String, String, KanbanColumn, TaskPriority, [String], Date?)] = [
            (
                "Write architecture case study",
                "Draft a concise walkthrough of the static build pipeline and image optimization.\n\n- Include before/after Lighthouse metrics\n- Add diagrams for the content pipeline",
                .backlog,
                .medium,
                ["writing", "content"],
                daysFromNow(5)
            ),
            (
                "Add RSS feed generator",
                "Generate `rss.xml` during the build step with full Markdown body support and valid RFC 822 dates.",
                .backlog,
                .low,
                ["backend", "rss"],
                daysFromNow(9)
            ),
            (
                "Optimize OpenGraph social cards",
                "Pre-render 1200x630 PNG cards for each post so links look crisp on X and Slack.",
                .backlog,
                .low,
                ["design", "seo"],
                nil
            ),
            (
                "Build interactive project timeline",
                "Horizontal scroll timeline with keyboard navigation and smooth spring transitions.\n\n**Acceptance criteria:**\n- Supports light & dark themes\n- Zero layout shift on load",
                .inProgress,
                .high,
                ["frontend", "ux"],
                daysFromNow(1)
            ),
            (
                "Refine dark mode typography scale",
                "Tighten heading tracking and raise muted body contrast to WCAG AA across all article templates.",
                .inProgress,
                .medium,
                ["design", "typography"],
                daysFromNow(0)
            ),
            (
                "Configure custom domain DNS records",
                "Waiting on registrar transfer lock to clear before switching CNAME and apex A records.",
                .blocked,
                .high,
                ["infra", "dns"],
                daysFromNow(-1)
            ),
            (
                "Set up static build pipeline",
                "Automated preview builds on push with sub-15s build times.",
                .done,
                .medium,
                ["infra"],
                daysFromNow(-4)
            ),
            (
                "Design hero layout & color tokens",
                "Established spacing scale, surface elevations, and accent palette for light and dark appearances.",
                .done,
                .high,
                ["design"],
                daysFromNow(-7)
            ),
        ]

        var columnCounters: [KanbanColumn: Int] = [:]
        for (idx, (title, notes, column, priority, tags, due)) in websiteTasks.enumerated() {
            let order = columnCounters[column, default: 0]
            columnCounters[column] = order + 1
            let item = TaskItem(
                title: title,
                notes: notes,
                column: column,
                priority: priority,
                tags: tags,
                dueDate: due,
                issueNumber: idx + 1,
                sortOrder: order,
                createdAt: daysFromNow(-6 + order),
                updatedAt: now,
                completedAt: column == .done ? daysFromNow(-2) : nil,
                project: website
            )
            website.tasks.append(item)
            context.insert(item)
        }

        // Project 2: macOS Focus Utility
        let utility = Project(
            name: "macOS Focus Utility",
            colorHex: "#566C85",
            iconName: "sparkles",
            sortOrder: 1,
            createdAt: daysFromNow(-5)
        )
        context.insert(utility)

        let utilityTasks: [(String, String, KanbanColumn, TaskPriority, [String], Date?)] = [
            (
                "Global shortcut recorder",
                "Allow binding a custom `Cmd+Shift+...` shortcut to toggle focus sessions from any app.",
                .backlog,
                .medium,
                ["swiftui", "shortcuts"],
                daysFromNow(6)
            ),
            (
                "Export weekly focus summary",
                "Generate a Markdown summary of completed sessions grouped by tag.",
                .backlog,
                .low,
                ["export"],
                nil
            ),
            (
                "Menu-bar countdown indicator",
                "Show remaining minutes with tabular digits right next to the menu-bar icon.",
                .inProgress,
                .high,
                ["swiftui", "menubar"],
                daysFromNow(2)
            ),
            (
                "Scaffold SwiftData persistence layer",
                "Local on-disk store with zero external dependencies and < 40 MB memory footprint.",
                .done,
                .high,
                ["swiftdata"],
                daysFromNow(-2)
            ),
        ]

        columnCounters = [:]
        for (idx, (title, notes, column, priority, tags, due)) in utilityTasks.enumerated() {
            let order = columnCounters[column, default: 0]
            columnCounters[column] = order + 1
            let item = TaskItem(
                title: title,
                notes: notes,
                column: column,
                priority: priority,
                tags: tags,
                dueDate: due,
                issueNumber: idx + 1,
                sortOrder: order,
                createdAt: daysFromNow(-4 + order),
                updatedAt: now,
                completedAt: column == .done ? daysFromNow(-1) : nil,
                project: utility
            )
            utility.tasks.append(item)
            context.insert(item)
        }

        try? context.save()
        return true
    }
}
