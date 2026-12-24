#!/usr/bin/env python3
"""Testes da guarda Doctrine (CD-02), incluindo os negativos obrigatorios."""

from __future__ import annotations

import hashlib
import importlib.util
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "validar_core_doctrine.py"
spec = importlib.util.spec_from_file_location("validar_core_doctrine", SCRIPT)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

VALID_CONFIG = (
    "doctrine_migrations:\n"
    "    migrations_paths:\n"
    "        'DoctrineMigrations': '%kernel.project_dir%/migrations'\n"
    "    all_or_nothing: true\n"
)


def migration_content(name: str) -> str:
    return f"<?php\nfinal class {name.removesuffix('.php')} {{}}\n"


class DoctrineGuardTest(unittest.TestCase):
    def make_root(self, config: str | None = VALID_CONFIG) -> tuple[Path, str]:
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name)
        if config is not None:
            config_dir = root / "config" / "packages"
            config_dir.mkdir(parents=True)
            (config_dir / "doctrine_migrations.yaml").write_text(config, encoding="utf-8")
        migrations = root / "migrations"
        migrations.mkdir(parents=True, exist_ok=True)
        for name in module.REQUIRED_MIGRATIONS:
            (migrations / name).write_text(migration_content(name), encoding="utf-8")
        baseline_bytes = (migrations / module.BASELINE_FILE).read_bytes()
        canonical = baseline_bytes.replace(b"\r\n", b"\n").replace(b"\r", b"\n")
        baseline_hash = hashlib.sha256(canonical).hexdigest()
        return root, baseline_hash

    def test_valid_candidate_passes(self):
        root, digest = self.make_root()
        lines = module.validate_root(root, digest)
        self.assertTrue(any("all_or_nothing" not in line for line in lines))

    def test_crlf_checkout_baseline_passes(self):
        root, digest = self.make_root()
        baseline = root / "migrations" / module.BASELINE_FILE
        canonical = baseline.read_bytes().replace(b"\r\n", b"\n")
        baseline.write_bytes(canonical.replace(b"\n", b"\r\n"))
        module.validate_root(root, digest)

    def test_missing_config_blocks(self):
        root, digest = self.make_root(config=None)
        with self.assertRaises(module.GuardError):
            module.validate_root(root, digest)

    def test_all_or_nothing_false_blocks(self):
        root, digest = self.make_root(VALID_CONFIG.replace("true", "false"))
        with self.assertRaises(module.GuardError):
            module.validate_root(root, digest)

    def test_all_or_nothing_quoted_blocks(self):
        root, digest = self.make_root(VALID_CONFIG.replace("true", "'true'"))
        with self.assertRaises(module.GuardError):
            module.validate_root(root, digest)

    def test_invalid_yaml_blocks(self):
        root, digest = self.make_root("doctrine_migrations\n    all_or_nothing true\n")
        with self.assertRaises(module.GuardError):
            module.validate_root(root, digest)

    def test_missing_baseline_blocks(self):
        root, digest = self.make_root()
        (root / "migrations" / module.BASELINE_FILE).unlink()
        with self.assertRaises(module.GuardError):
            module.validate_root(root, digest)

    def test_divergent_baseline_blocks(self):
        root, _ = self.make_root()
        with self.assertRaises(module.GuardError):
            module.validate_root(root, "0" * 64)

    def test_missing_required_migration_blocks(self):
        root, digest = self.make_root()
        (root / "migrations" / "Version20261214211653.php").unlink()
        with self.assertRaises(module.GuardError):
            module.validate_root(root, digest)

    def test_wrong_migrations_path_blocks(self):
        root, digest = self.make_root(VALID_CONFIG.replace("/migrations", "/outro"))
        with self.assertRaises(module.GuardError):
            module.validate_root(root, digest)

    def test_effective_config_false_blocks(self):
        effective = VALID_CONFIG.replace("true", "false")
        with self.assertRaises(module.GuardError):
            module.validate_config_text(effective, "efetiva")

    def test_effective_config_unwrapped_passes(self):
        effective = (
            "migrations_paths:\n"
            "    DoctrineMigrations: '%kernel.project_dir%/migrations'\n"
            "all_or_nothing: true\n"
        )
        module.validate_config_text(effective, "efetiva")

    def test_effective_config_with_preamble_and_empty_maps_passes(self):
        effective = (
            '{"message":"log sintetico"}\n'
            '\nCurrent configuration for extension with alias "doctrine_migrations"\n'
            '====================================================================\n\n'
            'doctrine_migrations:\n'
            '    migrations_paths:\n'
            '        DoctrineMigrations: /app/migrations\n'
            '    all_or_nothing: true\n'
            '    services: {}\n'
            '    factories: {}\n'
            '    migrations: {}\n'
            '    transactional: true\n'
        )
        module.validate_config_text(effective, "efetiva")

    def test_image_root_without_config_blocks(self):
        # Simula arquivo presente no codigo, mas excluido da imagem.
        root, digest = self.make_root(config=None)
        self.assertTrue((root / "migrations").is_dir())
        with self.assertRaises(module.GuardError):
            module.validate_root(root, digest)


if __name__ == "__main__":
    unittest.main()
