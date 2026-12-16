"""python-for-android Qt bootstrap fix, run in the generated Gradle project."""

from pathlib import Path


def before_apk_assemble(toolchain):
    # Qt's file and folder dialogs need the activity result even when no
    # Python listener is registered. p4a regenerates this file on clean builds.
    activity = Path("src/main/java/org/kivy/android/PythonActivity.java")
    source = activity.read_text(encoding="utf-8")
    signature = "protected void onActivityResult(int requestCode, int resultCode, Intent intent) {"
    forward = "super.onActivityResult(requestCode, resultCode, intent);"
    guard = "if (this.activityResultListeners == null) return;"
    if source.count(signature) != 1 or "extends QtActivity" not in source:
        raise RuntimeError("Unrecognized Qt PythonActivity; check picker result forwarding")

    start = source.index(signature) + len(signature)
    body = source[start:].lstrip()
    if body.startswith(forward) and source.count(forward) == 1:
        return
    if not body.startswith(guard) or "super.onActivityResult(" in source:
        raise RuntimeError("Unexpected onActivityResult implementation; check Qt dispatch")
    activity.write_text(source[:start] + "\n        " + forward + source[start:], encoding="utf-8")
