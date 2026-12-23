import importlib.util
import re
import unittest
from pathlib import Path
from unittest import mock

SPEC = importlib.util.spec_from_file_location("pr", Path(__file__).resolve().parents[2] / "tools" / "pr.py")
pr = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(pr)

CI = Path(__file__).resolve().parents[2] / ".github" / "workflows" / "ci.yml"
GREEN = {name: {"status": "completed", "conclusion": "success"} for name in pr.CHECKS}


def pull(head_repo):
    return {"state": "open", "base": {"ref": "main"}, "head": {"sha": "abc", "repo": head_repo}}


class Merge(unittest.TestCase):
    def merge(self, head_repo):
        with mock.patch.object(pr, "pr_state", return_value=(pull(head_repo), GREEN, {"small"})), \
                mock.patch.object(pr, "gh", return_value={"merged": True, "sha": "abc"}) as gh:
            try:
                pr.cmd_merge(1)
            except SystemExit:
                pass
            return gh.called

    def test_every_ci_job_is_awaited(self):
        jobs = set(re.findall(r"^    name: (.+)$", CI.read_text(encoding="utf-8"), re.MULTILINE))
        self.assertEqual(jobs, set(pr.CHECKS))

    def test_own_branch_is_merged(self):
        self.assertTrue(self.merge({"full_name": pr.REPO}))

    def test_fork_is_refused(self):
        self.assertFalse(self.merge({"full_name": "stranger/tornado-escape"}))

    def test_deleted_fork_is_refused(self):
        self.assertFalse(self.merge(None))


if __name__ == "__main__":
    unittest.main()
