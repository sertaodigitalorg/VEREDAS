#!/usr/bin/env python3
"""Valida a configuracao Doctrine Migrations e a baseline transacional do Core.

Uso no CI antes do build (raiz = VEREDAS-Core/apps/core-web) e depois do
build (raiz extraida da imagem, contendo config/ e migrations/). Falha
fechado: qualquer ausencia, divergencia ou configuracao invalida reprova.
"""

from __future__ import annotations

import argparse
import hashlib
import re
import sys
from pathlib import Path

BASELINE_FILE = "Version20261211115830.php"
BASELINE_SHA256 = "747287dd882d7297a0a86294c3ee9cfbbb6f18f20590d7ec4779b1a4c508412d"
REQUIRED_MIGRATIONS = (
    "Version20261211115830.php",
    "Version20261214130000.php",
    "Version20261214211653.php",
)
EXPECTED_PATH = "%kernel.project_dir%/migrations"
EXPECTED_PATHS = {EXPECTED_PATH, "/app/migrations"}
TRUE_VALUES = {"true", "True", "TRUE"}


class GuardError(RuntimeError):
    """Violacao do contrato de migrations que deve reprovar o CI."""


def parse_yaml_subset(text: str) -> dict:
    """Interpreta semanticamente o subconjunto YAML da configuracao.

    Nao e um parser YAML generico: aceita apenas mapas aninhados por
    indentacao com valores escalares, que e a forma da configuracao do
    DoctrineMigrationsBundle. Qualquer outra construcao falha fechado.
    """
    root: dict = {}
    stack: list[tuple[int, dict]] = [(-1, root)]
    for number, raw in enumerate(text.splitlines(), start=1):
        if "\t" in raw:
            raise GuardError(f"YAML invalido: tabulacao na linha {number}.")
        stripped = raw.strip()
        if not stripped or stripped.startswith("#"):
            continue
        indent = len(raw) - len(raw.lstrip(" "))
        match = re.match(r"^(.+?):(?:\s+(.*))?$", stripped)
        if not match:
            raise GuardError(f"YAML invalido na linha {number}: {stripped!r}")
        key = match.group(1).strip().strip("'\"")
        value = (match.group(2) or "").strip()
        if not key:
            raise GuardError(f"YAML invalido na linha {number}: chave vazia.")
        while stack and indent <= stack[-1][0]:
            stack.pop()
        if not stack:
            raise GuardError(f"YAML invalido na linha {number}: indentacao inesperada.")
        parent = stack[-1][1]
        if key in parent:
            raise GuardError(f"YAML invalido: chave duplicada {key!r}.")
        if value == "":
            node: dict = {}
            parent[key] = node
            stack.append((indent, node))
        elif value in {"|", ">", "|-", ">-"}:
            raise GuardError(f"YAML nao suportado na linha {number}: {value!r}")
        elif value == "{}":
            parent[key] = {}
        elif value == "[]":
            parent[key] = []
        else:
            parent[key] = value
    if not root:
        raise GuardError("Configuracao vazia.")
    return root


def _validate_bundle_config(config: object, origin: str) -> None:
    if not isinstance(config, dict):
        raise GuardError(f"{origin}: secao doctrine_migrations ausente ou invalida.")
    paths = config.get("migrations_paths")
    if not isinstance(paths, dict):
        raise GuardError(f"{origin}: migrations_paths ausente ou invalido.")
    configured = paths.get("DoctrineMigrations")
    if not isinstance(configured, str) or configured.strip("'\"") not in EXPECTED_PATHS:
        raise GuardError(
            f"{origin}: DoctrineMigrations deve apontar para {EXPECTED_PATH}."
        )
    all_or_nothing = config.get("all_or_nothing")
    if not isinstance(all_or_nothing, str) or all_or_nothing not in TRUE_VALUES:
        raise GuardError(
            f"{origin}: all_or_nothing deve estar efetivamente habilitado (true)."
        )


def validate_config_text(text: str, origin: str) -> None:
    # A saida de debug:config inclui preambulo (titulo, separador e
    # eventuais logs) antes do bloco YAML; somente o bloco e interpretado.
    lines = text.splitlines()
    for index, line in enumerate(lines):
        if line.strip() in {"doctrine_migrations:", "migrations_paths:"}:
            lines = lines[index:]
            break
    data = parse_yaml_subset("\n".join(lines))
    if "doctrine_migrations" in data:
        _validate_bundle_config(data["doctrine_migrations"], origin)
        for key, value in data.items():
            if key.startswith("when@") and isinstance(value, dict):
                override = value.get("doctrine_migrations")
                if isinstance(override, dict) and "all_or_nothing" in override:
                    _validate_bundle_config(
                        {"migrations_paths": {"DoctrineMigrations": EXPECTED_PATH},
                         "all_or_nothing": override["all_or_nothing"]},
                        f"{origin} ({key})",
                    )
    else:
        # Saida de debug:config pode vir sem o envoltorio do bundle.
        _validate_bundle_config(data, origin)


def validate_root(root: Path, baseline_sha256: str = BASELINE_SHA256) -> list[str]:
    config_file = root / "config" / "packages" / "doctrine_migrations.yaml"
    if not config_file.is_file():
        raise GuardError(f"Configuracao ausente: {config_file}")
    validate_config_text(config_file.read_text(encoding="utf-8"), str(config_file))

    migrations_dir = root / "migrations"
    if not migrations_dir.is_dir():
        raise GuardError(f"Diretorio de migrations ausente: {migrations_dir}")
    for name in REQUIRED_MIGRATIONS:
        migration = migrations_dir / name
        if not migration.is_file():
            raise GuardError(f"Migration obrigatoria ausente: {migration}")
        content = migration.read_text(encoding="utf-8", errors="strict")
        class_name = name.removesuffix(".php")
        if not re.search(rf"\bclass\s+{re.escape(class_name)}\b", content):
            raise GuardError(f"Migration invalida, classe {class_name} nao encontrada: {migration}")
    baseline = migrations_dir / BASELINE_FILE
    # O SHA-256 canonico e o do blob Git (LF). Checkouts Windows com
    # core.autocrlf podem materializar CRLF sem alterar o conteudo.
    canonical = baseline.read_bytes().replace(b"\r\n", b"\n").replace(b"\r", b"\n")
    digest = hashlib.sha256(canonical).hexdigest()
    if digest != baseline_sha256:
        raise GuardError(
            f"Baseline divergente: {BASELINE_FILE} sha256={digest}, "
            f"esperado={baseline_sha256}."
        )
    return [
        f"configuracao Doctrine presente e transacional: {config_file}",
        f"baseline {BASELINE_FILE} sha256={digest}",
        "migrations obrigatorias presentes: " + ", ".join(REQUIRED_MIGRATIONS),
    ]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", required=True, type=Path,
                        help="Raiz com config/packages e migrations")
    parser.add_argument("--effective-config", type=Path,
                        help="Arquivo com a saida de debug:config doctrine_migrations")
    parser.add_argument("--baseline-sha256", default=BASELINE_SHA256,
                        help="Somente para testes locais com fixtures")
    args = parser.parse_args()
    try:
        for line in validate_root(args.root, args.baseline_sha256):
            print(line)
        if args.effective_config is not None:
            if not args.effective_config.is_file():
                raise GuardError(f"Configuracao efetiva ausente: {args.effective_config}")
            validate_config_text(
                args.effective_config.read_text(encoding="utf-8"),
                f"configuracao efetiva ({args.effective_config})",
            )
            print("configuracao efetiva do Symfony/Doctrine validada")
    except (GuardError, OSError, UnicodeDecodeError) as error:
        print(f"ERRO CD-02: {error}", file=sys.stderr)
        return 1
    print("CD-02 PASS: candidata atende ao contrato de migrations transacionais.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
