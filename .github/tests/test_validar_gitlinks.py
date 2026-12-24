#!/usr/bin/env python3
"""Testes da guarda de regressao de gitlinks (CD-03) com fixtures Git."""

from __future__ import annotations

import importlib.util
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "validar_gitlinks.py"
spec = importlib.util.spec_from_file_location("validar_gitlinks", SCRIPT)
module = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = module
spec.loader.exec_module(module)
CORE_URL = module.EXPECTED_REPOSITORIES["VEREDAS-Core"]


def git(cwd: Path, *args: str) -> str:
    result = subprocess.run(
        ["git", *args],
        cwd=cwd,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=True,
    )
    return result.stdout.strip()


def init_repo(path: Path) -> Path:
    path.mkdir(parents=True)
    git(path, "init", "-b", "main")
    git(path, "config", "user.name", "Teste VEREDAS")
    git(path, "config", "user.email", "teste@example.invalid")
    git(path, "config", "commit.gpgsign", "false")
    return path


def commit_file(repo: Path, name: str, content: str, message: str) -> str:
    (repo / name).write_text(content, encoding="utf-8")
    git(repo, "add", name)
    git(repo, "commit", "-m", message)
    return git(repo, "rev-parse", "HEAD")


class GitlinkGuardTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        base = Path(temporary.name)
        self.source = init_repo(base / "source")
        self.first = commit_file(self.source, "arquivo.txt", "um\n", "primeiro")
        self.second = commit_file(self.source, "arquivo.txt", "dois\n", "segundo")
        git(self.source, "checkout", "-b", "divergente", self.first)
        self.divergent = commit_file(
            self.source, "arquivo.txt", "divergente\n", "divergente"
        )
        git(self.source, "checkout", "main")
        self.root = init_repo(base / "hub")

    def commit_links(self, links, message, url=CORE_URL):
        (self.root / ".gitmodules").write_text(
            '[submodule "VEREDAS-Core"]\n'
            "\tpath = VEREDAS-Core\n"
            f"\turl = {url}\n",
            encoding="utf-8",
        )
        git(self.root, "add", ".gitmodules")
        for path in module.EXPECTED_REPOSITORIES:
            if path in links:
                git(
                    self.root,
                    "update-index",
                    "--add",
                    "--cacheinfo",
                    f"160000,{links[path]},{path}",
                )
            else:
                subprocess.run(
                    ["git", "update-index", "--force-remove", path],
                    cwd=self.root,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    check=False,
                )
        git(self.root, "commit", "--allow-empty", "-m", message)
        return git(self.root, "rev-parse", "HEAD")

    def evaluate(self, previous, candidate, url=CORE_URL):
        base = self.commit_links(
            {} if previous is None else {"VEREDAS-Core": previous}, "base"
        )
        head = self.commit_links(
            {} if candidate is None else {"VEREDAS-Core": candidate},
            "candidata",
            url=url,
        )
        results = module.evaluate(
            self.root,
            base,
            head,
            repository_sources={"VEREDAS-Core": str(self.source)},
        )
        self.assertEqual(len(results), 1)
        return results[0]

    def test_unchanged_passes(self):
        result = self.evaluate(self.second, self.second)
        self.assertEqual(result.classification, module.Classification.UNCHANGED)

    def test_forward_passes(self):
        result = self.evaluate(self.first, self.second)
        self.assertEqual(result.classification, module.Classification.FORWARD)

    def test_regression_blocks(self):
        result = self.evaluate(self.second, self.first)
        self.assertEqual(result.classification, module.Classification.REGRESSION)
        self.assertIn(result.classification, module.BLOCKING)

    def test_divergent_blocks(self):
        result = self.evaluate(self.second, self.divergent)
        self.assertEqual(result.classification, module.Classification.DIVERGENT)

    def test_unavailable_commit_blocks(self):
        result = self.evaluate(self.first, "1" * 40)
        self.assertEqual(result.classification, module.Classification.UNRESOLVED)

    def test_added_submodule_is_unresolved(self):
        result = self.evaluate(None, self.second)
        self.assertEqual(result.classification, module.Classification.UNRESOLVED)

    def test_removed_submodule_is_unresolved(self):
        result = self.evaluate(self.second, None)
        self.assertEqual(result.classification, module.Classification.UNRESOLVED)

    def test_unknown_url_is_unresolved(self):
        result = self.evaluate(
            self.first,
            self.second,
            url="https://github.com/sertaodigitalorg/Outro.git",
        )
        self.assertEqual(result.classification, module.Classification.UNRESOLVED)

    def test_historical_regression_is_detected(self):
        previous = "776fea5b3af19b66841549715e6ed60eca1864b8"
        candidate = "da4a54bf6bf356d80017ae44a3e5a40da99d60dd"
        classification = module.classify(
            previous,
            candidate,
            exists=lambda sha: True,
            ancestor=lambda ancestor, descendant: (ancestor, descendant)
            == (candidate, previous),
        )
        self.assertEqual(classification, module.Classification.REGRESSION)

    def test_approved_rollback_is_reserved_and_not_a_cli_bypass(self):
        previous = "776fea5b3af19b66841549715e6ed60eca1864b8"
        candidate = "da4a54bf6bf356d80017ae44a3e5a40da99d60dd"
        classification = module.classify(
            previous,
            candidate,
            exists=lambda sha: True,
            ancestor=lambda ancestor, descendant: (ancestor, descendant)
            == (candidate, previous),
            approved_rollback=True,
        )
        self.assertEqual(classification, module.Classification.APPROVED_ROLLBACK)
        cli = subprocess.run(
            [sys.executable, str(SCRIPT), "--approved-rollback"],
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )
        self.assertNotEqual(cli.returncode, 0)

    def test_diagnostic_names_previous_and_candidate(self):
        result = self.evaluate(self.second, self.first)
        line = result.line()
        self.assertIn(f"anterior={self.second}", line)
        self.assertIn(f"candidata={self.first}", line)
        self.assertIn("classificacao=REGRESSION", line)


if __name__ == "__main__":
    unittest.main()
