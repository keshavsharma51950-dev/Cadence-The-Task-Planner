import readmeRaw from "./README.md?raw";
import pubspecRaw from "./pubspec.yaml?raw";
import analysisRaw from "./analysis_options.yaml?raw";
import mainDartRaw from "./lib/main.dart?raw";
import taskModelRaw from "./lib/models/task.dart?raw";
import geminiServiceRaw from "./lib/services/gemini_planner_service.dart?raw";
import controllerRaw from "./lib/state/planner_controller.dart?raw";
import homeScreenRaw from "./lib/screens/planner_home_screen.dart?raw";
import aiPanelRaw from "./lib/widgets/ai_suggestions_sheet.dart?raw";
import taskTileRaw from "./lib/widgets/task_tile.dart?raw";
import taskEditorRaw from "./lib/widgets/task_editor_sheet.dart?raw";
import dateStripRaw from "./lib/widgets/date_strip.dart?raw";
import widgetTestRaw from "./test/widget_test.dart?raw";
import controllerTestRaw from "./test/planner_controller_test.dart?raw";
import androidManifestRaw from "./android/app/src/main/AndroidManifest.xml?raw";
import flutterWebIndexRaw from "./web/index.html?raw";
import flutterWebManifestRaw from "./web/manifest.json?raw";

const files = [
  {
    path: "README.md",
    summary: "Setup, Gemini API key configuration, testing, and build instructions.",
    content: readmeRaw,
  },
  {
    path: "pubspec.yaml",
    summary: "Flutter dependencies including google_generative_ai: ^0.4.7 from pub.dev.",
    content: pubspecRaw,
  },
  {
    path: "lib/services/gemini_planner_service.dart",
    summary: "Direct Gemini API integration using GenerativeModel and Schema.object.",
    content: geminiServiceRaw,
  },
  {
    path: "lib/state/planner_controller.dart",
    summary: "ChangeNotifier state management, SharedPreferences persistence, and AI actions.",
    content: controllerRaw,
  },
  {
    path: "lib/models/task.dart",
    summary: "Immutable Dart models for tasks, subtasks, AI suggestions, and schedules.",
    content: taskModelRaw,
  },
  {
    path: "lib/screens/planner_home_screen.dart",
    summary: "Adaptive Material 3 layout with NavigationRail, NavigationBar, and search.",
    content: homeScreenRaw,
  },
  {
    path: "lib/widgets/ai_suggestions_sheet.dart",
    summary: "Material 3 AI Planner panel for task suggestions and day scheduling.",
    content: aiPanelRaw,
  },
  {
    path: "lib/widgets/task_tile.dart",
    summary: "Task card with circular checkbox, unboxed metadata, and breakdown button.",
    content: taskTileRaw,
  },
  {
    path: "lib/widgets/task_editor_sheet.dart",
    summary: "Modal bottom sheet for creating and editing tasks and subtasks.",
    content: taskEditorRaw,
  },
  {
    path: "lib/widgets/date_strip.dart",
    summary: "7-day horizontal date selector with tabular task counts.",
    content: dateStripRaw,
  },
  {
    path: "lib/main.dart",
    summary: "MaterialApp entrypoint with Light and Dark Material 3 themes.",
    content: mainDartRaw,
  },
  {
    path: "test/widget_test.dart",
    summary: "Flutter widget smoke test.",
    content: widgetTestRaw,
  },
  {
    path: "test/planner_controller_test.dart",
    summary: "Unit tests for task serialization and PlannerController.",
    content: controllerTestRaw,
  },
  {
    path: "android/app/src/main/AndroidManifest.xml",
    summary: "Android manifest configured with INTERNET permission.",
    content: androidManifestRaw,
  },
  {
    path: "web/index.html",
    summary: "Flutter Web runner HTML bootstrap.",
    content: flutterWebIndexRaw,
  },
  {
    path: "web/manifest.json",
    summary: "Flutter Web application manifest.",
    content: flutterWebManifestRaw,
  },
  {
    path: "analysis_options.yaml",
    summary: "Flutter lint configuration.",
    content: analysisRaw,
  },
];

let activePath = files[0].path;

const fileListEl = document.getElementById("file-list");
const activePathEl = document.getElementById("active-path");
const activeSummaryEl = document.getElementById("active-summary");
const codeBlockEl = document.getElementById("code-block");
const copyBtnEl = document.getElementById("copy-btn");

function render() {
  const current = files.find((f) => f.path === activePath) || files[0];
  activePathEl.textContent = current.path;
  activeSummaryEl.textContent = current.summary;
  codeBlockEl.textContent = current.content;

  fileListEl.innerHTML = "";
  for (const file of files) {
    const btn = document.createElement("button");
    btn.type = "button";
    const isActive = file.path === current.path;
    btn.className = isActive
      ? "w-full rounded-xl bg-blue-50 px-3 py-2 text-left font-mono text-xs font-medium text-blue-700 dark:bg-blue-950/60 dark:text-blue-300"
      : "w-full rounded-xl px-3 py-2 text-left font-mono text-xs text-slate-600 hover:bg-slate-100 hover:text-slate-900 dark:text-slate-400 dark:hover:bg-slate-800 dark:hover:text-slate-100";
    btn.textContent = file.path;
    btn.addEventListener("click", () => {
      activePath = file.path;
      render();
    });
    fileListEl.appendChild(btn);
  }
}

copyBtnEl.addEventListener("click", async () => {
  const current = files.find((f) => f.path === activePath) || files[0];
  try {
    await navigator.clipboard.writeText(current.content);
    copyBtnEl.textContent = "Copied";
    setTimeout(() => {
      copyBtnEl.textContent = "Copy file";
    }, 1500);
  } catch {
    copyBtnEl.textContent = "Copy failed";
  }
});

render();
