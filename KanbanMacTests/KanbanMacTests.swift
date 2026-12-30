import Foundation
import SwiftData
import XCTest
#if os(macOS)
@testable import KanbanMac
#else
@testable import KanbanIOS
#endif

@MainActor
final class KanbanMacTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUpWithError() throws {
        let schema = Schema([Project.self, TaskItem.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: [config])
        context = container.mainContext
    }

    override func tearDownWithError() throws {
        context = nil
        container = nil
    }

    func testCreateProjectAndTasksOrderingAndTagNormalization() throws {
        let project = BoardService.createProject(
            name: "  Personal App  ",
            colorHex: "#6366F1",
            iconName: "sparkles",
            existingProjects: [],
            context: context
        )
        XCTAssertEqual(project.name, "Personal App")
        XCTAssertEqual(project.sortOrder, 0)

        let t1 = BoardService.createTask(
            in: project,
            title: "First task",
            column: .backlog,
            priority: .low,
            tags: ["#SwiftUI", "swiftui", "  macOS ", ""],
            context: context
        )
        let t2 = BoardService.createTask(
            in: project,
            title: "Second task",
            column: .backlog,
            priority: .high,
            context: context
        )

        XCTAssertEqual(t1.tags, ["swiftui", "macos"])
        XCTAssertEqual(t1.issueKey, "PA-1")
        XCTAssertEqual(t2.issueKey, "PA-2")
        let ordered = BoardService.orderedTasks(in: project, column: .backlog)
        XCTAssertEqual(ordered.map(\.id), [t1.id, t2.id])
        XCTAssertEqual(ordered.map(\.sortOrder), [0, 1])
    }

    func testMoveTaskWithinColumnReordersCleanly() throws {
        let project = Project(name: "Board")
        context.insert(project)

        let t0 = BoardService.createTask(in: project, title: "A", column: .backlog, context: context)
        _ = BoardService.createTask(in: project, title: "B", column: .backlog, context: context)
        let t2 = BoardService.createTask(in: project, title: "C", column: .backlog, context: context)

        BoardService.moveTask(t2, to: .backlog, before: t0.id, in: project)

        let ordered = BoardService.orderedTasks(in: project, column: .backlog)
        XCTAssertEqual(ordered.map(\.title), ["C", "A", "B"])
        XCTAssertEqual(ordered.map(\.sortOrder), [0, 1, 2])
    }

    func testMoveTaskAcrossColumnsUpdatesCompletionAndReindexesBoth() throws {
        let project = Project(name: "Board")
        context.insert(project)

        let t0 = BoardService.createTask(in: project, title: "A", column: .backlog, context: context)
        let t1 = BoardService.createTask(in: project, title: "B", column: .backlog, context: context)
        let doneExisting = BoardService.createTask(in: project, title: "Done 1", column: .done, context: context)

        XCTAssertNil(t0.completedAt)
        BoardService.moveTask(t0, to: .done, before: doneExisting.id, in: project)

        XCTAssertEqual(t0.column, .done)
        XCTAssertNotNil(t0.completedAt)

        let backlog = BoardService.orderedTasks(in: project, column: .backlog)
        XCTAssertEqual(backlog.map(\.id), [t1.id])
        XCTAssertEqual(backlog.map(\.sortOrder), [0])

        let done = BoardService.orderedTasks(in: project, column: .done)
        XCTAssertEqual(done.map(\.id), [t0.id, doneExisting.id])
        XCTAssertEqual(done.map(\.sortOrder), [0, 1])

        // Moving back out of Done clears completedAt
        BoardService.moveTask(t0, to: .inProgress, in: project)
        XCTAssertEqual(t0.column, .inProgress)
        XCTAssertNil(t0.completedAt)
    }

    func testFilteringByTextPriorityAndTagExcludesArchived() throws {
        let project = Project(name: "Filter Board")
        context.insert(project)

        let t1 = BoardService.createTask(
            in: project,
            title: "Build drag and drop",
            notes: "Use SwiftUI Transferable",
            column: .inProgress,
            priority: .high,
            tags: ["swiftui", "ux"],
            context: context
        )
        let t2 = BoardService.createTask(
            in: project,
            title: "Write README",
            notes: "Document keyboard shortcuts",
            column: .inProgress,
            priority: .low,
            tags: ["docs"],
            context: context
        )
        let archived = BoardService.createTask(
            in: project,
            title: "Old SwiftUI task",
            column: .inProgress,
            priority: .high,
            tags: ["swiftui"],
            context: context
        )
        archived.isArchived = true

        // Search by notes
        let byNotes = BoardService.filteredTasks(
            in: project,
            column: .inProgress,
            filter: TaskFilter(searchText: "shortcuts")
        )
        XCTAssertEqual(byNotes.map(\.id), [t2.id])

        // Filter by priority + tag
        let byPriorityAndTag = BoardService.filteredTasks(
            in: project,
            column: .inProgress,
            filter: TaskFilter(priority: .high, tag: "swiftui")
        )
        XCTAssertEqual(byPriorityAndTag.map(\.id), [t1.id])

        // Available tags ignores archived tasks
        XCTAssertEqual(BoardService.allTags(in: project), ["docs", "swiftui", "ux"])

        // Exact issue-key search: FB-1 matches FB-1 and does not match FB-10
        let t10 = TaskItem(title: "Tenth task", column: .inProgress, issueNumber: 10, project: project)
        project.tasks.append(t10)
        context.insert(t10)

        let byExactKey = BoardService.filteredTasks(
            in: project,
            column: .inProgress,
            filter: TaskFilter(searchText: "FB-1")
        )
        XCTAssertEqual(byExactKey.map(\.id), [t1.id])
    }

    func testArchiveDoneAndRestore() throws {
        let project = Project(name: "Cleanup")
        context.insert(project)

        _ = BoardService.createTask(in: project, title: "Open", column: .backlog, context: context)
        let d1 = BoardService.createTask(in: project, title: "Finished 1", column: .done, context: context)
        let d2 = BoardService.createTask(in: project, title: "Finished 2", column: .done, context: context)

        let archivedCount = BoardService.archiveDoneTasks(in: project)
        XCTAssertEqual(archivedCount, 2)
        XCTAssertEqual(BoardService.orderedTasks(in: project, column: .done).count, 0)
        XCTAssertEqual(project.archivedTasks.count, 2)

        BoardService.restoreTask(d1, to: .backlog, in: project)
        XCTAssertFalse(d1.isArchived)
        XCTAssertEqual(d1.column, .backlog)
        XCTAssertNil(d1.completedAt)
        XCTAssertEqual(project.archivedTasks.map(\.id), [d2.id])
    }

    func testDueDateStatusClassification() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let ref = calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12))!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: ref)!
        let today = calendar.date(byAdding: .hour, value: 3, to: ref)!
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: ref)!

        let overdueTask = TaskItem(title: "Late", column: .inProgress, dueDate: yesterday)
        let todayTask = TaskItem(title: "Today", column: .backlog, dueDate: today)
        let upcomingTask = TaskItem(title: "Soon", column: .backlog, dueDate: tomorrow)
        let doneOverdueTask = TaskItem(title: "Done", column: .done, dueDate: yesterday)
        let noDateTask = TaskItem(title: "No date", column: .backlog, dueDate: nil)

        XCTAssertEqual(overdueTask.dueDateStatus(referenceDate: ref, calendar: calendar), .overdue)
        XCTAssertEqual(todayTask.dueDateStatus(referenceDate: ref, calendar: calendar), .today)
        XCTAssertEqual(upcomingTask.dueDateStatus(referenceDate: ref, calendar: calendar), .upcoming)
        XCTAssertEqual(doneOverdueTask.dueDateStatus(referenceDate: ref, calendar: calendar), .upcoming)
        XCTAssertEqual(noDateTask.dueDateStatus(referenceDate: ref, calendar: calendar), .none)
    }

    func testExportJSONRoundTrip() throws {
        let project = Project(name: "Export Test", colorHex: "#10B981", iconName: "bolt")
        context.insert(project)

        _ = BoardService.createTask(
            in: project,
            title: "Ship v1",
            notes: "**Ready** for release",
            column: .inProgress,
            priority: .high,
            tags: ["release", "macos"],
            context: context
        )
        let done = BoardService.createTask(in: project, title: "Old task", column: .done, context: context)
        done.isArchived = true

        let data = try ExportService.exportJSON(projects: [project])
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(ExportPayload.self, from: data)

        XCTAssertEqual(decoded.projects.count, 1)
        XCTAssertEqual(decoded.projects[0].name, "Export Test")
        XCTAssertEqual(decoded.projects[0].tasks.count, 2)

        let activeTask = decoded.projects[0].tasks.first { !$0.isArchived }
        XCTAssertEqual(activeTask?.title, "Ship v1")
        XCTAssertEqual(activeTask?.priority, "high")
        XCTAssertEqual(activeTask?.tags, ["release", "macos"])
    }

    func testExportMarkdownFormatting() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let due = calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 12))!

        let project = Project(name: "Website")
        context.insert(project)
        _ = BoardService.createTask(
            in: project,
            title: "Launch site",
            notes: "Verify DNS",
            column: .backlog,
            priority: .high,
            tags: ["infra"],
            dueDate: due,
            context: context
        )
        let completed = BoardService.createTask(
            in: project,
            title: "Buy domain",
            column: .done,
            priority: .low,
            context: context
        )
        completed.isArchived = true

        let markdown = ExportService.exportMarkdown(project: project, includeArchived: true)
        XCTAssertTrue(markdown.contains("# Website"))
        XCTAssertTrue(markdown.contains("## Backlog (1)"))
        XCTAssertTrue(markdown.contains("- [ ] **Launch site** [High] #infra (Due: 2026-12-31)"))
        XCTAssertTrue(markdown.contains("  Verify DNS"))
        XCTAssertTrue(markdown.contains("## Archived (1)"))
        XCTAssertTrue(markdown.contains("- [x] **Buy domain** [Low]"))
    }

#if os(iOS)
    func testExportRequestsContainDocumentDataAndFilename() throws {
        let state = AppState()
        let project = Project(name: "Mobile Board")
        context.insert(project)
        _ = BoardService.createTask(in: project, title: "Release", column: .done, context: context)

        XCTAssertFalse(state.isExportPresented)
        XCTAssertNil(state.pendingExport)

        state.exportProjectAsJSON(project)
        let json = try XCTUnwrap(state.pendingExport)
        XCTAssertTrue(state.isExportPresented)
        XCTAssertEqual(json.filename, "mobile-board.json")
        XCTAssertEqual(json.contentType, .json)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(ExportPayload.self, from: json.document.data)
        XCTAssertEqual(payload.projects.map(\.name), ["Mobile Board"])
        XCTAssertEqual(payload.projects.first?.tasks.map(\.title), ["Release"])

        state.finishExport(.success(URL(fileURLWithPath: "/mobile-board.json")))
        XCTAssertNil(state.pendingExport)
        XCTAssertEqual(state.toastMessage, "Exported Mobile Board as JSON")

        state.exportProjectAsMarkdown(project)
        let markdown = try XCTUnwrap(state.pendingExport)
        XCTAssertEqual(markdown.filename, "mobile-board.md")
        XCTAssertEqual(String(decoding: markdown.document.data, as: UTF8.self),
                       ExportService.exportMarkdown(project: project, includeArchived: true))
    }

    func testEmptyExportAndSaveFailure() throws {
        let state = AppState()
        state.exportAllAsJSON([])

        let request = try XCTUnwrap(state.pendingExport)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        XCTAssertTrue(try decoder.decode(ExportPayload.self, from: request.document.data).projects.isEmpty)

        state.finishExport(.failure(CocoaError(.fileWriteNoPermission)))
        XCTAssertNil(state.pendingExport)
        XCTAssertTrue(state.toastMessage?.hasPrefix("Could not save file:") == true)
    }
#endif

    func testSampleDataSeederIsIdempotent() throws {
        let firstRun = SampleDataSeeder.seedIfNeeded(context: context)
        XCTAssertTrue(firstRun)

        let projectsAfterFirst = try context.fetch(FetchDescriptor<Project>())
        XCTAssertEqual(projectsAfterFirst.count, 2)
        XCTAssertGreaterThanOrEqual(projectsAfterFirst.flatMap(\.tasks).count, 10)

        let secondRun = SampleDataSeeder.seedIfNeeded(context: context)
        XCTAssertFalse(secondRun)

        let projectsAfterSecond = try context.fetch(FetchDescriptor<Project>())
        XCTAssertEqual(projectsAfterSecond.count, 2)
    }
}
