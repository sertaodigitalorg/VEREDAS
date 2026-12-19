#!/usr/bin/env python3
"""Detecta regressao, divergencia ou indisponibilidade de gitlinks do Hub.

Compara a arvore anterior com a arvore candidata efetivamente integrada.
Falha fechado para REGRESSION, DIVERGENT e UNRESOLVED. Nao existe bypass de
rollback nesta etapa: APPROVED_ROLLBACK e apenas uma classificacao reservada
para uma politica institucional futura e nunca e emitida pela CLI.
"""

from __future__ import annotations

import argparse
import configparser
import os
import re
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from enum import Enum
from pathlib import Path

EXPECTED_REPOSITORIES = {
    "VEREDAS-Core": "https://github.com/sertaodigitalorg/VEREDAS-Core.git",
    "VEREDAS-Edge": "https://github.com/sertaodigitalorg/VEREDAS-Edge.git",
    "VEREDAS-PWA": "https://github.com/sertaodigitalorg/VEREDAS-PWA.git",
}
SHA_RE = re.compile(r"^[0-9a-f]{40}$")


class Classification(str, Enum):
    UNCHANGED = "UNCHANGED"
    FORWARD = "FORWARD"
    REGRESSION = "REGRESSION"
    DIVERGENT = "DIVERGENT"
    UNRESOLVED = "UNRESOLVED"
    APPROVED_ROLLBACK = "APPROVED_ROLLBACK"


BLOCKING = {
    Classification.REGRESSION,
    Classification.DIVERGENT,
    Classification.UNRESOLVED,
}


class GuardError(RuntimeError):
    """Erro de entrada que deve reprovar a guarda."""


@dataclass(frozen=True)
class Result:
    path: str
    repository: str
    previous: str | None
    candidate: str | None
    classification: Classification
    detail: str

    def line(self) -> str:
        return (
            f"{self.path} repositorio={self.repository} "
            f"anterior={self.previous or '-'} candidata={self.candidate or '-'} "
            f"classificacao={self.classification.value} detalhe={self.detail}"
        )


def run_git(
    args: list[str], cwd: Path | None = None, check: bool = True
) -> subprocess.CompletedProcess[str]:
    env = dict(os.environ)
    env["GIT_TERMINAL_PROMPT"] = "0"
    result = subprocess.run(
        ["git", *args],
        cwd=cwd,
        env=env,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        timeout=300,
        check=False,
    )
    if check and result.returncode != 0:
        raise GuardError(f"comando Git falhou: git {' '.join(args[:2])}")
    return result


def validate_ref(ref: str) -> str:
    if not ref or ref.startswith("-") or any(ch.isspace() for ch in ref):
        raise GuardError(f"referencia Git invalida: {ref!r}")
    return ref


def parse_gitmodules(text: str) -> dict[str, str]:
    parser = configparser.ConfigParser(interpolation=None)
    try:
        parser.read_string(text)
    except configparser.Error as error:
        raise GuardError(".gitmodules invalido") from error
    modules: dict[str, str] = {}
    for section in parser.sections():
        path = parser.get(section, "path", fallback="").strip()
        url = parser.get(section, "url", fallback="").strip()
        if not path or not url:
            raise GuardError(".gitmodules sem path ou url")
        if path in modules:
            raise GuardError(f".gitmodules com path duplicado: {path}")
        modules[path] = url
    return modules


def gitmodules_at_ref(root: Path, ref: str) -> dict[str, str]:
    result = run_git(["show", f"{validate_ref(ref)}:.gitmodules"], cwd=root, check=False)
    if result.returncode != 0:
        return {}
    return parse_gitmodules(result.stdout)


def gitlinks_at_ref(root: Path, ref: str) -> dict[str, str]:
    result = run_git(["ls-tree", "-rz", validate_ref(ref), "--"], cwd=root)
    links: dict[str, str] = {}
    for entry in result.stdout.split("\0"):
        if not entry:
            continue
        metadata, separator, path = entry.partition("\t")
        parts = metadata.split()
        if not separator or len(parts) != 3:
            raise GuardError("saida invalida de git ls-tree")
        mode, object_type, sha = parts
        if mode == "160000" and object_type == "commit":
            if path in links:
                raise GuardError(f"gitlink duplicado: {path}")
            links[path] = sha
    return links


def commit_exists(repository: Path, sha: str) -> bool:
    if not SHA_RE.fullmatch(sha):
        return False
    result = run_git(
        ["-C", str(repository), "cat-file", "-e", f"{sha}^{{commit}}"], check=False
    )
    return result.returncode == 0


def is_ancestor(repository: Path, ancestor: str, descendant: str) -> bool:
    result = run_git(
        ["-C", str(repository), "merge-base", "--is-ancestor", ancestor, descendant],
        check=False,
    )
    if result.returncode == 0:
        return True
    if result.returncode == 1:
        return False
    raise GuardError("historico insuficiente para determinar ancestralidade")


def classify(previous, candidate, exists, ancestor, approved_rollback=False):
    """Classifica um gitlink. approved_rollback nao e exposto pela CLI."""
    if not previous or not candidate:
        return Classification.UNRESOLVED
    if not SHA_RE.fullmatch(previous) or not SHA_RE.fullmatch(candidate):
        return Classification.UNRESOLVED
    if not exists(previous) or not exists(candidate):
        return Classification.UNRESOLVED
    if previous == candidate:
        return Classification.UNCHANGED
    if ancestor(previous, candidate):
        return Classification.FORWARD
    if ancestor(candidate, previous):
        if approved_rollback:
            return Classification.APPROVED_ROLLBACK
        return Classification.REGRESSION
    return Classification.DIVERGENT


def clone_repository(source: str, destination: Path) -> None:
    if not source or source.startswith("-"):
        raise GuardError("fonte de repositorio invalida")
    run_git(
        [
            "clone",
            "--bare",
            "--filter=blob:none",
            "--no-tags",
            "--",
            source,
            str(destination),
        ]
    )


def evaluate(root, base_ref, head_ref, repository_sources=None):
    root = Path(root)
    run_git(["rev-parse", "--git-dir"], cwd=root)
    base_links = gitlinks_at_ref(root, base_ref)
    head_links = gitlinks_at_ref(root, head_ref)
    base_modules = gitmodules_at_ref(root, base_ref)
    head_modules = gitmodules_at_ref(root, head_ref)
    sources = repository_sources or {}
    results: list[Result] = []

    with tempfile.TemporaryDirectory(prefix="veredas-gitlinks-") as temporary:
        temporary_path = Path(temporary)
        for index, path in enumerate(sorted(set(base_links) | set(head_links))):
            previous = base_links.get(path)
            candidate = head_links.get(path)
            expected_url = EXPECTED_REPOSITORIES.get(path)
            repository = expected_url or "desconhecido"
            urls = {
                url
                for url in (base_modules.get(path), head_modules.get(path))
                if url is not None
            }
            if previous is None or candidate is None:
                results.append(
                    Result(
                        path,
                        repository,
                        previous,
                        candidate,
                        Classification.UNRESOLVED,
                        "submodulo adicionado ou removido exige decisao explicita",
                    )
                )
                continue
            if expected_url is None or urls != {expected_url}:
                results.append(
                    Result(
                        path,
                        repository,
                        previous,
                        candidate,
                        Classification.UNRESOLVED,
                        "repositorio ou URL do submodulo nao reconhecidos",
                    )
                )
                continue
            destination = temporary_path / f"repo-{index}"
            try:
                clone_repository(str(sources.get(path, expected_url)), destination)
                classification = classify(
                    previous,
                    candidate,
                    lambda sha: commit_exists(destination, sha),
                    lambda ancestor, descendant: is_ancestor(
                        destination, ancestor, descendant
                    ),
                )
                detail = {
                    Classification.UNCHANGED: "referencia preservada",
                    Classification.FORWARD: "avanco comprovado por ancestralidade",
                    Classification.REGRESSION: "candidata e ancestral da referencia anterior",
                    Classification.DIVERGENT: "historicos divergentes",
                    Classification.UNRESOLVED: "commit indisponivel ou evidencia insuficiente",
                }[classification]
            except (GuardError, OSError, subprocess.TimeoutExpired):
                classification = Classification.UNRESOLVED
                detail = "repositorio ou historico indisponivel"
            results.append(
                Result(path, repository, previous, candidate, classification, detail)
            )
    return results


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--base", required=True, help="Ref da arvore anterior")
    parser.add_argument("--head", required=True, help="Ref da arvore candidata")
    args = parser.parse_args()
    try:
        results = evaluate(args.root, args.base, args.head)
    except (GuardError, OSError, subprocess.TimeoutExpired) as error:
        print(f"ERRO CD-03: {error}", file=sys.stderr)
        return 1
    if not results:
        print("ERRO CD-03: nenhum gitlink encontrado nas arvores comparadas.", file=sys.stderr)
        return 1
    for result in results:
        print(result.line())
    if any(result.classification in BLOCKING for result in results):
        print("CD-03 FAIL: composicao bloqueada.", file=sys.stderr)
        return 1
    print("CD-03 PASS: gitlinks preservados ou avancados com ancestralidade comprovada.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
