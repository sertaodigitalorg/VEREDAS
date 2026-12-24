#!/usr/bin/env python3
"""Valida a homologacao da candidata exata e a proveniencia do artefato.

O gate e somente leitura: consulta a API do GitHub, baixa o manifesto
produzido pelo workflow confiavel de homologacao e compara a arvore da
candidata com a arvore resultante da integracao em main. Qualquer evidencia
ausente, expirada, divergente ou inconclusiva reprova (fail-closed).
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
import zipfile
from datetime import datetime
from pathlib import Path

OFFICIAL_REPOSITORY = "sertaodigitalorg/VEREDAS"
WORKFLOW_PATH = ".github/workflows/homologacao.yml"
REQUIRED_JOBS = (
    "Construir e validar Core com PostgreSQL",
    "Publicar no iContainer",
)
COMPONENTS = ("VEREDAS-Core", "VEREDAS-PWA", "VEREDAS-Edge")
MANIFEST_NAME = "homologacao-manifesto.json"
MANIFEST_FIELDS = {
    "schema_version",
    "repository",
    "candidate_sha",
    "candidate_tree",
    "component_refs",
    "workflow_run_id",
    "run_attempt",
    "artifact_identity_type",
    "artifact_identity",
    "manager_image_id",
    "package_sha256",
    "deployment_contract_version",
    "deployment_script_sha256",
    "deployment_operational_sha256",
    "components",
    "db_volume",
    "checklist_volume",
    "migration_versions",
    "build_result",
    "deployment_result",
    "migrations_result",
    "healthcheck_result",
    "login_result",
    "gateway_result",
    "pwa_result",
    "generated_at",
}
SHA_RE = re.compile(r"^[0-9a-f]{40}$")
DIGEST_RE = re.compile(r"^sha256:[0-9a-f]{64}$")
MIGRATION_VERSION_RE = re.compile(r"^DoctrineMigrations\\[A-Za-z0-9_]+$")
API_BASE = "https://api.github.com"


class GateError(RuntimeError):
    """Evidencia invalida ou insuficiente: o gate deve reprovar."""


def require(condition: bool, message: str) -> None:
    if not condition:
        raise GateError(message)


def is_sha(value: object) -> bool:
    return isinstance(value, str) and bool(SHA_RE.fullmatch(value))


def validate_context(context: dict) -> None:
    require(isinstance(context, dict), "contexto do PR invalido")
    require(context.get("repository") == OFFICIAL_REPOSITORY,
            "repositorio oficial divergente")
    require(context.get("base_ref") == "main", "PR nao destinado a main")
    require(context.get("head_ref") == "integration",
            "origem do PR nao e integration")
    require(context.get("head_repository") == OFFICIAL_REPOSITORY,
            "origem do PR nao e o repositorio oficial")
    require(is_sha(context.get("base_sha")), "SHA da base invalido")
    require(is_sha(context.get("head_sha")), "SHA da candidata invalido")
    require(type(context.get("pr_number")) is int and context["pr_number"] > 0,
            "numero do PR invalido")


def select_run(runs: object, candidate_sha: str) -> dict:
    """Seleciona deterministicamente a atividade mais recente da candidata.

    Somente runs do SHA exato sao considerados. Entre eles, governa o de
    maior updated_at (desempate por id e tentativa): um sucesso antigo nao
    compensa uma reexecucao posterior falha, cancelada ou em andamento.
    """
    require(isinstance(runs, list), "lista de runs invalida")
    exact = [run for run in runs
             if isinstance(run, dict) and run.get("head_sha") == candidate_sha]
    require(bool(exact), "nenhum run de homologacao da candidata exata")

    def key(run: dict):
        stamp = run.get("updated_at") or run.get("created_at") or ""
        run_id = run.get("id") if type(run.get("id")) is int else -1
        attempt = run.get("run_attempt") if type(run.get("run_attempt")) is int else -1
        return (str(stamp), run_id, attempt)

    return max(exact, key=key)


def validate_run(run: dict, candidate_sha: str) -> None:
    require(type(run.get("id")) is int and run["id"] > 0, "run sem id valido")
    require(type(run.get("run_attempt")) is int and run["run_attempt"] >= 1,
            "run sem tentativa valida")
    repository = run.get("repository")
    require(isinstance(repository, dict)
            and repository.get("full_name") == OFFICIAL_REPOSITORY,
            "run de outro repositorio")
    require(run.get("path") == WORKFLOW_PATH, "run de outro workflow")
    require(run.get("event") == "push", "run nao originado de push")
    require(run.get("head_branch") == "integration", "run de outra branch")
    require(run.get("head_sha") == candidate_sha, "run de outra candidata")
    require(run.get("status") == "completed", "homologacao nao concluida")
    require(run.get("conclusion") == "success", "homologacao nao aprovada")


def validate_jobs(jobs: object) -> None:
    require(isinstance(jobs, list), "lista de jobs invalida")
    for name in REQUIRED_JOBS:
        matching = [job for job in jobs
                    if isinstance(job, dict) and job.get("name") == name]
        require(len(matching) == 1, f"job obrigatorio ausente ou duplicado: {name}")
        job = matching[0]
        require(job.get("status") == "completed" and job.get("conclusion") == "success",
                f"job obrigatorio nao aprovado: {name}")


def expected_artifact_names(run: dict, candidate_sha: str) -> dict[str, str]:
    return {
        "core": f"core-{candidate_sha}-attempt-{run['run_attempt']}",
        "manifest": f"homologacao-manifesto-{candidate_sha}-attempt-{run['run_attempt']}",
    }


def validate_artifacts(artifacts: object, run: dict, candidate_sha: str) -> dict:
    require(isinstance(artifacts, list), "lista de artefatos invalida")
    selected = {}
    for kind, name in expected_artifact_names(run, candidate_sha).items():
        matching = [artifact for artifact in artifacts
                    if isinstance(artifact, dict) and artifact.get("name") == name]
        require(len(matching) == 1, f"artefato ausente ou duplicado: {name}")
        artifact = matching[0]
        require(type(artifact.get("id")) is int and artifact["id"] > 0,
                f"artefato sem id valido: {name}")
        require(artifact.get("expired") is False, f"artefato expirado: {name}")
        require(type(artifact.get("size_in_bytes")) is int
                and artifact["size_in_bytes"] > 0,
                f"artefato vazio ou invalido: {name}")
        digest = artifact.get("digest")
        require(isinstance(digest, str) and bool(DIGEST_RE.fullmatch(digest)),
                f"artefato sem digest valido: {name}")
        workflow_run = artifact.get("workflow_run")
        require(isinstance(workflow_run, dict)
                and workflow_run.get("id") == run["id"]
                and workflow_run.get("head_sha") == candidate_sha,
                f"artefato de outro run ou candidata: {name}")
        selected[kind] = artifact
    return selected


def validate_manifest(manifest: object, run: dict, candidate_sha: str,
                      candidate_links: dict) -> None:
    require(isinstance(manifest, dict), "manifesto ausente ou invalido")
    require(set(manifest) == MANIFEST_FIELDS,
            "manifesto com campos ausentes ou inesperados")
    require(type(manifest["schema_version"]) is int and manifest["schema_version"] == 4,
            "schema_version do manifesto nao suportada")
    require(manifest["repository"] == OFFICIAL_REPOSITORY,
            "manifesto de outro repositorio")
    require(manifest["candidate_sha"] == candidate_sha,
            "manifesto de outra candidata")
    require(is_sha(manifest["candidate_tree"]), "arvore da candidata invalida")
    refs = manifest["component_refs"]
    require(isinstance(refs, dict) and set(refs) == set(COMPONENTS)
            and all(is_sha(refs[name]) for name in COMPONENTS),
            "component_refs invalidos")
    require(refs == candidate_links,
            "component_refs divergem dos gitlinks da candidata")
    require(manifest["workflow_run_id"] == run["id"], "manifesto de outro run")
    require(manifest["run_attempt"] == run["run_attempt"],
            "manifesto de outra tentativa")
    require(manifest["artifact_identity_type"] == "docker-image-id",
            "tipo de identidade do artefato invalido")
    require(isinstance(manifest["artifact_identity"], str)
            and bool(DIGEST_RE.fullmatch(manifest["artifact_identity"])),
            "identidade da imagem invalida")
    require(isinstance(manifest["package_sha256"], str)
            and bool(DIGEST_RE.fullmatch(manifest["package_sha256"])),
            "checksum do pacote invalido")
    require(type(manifest["deployment_contract_version"]) is int
            and manifest["deployment_contract_version"] == 4,
            "contrato de implantacao nao suportado")
    require(isinstance(manifest["manager_image_id"], str)
            and bool(DIGEST_RE.fullmatch(manifest["manager_image_id"])),
            "identidade da imagem do Gestor invalida")
    require(isinstance(manifest["deployment_script_sha256"], str)
            and bool(DIGEST_RE.fullmatch(manifest["deployment_script_sha256"])),
            "identidade do script de implantacao invalida")
    require(isinstance(manifest["deployment_operational_sha256"], str)
            and bool(DIGEST_RE.fullmatch(
                manifest["deployment_operational_sha256"])),
            "identidade do conjunto operacional invalida")
    volume_re = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_.-]+$")
    require(isinstance(manifest["db_volume"], str)
            and bool(volume_re.fullmatch(manifest["db_volume"])),
            "volume PostgreSQL invalido")
    require(isinstance(manifest["checklist_volume"], str)
            and bool(volume_re.fullmatch(manifest["checklist_volume"]))
            and manifest["checklist_volume"] != manifest["db_volume"],
            "volume de checklists invalido")
    components = manifest["components"]
    require(isinstance(components, dict)
            and set(components) == {"core", "gateway", "postgres", "pwas"},
            "componentes implantados invalidos")
    require(components["core"] == {
        "state": "deployed", "image_id": manifest["artifact_identity"]},
        "Core efetivamente implantado divergente")
    for name in ("gateway", "postgres"):
        component = components[name]
        require(isinstance(component, dict)
                and component.get("state") == "preserved"
                and bool(DIGEST_RE.fullmatch(str(component.get("image_id", "")))),
                f"componente preservado invalido: {name}")
    pwas = components["pwas"]
    require(isinstance(pwas, dict)
            and set(pwas) == {"aluno", "motorista", "supervisor", "gestor"},
            "PWAs implantados invalidos")
    for name, component in pwas.items():
        expected_state = "deployed" if name == "gestor" else "preserved"
        require(isinstance(component, dict)
                and component.get("state") == expected_state
                and bool(DIGEST_RE.fullmatch(str(component.get("image_id", "")))),
                f"PWA implantado invalido: {name}")
    require(pwas["gestor"]["image_id"] == manifest["manager_image_id"],
            "imagem do Gestor implantada diverge da candidata")
    versions = manifest["migration_versions"]
    require(isinstance(versions, list) and bool(versions)
            and len(versions) == len(set(versions))
            and all(isinstance(version, str)
                    and bool(MIGRATION_VERSION_RE.fullmatch(version))
                    for version in versions),
            "versoes de migrations registradas invalidas")
    for field in ("build_result", "deployment_result", "migrations_result",
                  "healthcheck_result", "login_result", "gateway_result"):
        require(manifest[field] == "success", f"{field} nao aprovado")
    require(manifest["pwa_result"] == "manager-deployed",
            "Portal do Gestor nao implantado")
    generated_at = manifest["generated_at"]
    require(isinstance(generated_at, str) and generated_at.endswith("Z"),
            "generated_at invalido")
    try:
        datetime.strptime(generated_at, "%Y-%m-%dT%H:%M:%SZ")
    except ValueError as error:
        raise GateError("generated_at invalido") from error


def validate_tree(candidate_tree: str, result_tree: str,
                  candidate_links: dict, result_links: dict) -> None:
    require(is_sha(candidate_tree) and is_sha(result_tree), "arvore invalida")
    require(candidate_tree == result_tree,
            "arvore resultante diverge da arvore homologada")
    for links in (candidate_links, result_links):
        require(isinstance(links, dict) and set(links) == set(COMPONENTS)
                and all(is_sha(links[name]) for name in COMPONENTS),
                "gitlinks invalidos")
    require(candidate_links == result_links,
            "gitlink divergente invalida a equivalencia")


def evaluate_evidence(context, runs, jobs, artifacts, manifest,
                      result_tree, candidate_links, result_links,
                      expected_deployment_script_sha256=None,
                      expected_deployment_operational_sha256=None) -> dict:
    validate_context(context)
    candidate_sha = context["head_sha"]
    run = select_run(runs, candidate_sha)
    validate_run(run, candidate_sha)
    validate_jobs(jobs)
    validate_artifacts(artifacts, run, candidate_sha)
    validate_manifest(manifest, run, candidate_sha, candidate_links)
    if expected_deployment_script_sha256 is not None:
        require(manifest["deployment_script_sha256"]
                == expected_deployment_script_sha256,
                "script de implantacao diverge do script da candidata")
    if expected_deployment_operational_sha256 is not None:
        require(manifest["deployment_operational_sha256"]
                == expected_deployment_operational_sha256,
                "conjunto operacional diverge da candidata")
    validate_tree(manifest["candidate_tree"], result_tree,
                  candidate_links, result_links)
    return {
        "candidate_sha": candidate_sha,
        "candidate_tree": manifest["candidate_tree"],
        "run_id": run["id"],
        "run_attempt": run["run_attempt"],
        "artifact_identity": manifest["artifact_identity"],
        "deployment_script_sha256": manifest["deployment_script_sha256"],
        "deployment_operational_sha256": manifest[
            "deployment_operational_sha256"],
        "migration_versions": manifest["migration_versions"],
    }


def extract_manifest(zip_bytes: bytes, expected_digest: str | None) -> dict:
    require(isinstance(zip_bytes, bytes) and 0 < len(zip_bytes) <= 1_000_000,
            "artefato do manifesto vazio ou grande demais")
    if expected_digest is not None:
        digest = "sha256:" + hashlib.sha256(zip_bytes).hexdigest()
        require(digest == expected_digest,
                "digest do artefato do manifesto divergente")
    try:
        with zipfile.ZipFile(io.BytesIO(zip_bytes)) as archive:
            names = [info.filename for info in archive.infolist() if not info.is_dir()]
            require(names == [MANIFEST_NAME],
                    "artefato do manifesto com conteudo inesperado")
            raw = archive.read(MANIFEST_NAME)
    except (zipfile.BadZipFile, KeyError, RuntimeError) as error:
        raise GateError("artefato do manifesto ilegivel") from error
    require(len(raw) <= 65_536, "manifesto grande demais")
    try:
        manifest = json.loads(raw.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise GateError("manifesto nao e JSON valido") from error
    require(isinstance(manifest, dict), "manifesto nao e um objeto JSON")
    return manifest


class GitHubClient:
    def __init__(self, token: str, opener=None):
        require(bool(token), "token do GitHub ausente")
        self.token = token
        self.opener = opener or urllib.request.urlopen

    def _request(self, path: str, params: dict | None = None):
        url = f"{API_BASE}/repos/{OFFICIAL_REPOSITORY}/{path}"
        if params:
            url += "?" + urllib.parse.urlencode(params)
        return urllib.request.Request(url, headers={
            "Accept": "application/vnd.github+json",
            "Authorization": f"Bearer {self.token}",
            "X-GitHub-Api-Version": "2022-11-28",
            "User-Agent": "veredas-exact-candidate-gate",
        })

    def get_json(self, path: str, params: dict | None = None):
        try:
            with self.opener(self._request(path, params), timeout=15) as response:
                raw = response.read(5_000_000)
        except (urllib.error.URLError, TimeoutError, OSError) as error:
            raise GateError("API do GitHub indisponivel") from error
        try:
            return json.loads(raw.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError) as error:
            raise GateError("resposta invalida da API do GitHub") from error

    def paginate(self, path: str, key: str, params: dict | None = None) -> list:
        items: list = []
        page = 1
        while True:
            query = dict(params or {}, per_page=100, page=page)
            data = self.get_json(path, query)
            require(isinstance(data, dict), "resposta paginada invalida")
            total = data.get("total_count")
            batch = data.get(key)
            require(type(total) is int and total >= 0 and isinstance(batch, list),
                    "resposta paginada invalida")
            items.extend(batch)
            if len(items) >= total:
                require(len(items) == total, "paginacao inconsistente")
                return items
            require(bool(batch), "paginacao incompleta")
            page += 1
            require(page <= 100, "paginacao excedeu o limite seguro")

    def download_manifest(self, artifact: dict) -> dict:
        artifact_id = artifact.get("id")
        require(type(artifact_id) is int and artifact_id > 0,
                "artefato do manifesto sem id valido")
        try:
            with self.opener(self._request(f"actions/artifacts/{artifact_id}/zip"),
                             timeout=30) as response:
                zip_bytes = response.read(1_000_001)
        except (urllib.error.URLError, TimeoutError, OSError) as error:
            raise GateError("download do manifesto indisponivel") from error
        return extract_manifest(zip_bytes, artifact.get("digest"))


def run_git(root: Path, args: list[str]) -> str:
    result = subprocess.run(
        ["git", "-C", str(root), *args],
        text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        timeout=300, check=False,
    )
    if result.returncode != 0:
        raise GateError(f"comando Git falhou: git {args[0]}")
    return result.stdout.strip()


def fetch_candidate(root: Path, pr_number: int, head_sha: str, base_sha: str) -> None:
    run_git(root, ["cat-file", "-e", f"{base_sha}^{{commit}}"])
    run_git(root, ["fetch", "--no-tags", "origin", f"pull/{pr_number}/head"])
    fetched = run_git(root, ["rev-parse", "FETCH_HEAD"])
    require(fetched == head_sha, "head buscado diverge da candidata do PR")


def merge_tree(root: Path, base_sha: str, head_sha: str) -> str:
    result = subprocess.run(
        ["git", "-C", str(root), "merge-tree", "--write-tree", base_sha, head_sha],
        text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        timeout=300, check=False,
    )
    first_line = result.stdout.splitlines()[0].strip() if result.stdout.splitlines() else ""
    require(result.returncode == 0 and is_sha(first_line),
            "arvore resultante nao pode ser determinada sem conflitos")
    return first_line


def gitlinks_at(root: Path, ref: str) -> dict[str, str]:
    output = run_git(root, ["ls-tree", "-rz", ref, "--"])
    links = {}
    for entry in output.split("\0"):
        if not entry:
            continue
        metadata, separator, path = entry.partition("\t")
        parts = metadata.split()
        require(bool(separator) and len(parts) == 3, "saida invalida de git ls-tree")
        mode, object_type, sha = parts
        if mode == "160000" and object_type == "commit":
            require(path not in links, f"gitlink duplicado: {path}")
            links[path] = sha
    return links


def deployment_script_sha256_at(root: Path, ref: str) -> str:
    result = subprocess.run(
        ["git", "-C", str(root), "show",
         f"{ref}:deploy/core/publicar-homologacao.sh"],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        timeout=300, check=False,
    )
    require(result.returncode == 0 and bool(result.stdout),
            "script de implantacao da candidata indisponivel")
    return "sha256:" + hashlib.sha256(result.stdout).hexdigest()


def deployment_operational_sha256_at(root: Path, ref: str) -> str:
    files = (
        ("publicar-homologacao.sh", "deploy/core/publicar-homologacao.sh"),
        ("identidade-operacional.sh", "deploy/core/identidade-operacional.sh"),
        ("orquestrar-homologacao.sh", "deploy/core/orquestrar-homologacao.sh"),
        ("operacoes-homologacao.sh", "deploy/core/operacoes-homologacao.sh"),
        ("backup-frio.sh", "deploy/core/backup-frio.sh"),
        ("verificar-migracoes.sh", "deploy/core/verificar-migracoes.sh"),
        ("compose.yaml", "deploy/core/compose.yaml"),
        ("compose.gateway.yaml", "deploy/core/compose.gateway.yaml"),
        ("gateway-homologacao.conf", "deploy/core/gateway-homologacao.conf"),
        ("../pwa/compose.yaml", "deploy/pwa/compose.yaml"),
    )
    lines = []
    for relative, path in files:
        result = subprocess.run(
            ["git", "-C", str(root), "show", f"{ref}:{path}"],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            timeout=300, check=False,
        )
        require(result.returncode == 0,
                f"artefato operacional indisponivel: {path}")
        lines.append(f"{hashlib.sha256(result.stdout).hexdigest()}  {relative}\n")
    return "sha256:" + hashlib.sha256("".join(lines).encode()).hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--repository", required=True)
    parser.add_argument("--pr-number", required=True, type=int)
    parser.add_argument("--base-ref", required=True)
    parser.add_argument("--base-sha", required=True)
    parser.add_argument("--head-ref", required=True)
    parser.add_argument("--head-repository", required=True)
    parser.add_argument("--head-sha", required=True)
    args = parser.parse_args()
    context = {
        "repository": args.repository,
        "pr_number": args.pr_number,
        "base_ref": args.base_ref,
        "base_sha": args.base_sha,
        "head_ref": args.head_ref,
        "head_repository": args.head_repository,
        "head_sha": args.head_sha,
    }
    try:
        validate_context(context)
        token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN") or ""
        client = GitHubClient(token)
        runs = client.paginate(
            "actions/workflows/homologacao.yml/runs", "workflow_runs",
            {"branch": "integration", "event": "push", "head_sha": args.head_sha},
        )
        run = select_run(runs, args.head_sha)
        validate_run(run, args.head_sha)
        jobs = client.paginate(
            f"actions/runs/{run['id']}/attempts/{run['run_attempt']}/jobs", "jobs")
        artifacts = client.paginate(f"actions/runs/{run['id']}/artifacts", "artifacts")
        selected = validate_artifacts(artifacts, run, args.head_sha)
        manifest = client.download_manifest(selected["manifest"])
        fetch_candidate(args.root, args.pr_number, args.head_sha, args.base_sha)
        expected_script_sha256 = deployment_script_sha256_at(
            args.root, args.head_sha)
        expected_operational_sha256 = deployment_operational_sha256_at(
            args.root, args.head_sha)
        candidate_links = gitlinks_at(args.root, args.head_sha)
        result_tree = merge_tree(args.root, args.base_sha, args.head_sha)
        result_links = gitlinks_at(args.root, result_tree)
        summary = evaluate_evidence(
            context, runs, jobs, artifacts, manifest, result_tree,
            candidate_links, result_links,
            expected_deployment_script_sha256=expected_script_sha256,
            expected_deployment_operational_sha256=expected_operational_sha256)
    except (GateError, OSError, subprocess.TimeoutExpired) as error:
        print(f"ERRO CD-04/CD-05: {error}", file=sys.stderr)
        return 1
    print(f"candidata={summary['candidate_sha']} arvore={summary['candidate_tree']}")
    print(f"run={summary['run_id']} tentativa={summary['run_attempt']} "
          f"imagem={summary['artifact_identity']} "
          f"script={summary['deployment_script_sha256']} "
          f"operacional={summary['deployment_operational_sha256']} "
          f"migrations={len(summary['migration_versions'])}")
    print("CD-04/CD-05 PASS: candidata exata homologada e artefato rastreavel.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
