"""Mod-defined goals with one claim per rebirth and save."""

import math


class ModGoalsMixin:
    def register_run_goal(self, goal_id, *, name, target, progress, reward, description=""):
        """Register a read-only progress callback and a separately claimed reward."""
        if not isinstance(goal_id, str) or not goal_id or ":" in goal_id or any(c.isspace() for c in goal_id):
            raise ValueError("Use a nonempty goal ID without colons or spaces")
        target = float(target)
        if not math.isfinite(target) or target <= 0:
            raise ValueError("Goal target must be positive and finite")
        if not isinstance(name, str) or not name.strip() or not callable(progress) or not callable(reward):
            raise ValueError("A goal needs a name, progress callback, and reward callback")
        owner = self._current_mod_namespace()
        key = f"{owner}:{goal_id}"
        goals = self.__dict__.setdefault("_mod_run_goals", {})
        if key in goals:
            raise ValueError(f"Goal already registered: {key}")
        goals[key] = dict(id=goal_id, owner=owner, name=name, description=str(description),
                          target=target, progress=progress, reward=reward)
        self._mod_registry_changed()
        return key

    def _goal_context(self, goal):
        return {"game": self, "save_id": self.active_save_id, "run": self.progress["rebirths"],
                "goal_id": goal["id"], "target": goal["target"]}

    def _goal_progress(self, goal, context):
        try:
            value = float(self._run_with_mod_owner(goal["owner"], goal["progress"], context))
            if not math.isfinite(value):
                raise ValueError("Goal progress must be finite")
        except Exception as exc:
            if not goal.get("progress_error"):
                print(f"[goals] {goal['owner']}:{goal['id']}: {exc}")
            goal["progress_error"] = True
            return None
        goal.pop("progress_error", None)
        return max(0.0, value)

    def _claimed_goal_run(self, goal):
        return self.progress["mod_goal_claims"].get(f"{goal['owner']}:{goal['id']}")

    def run_goals_snapshot(self):
        result = []
        for key, goal in list(getattr(self, "_mod_run_goals", {}).items()):
            context = self._goal_context(goal)
            claimed = self._claimed_goal_run(goal) == context["run"]
            value = goal["target"] if claimed else self._goal_progress(goal, context)
            result.append(dict(id=key, name=goal["name"], description=goal["description"],
                               progress=value or 0, target=goal["target"], unavailable=value is None,
                               claimed=claimed, canClaim=not claimed and value is not None and value >= goal["target"]))
        return result

    def claim_run_goal(self, goal_id):
        goal = getattr(self, "_mod_run_goals", {}).get(goal_id)
        if not goal:
            return False, "Unknown run goal."
        context = self._goal_context(goal)
        if self._claimed_goal_run(goal) == context["run"]:
            return False, "Already claimed this run."
        value = self._goal_progress(goal, context)
        if value is None or value < goal["target"]:
            return False, "Goal is not ready to claim."
        if self.active_save_id != context["save_id"] or self.progress["rebirths"] != context["run"]:
            return False, "The active run changed."
        # Lock the claim before calling mod code, which can recursively claim or grant items.
        self.progress["mod_goal_claims"][goal_id] = context["run"]
        self.mark_save_dirty(auto_backup=True)
        self.update_labels()
        try:
            self._run_with_mod_owner(goal["owner"], goal["reward"], dict(context, progress=value))
        except Exception as exc:
            print(f"[goals] Reward for {goal_id} failed: {exc}")
            return False, "Reward callback failed. This claim cannot be repeated."
        return True, f"Claimed: {goal['name']}"

    def _remove_run_goals(self, owner=None):
        goals = getattr(self, "_mod_run_goals", {})
        for key, goal in list(goals.items()):
            if (owner is None and goal["owner"] != "__global__") or goal["owner"] == owner:
                goals.pop(key)
