"""Qt timers for game services and mods. Schedule and cancel on the UI thread."""

import itertools


_timers = {}
_ids = itertools.count(1)


def timeout_add(interval, callback, *args):
    from PySide6.QtCore import Qt, QTimer

    if not callable(callback):
        raise TypeError("callback must be callable")
    timer = QTimer()
    timer.setTimerType(Qt.TimerType.PreciseTimer)
    source_id = next(_ids)

    def dispatch():
        if source_id not in _timers:
            return
        keep = False
        try:
            keep = bool(callback(*args))
        finally:
            if not keep:
                source_remove(source_id)

    timer.timeout.connect(dispatch)
    _timers[source_id] = timer
    timer.start(max(0, int(interval)))
    return source_id


def source_remove(source_id):
    timer = _timers.pop(source_id, None)
    if timer is None:
        return False
    timer.stop()
    timer.deleteLater()
    return True
