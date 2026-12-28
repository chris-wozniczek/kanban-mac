# kanban-mac

Lightweight native macOS Kanban task manager built with SwiftUI and SwiftData (macOS 14+). Designed with an Apple silver/grey aesthetic and Jira/Trello-inspired board ergonomics for personal projects.

## Install

### Homebrew (Recommended)

```sh
brew tap chris-wozniczek/tap
brew trust chris-wozniczek/tap
brew install --cask kanban-mac
```

Homebrew 7+ requires the `brew trust` line for third-party taps (older Homebrew versions can skip it). The cask installs `Kanban.app` into `/Applications` and clears the quarantine attribute automatically since the app is ad-hoc signed (no Apple Developer ID).

If macOS still shows a "Not Opened" Gatekeeper warning (or if you downloaded `Kanban.zip` manually from [GitHub Releases](https://github.com/chris-wozniczek/kanban-mac/releases/latest)), run:

```sh
xattr -dr com.apple.quarantine /Applications/Kanban.app
```

You can also build from source below.

## Features

- **Projects Sidebar (`NavigationSplitView`)**: Create, rename, customize (icon + metallic finish), and delete separate personal project boards.
- **Kanban Columns**: `Backlog`, `In Progress`, `Blocked`, and `Done` with drag-and-drop between columns and reordering within a column.
- **Jira/Trello-Style Task Cards**: Auto-numbered issue keys (e.g. `PWV-1`), top label chips, Markdown notes (with Write/Preview toggle in the two-column card detail editor), priority (`Low` / `Medium` / `High`), and due dates with overdue/today indicators.
- **Quick Capture & Filtering**: Inline `+ Add a card` per column, `Cmd+N` quick-add sheet, and `Cmd+F` live search/filter by text, issue key, priority, or tag.
- **Menu-Bar Quick Capture**: Drop a task directly into the active project's Backlog from anywhere on macOS, with live column counts.
- **Done Cleanup & Data Portability**: One-click archive of completed cards (with an Archive drawer to restore or clear) plus JSON and Markdown export.
- **Local-Only Persistence**: Stored on disk with SwiftData. No accounts, no backend, 0% idle CPU.

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `Cmd+N` | Quick-add task sheet |
| `Cmd+Shift+N` | New project |
| `Cmd+F` | Focus search & filter bar |
| `Cmd+E` or `Return` | Edit selected card |
| `Cmd+1` .. `Cmd+4` | Move selected card to Backlog / In Progress / Blocked / Done |
| `Cmd+Shift+Left` / `Right` | Move selected card to adjacent column |
| `Cmd+Shift+A` | Archive completed (`Done`) cards |
| `Escape` | Clear card selection |

## Build & Run

### Requirements

- macOS 14.0+
- Xcode 15.0+

### Open in Xcode

```bash
open KanbanMac.xcodeproj
```

Select the **KanbanMac** scheme and press `Cmd+R` to run, or `Cmd+U` to run unit tests.

### Build & Test from Terminal

```bash
# Build
xcodebuild build -project KanbanMac.xcodeproj -scheme KanbanMac -destination 'platform=macOS'

# Run unit tests
xcodebuild test -project KanbanMac.xcodeproj -scheme KanbanMac -destination 'platform=macOS'
```

### Regenerating the Xcode Project (Optional)

The project is defined in `project.yml` for [XcodeGen](https://github.com/yonaskolb/XcodeGen). If you add or remove files outside Xcode:

```bash
xcodegen generate
```

## Project Structure

- `KanbanMac/App/`: App entry point (`KanbanMacApp`), menu commands, and observable `AppState`
- `KanbanMac/Models/`: SwiftData models (`Project`, `TaskItem`) and enums (`KanbanColumn`, `TaskPriority`)
- `KanbanMac/Services/`: `BoardService` (ordering, moves, filtering, archiving), `ExportService` (JSON/Markdown), `SampleDataSeeder`
- `KanbanMac/Theme/`: Adaptive light/dark Apple silver & neutral grey design system (`DesignSystem.swift`)
- `KanbanMac/Views/`: Sidebar, Board, Columns, Cards, Sheets (Quick Add, two-column Card Editor, Archive, Project Editor), and Menu-Bar Quick Capture
- `KanbanMacTests/`: Unit tests for models, sorting, reordering, filtering, archiving, seeding, and JSON/Markdown export
