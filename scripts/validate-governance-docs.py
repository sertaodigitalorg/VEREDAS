#!/usr/bin/env python3
from __future__ import annotations

import re
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
REQUIRED = (
    "AGENTS.md",
    "CONTRIBUTING.md",
    ".github/copilot-instructions.md",
    ".github/pull_request_template.md",
    ".github/ISSUE_TEMPLATE/trabalho.yml",
    "docs/definition-of-done-gate-local.md",
)
TEMPORARY_BRANCH_URL = "blob/chore/issue-83-governanca-dod-gate-local/"


def read(relative: str) -> str:
    path = ROOT / relative
    if not path.is_file():
        raise AssertionError(f"arquivo obrigatório ausente: {relative}")
    return path.read_text(encoding="utf-8")


def validate_pr_body(body: str, base: str = "community") -> None:
    uncommented = re.sub(r"<!--.*?-->", "", body, flags=re.DOTALL)
    field = "Issues" if base == "community" else "Publicação"
    values = re.findall(rf"^[ \t]*{field}[ \t]*:[ \t]*([^\r\n]*)", uncommented, re.MULTILINE)
    pattern = (
        r"#[1-9][0-9]*(?:[ \t]*,[ \t]*#[1-9][0-9]*)*"
        if base == "community"
        else r"#[1-9][0-9]*"
    )
    assert len(values) == 1, f"{field} deve ocorrer uma vez"
    assert re.fullmatch(pattern, values[0].strip()), f"valor inválido para {field}"


def positive_negative_examples() -> None:
    validate_pr_body("Issues: #83\nRefs #83")
    validate_pr_body("Publicação: #56", "integration")
    invalid = (
        ("Issues: sertaodigitalorg/VEREDAS#83", "community"),
        ("Issues: #83\nIssues: #84", "community"),
        ("Testes passados sem evidência", "community"),
        ("Publicação: #56, #57", "integration"),
    )
    for body, base in invalid:
        try:
            validate_pr_body(body, base)
        except AssertionError:
            continue
        raise AssertionError(f"caso negativo aceito: {body!r} em {base}")


def main() -> int:
    documents = {path: read(path) for path in REQUIRED}
    for path, text in documents.items():
        assert TEMPORARY_BRANCH_URL not in text, f"link temporário em {path}"

    policy = documents["docs/definition-of-done-gate-local.md"]
    for required in (
        "unitários",
        "funcionais",
        "cenários positivos e negativos",
        "não executado",
        "PENDING_SYNC",
        "community → integration → main",
    ):
        assert required in policy, f"política sem requisito: {required}"

    pull_template = documents[".github/pull_request_template.md"]
    for required in ("Issues:", "Publicação:", "SHA exato", "unitários", "funcionais", "PENDING_SYNC"):
        assert required in pull_template, f"template de PR sem {required}"

    issue_template = documents[".github/ISSUE_TEMPLATE/trabalho.yml"]
    for required in ("Contexto", "Comportamento atual", "Comportamento esperado", "Branch proposta", "DoD"):
        assert required in issue_template, f"template de issue sem {required}"

    positive_negative_examples()
    print(f"Governança documental válida: {len(documents)} arquivos e casos positivo/negativo conferidos.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except AssertionError as error:
        print(f"ERRO: {error}", file=sys.stderr)
        raise SystemExit(1)
