import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


class StackWrapperTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="veredas issue9 ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name) / "checkout alternativo"
        self.root.mkdir()
        for path in (
            "Makefile",
            "scripts/wsl-stacks.sh",
            ".github/skills/veredas-stack-ops/scripts/wsl-stacks.sh",
        ):
            target = self.root / path
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / path, target)

        for name in ("VEREDAS-Core", "VEREDAS-Edge", "VEREDAS-PWA"):
            stack = self.root / name
            stack.mkdir()
            (stack / "docker-compose.yml").write_text("services: {}\n")
            (stack / "Makefile").write_text(
                "up-all:\n\tdocker compose up -d --build\n"
                "down-all:\n\tdocker compose down\n"
                "status:\n\tdocker compose ps -a\n"
                "logs:\n\tdocker compose logs --tail=120\n"
            )

        bin_dir = self.root / "fake bin"
        bin_dir.mkdir()
        docker = bin_dir / "docker"
        docker.write_text(
            '#!/bin/sh\nprintf "%s|%s\\n" "${PWD##*/}" "$*" >> "$TEST_TRACE"\n'
            '[ "${PWD##*/}" != "${FAIL_STACK:-}" ]\n'
        )
        docker.chmod(0o755)
        self.trace = self.root / "trace.txt"
        self.env = os.environ.copy()
        self.env["PATH"] = str(bin_dir) + os.pathsep + self.env["PATH"]
        self.env["TEST_TRACE"] = str(self.trace)

    def run_script(self, script, command):
        return subprocess.run(
            ["bash", str(self.root / script), command],
            cwd=self.root.parent,
            env=self.env,
            text=True,
            capture_output=True,
        )

    def calls(self):
        return self.trace.read_text().splitlines() if self.trace.exists() else []

    def test_commands_use_all_stacks_and_expected_order(self):
        for command, args, names in (
            ("up", ["compose up -d --build"], ("Core", "Edge", "PWA")),
            ("down", ["compose down"], ("PWA", "Edge", "Core")),
            ("restart", ["compose down", "compose up -d --build"], ("Core", "Edge", "PWA")),
            ("status", ["compose ps -a"], ("Core", "Edge", "PWA")),
            ("logs", ["compose logs --tail=80"], ("Core", "Edge", "PWA")),
        ):
            with self.subTest(command=command):
                if self.trace.exists():
                    self.trace.unlink()
                result = self.run_script("scripts/wsl-stacks.sh", command)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(
                    self.calls(),
                    [f"VEREDAS-{name}|{arg}" for name in names for arg in args],
                )

    def test_skill_wrapper_delegates_to_current_checkout(self):
        result = self.run_script(".github/skills/veredas-stack-ops/scripts/wsl-stacks.sh", "status")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(self.calls()), 3)
        self.assertTrue(self.calls()[-1].startswith("VEREDAS-PWA|"))

    def test_invalid_command_and_missing_stack_do_not_call_docker(self):
        result = self.run_script("scripts/wsl-stacks.sh", "invalid")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Comando invalido", result.stderr)
        (self.root / "VEREDAS-PWA" / "docker-compose.yml").unlink()
        result = self.run_script("scripts/wsl-stacks.sh", "up")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("VEREDAS-PWA", result.stderr)
        self.assertEqual(self.calls(), [])

    def test_stack_failure_stops_and_propagates(self):
        self.env["FAIL_STACK"] = "VEREDAS-Edge"
        result = self.run_script("scripts/wsl-stacks.sh", "up")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(len(self.calls()), 2)

    def test_root_make_delegates_status_in_alternate_checkout(self):
        result = subprocess.run(
            ["make", "status-all"], cwd=self.root, env=self.env, text=True, capture_output=True
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            self.calls(),
            [f"VEREDAS-{name}|compose ps -a" for name in ("Core", "Edge", "PWA")],
        )


if __name__ == "__main__":
    unittest.main()
