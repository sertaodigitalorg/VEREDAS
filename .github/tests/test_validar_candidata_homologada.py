#!/usr/bin/env python3
"""Matriz local HML-T01 a HML-T30 do gate da candidata exata."""

from __future__ import annotations

import copy
import hashlib
import importlib.util
import io
import json
import unittest
import urllib.error
import zipfile
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "validar_candidata_homologada.py"
spec = importlib.util.spec_from_file_location("validar_candidata_homologada", SCRIPT)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

HEAD = "1" * 40
BASE = "2" * 40
TREE = "3" * 40
LINKS = {
    "VEREDAS-Core": "4" * 40,
    "VEREDAS-PWA": "5" * 40,
    "VEREDAS-Edge": "6" * 40,
}


def valid_data() -> dict:
    context = {
        "repository": module.OFFICIAL_REPOSITORY,
        "pr_number": 111,
        "base_ref": "main",
        "base_sha": BASE,
        "head_ref": "integration",
        "head_repository": module.OFFICIAL_REPOSITORY,
        "head_sha": HEAD,
    }
    run = {
        "id": 123,
        "run_attempt": 1,
        "repository": {"full_name": module.OFFICIAL_REPOSITORY},
        "path": module.WORKFLOW_PATH,
        "event": "push",
        "head_branch": "integration",
        "head_sha": HEAD,
        "status": "completed",
        "conclusion": "success",
        "created_at": "2026-12-19T12:00:00Z",
        "updated_at": "2026-12-19T12:10:00Z",
    }
    jobs = [{"name": name, "status": "completed", "conclusion": "success"}
            for name in module.REQUIRED_JOBS]
    artifacts = [
        {
            "id": 1001,
            "name": f"core-{HEAD}-attempt-1",
            "expired": False,
            "size_in_bytes": 123456,
            "digest": "sha256:" + "a" * 64,
            "workflow_run": {"id": 123, "head_sha": HEAD},
        },
        {
            "id": 1002,
            "name": f"homologacao-manifesto-{HEAD}-attempt-1",
            "expired": False,
            "size_in_bytes": 512,
            "digest": "sha256:" + "b" * 64,
            "workflow_run": {"id": 123, "head_sha": HEAD},
        },
    ]
    manifest = {
        "schema_version": 4,
        "repository": module.OFFICIAL_REPOSITORY,
        "candidate_sha": HEAD,
        "candidate_tree": TREE,
        "component_refs": dict(LINKS),
        "workflow_run_id": 123,
        "run_attempt": 1,
        "artifact_identity_type": "docker-image-id",
        "artifact_identity": "sha256:" + "7" * 64,
        "package_sha256": "sha256:" + "8" * 64,
        "deployment_contract_version": 4,
        "deployment_script_sha256": "sha256:" + "9" * 64,
        "deployment_operational_sha256": "sha256:" + "c" * 64,
        "components": {
            "core": {"state": "deployed", "image_id": "sha256:" + "7" * 64},
            "gateway": {"state": "preserved", "image_id": "sha256:" + "d" * 64},
            "postgres": {"state": "preserved", "image_id": "sha256:" + "e" * 64},
            "pwas": {
                name: {"state": "deployed" if name == "gestor" else "preserved", "image_id": "sha256:" + char * 64}
                for name, char in (("aluno", "1"), ("motorista", "2"),
                                   ("supervisor", "3"), ("gestor", "4"))
            },
        },
        "db_volume": "municipio_postgres_data",
        "checklist_volume": "municipio_checklist_uploads",
        "migration_versions": [
            r"DoctrineMigrations\Version20261211115830",
            r"DoctrineMigrations\Version20261214130000",
            r"DoctrineMigrations\Version20261214211653",
        ],
        "build_result": "success",
        "deployment_result": "success",
        "migrations_result": "success",
        "healthcheck_result": "success",
        "login_result": "success",
        "gateway_result": "success",
        "pwa_result": "manager-deployed",
        "manager_image_id": "sha256:" + "4" * 64,
        "generated_at": "2026-12-19T12:10:00Z",
    }
    return {
        "context": context,
        "runs": [run],
        "jobs": jobs,
        "artifacts": artifacts,
        "manifest": manifest,
        "result_tree": TREE,
        "candidate_links": dict(LINKS),
        "result_links": dict(LINKS),
    }


def evaluate(data: dict) -> dict:
    return module.evaluate_evidence(
        data["context"], data["runs"], data["jobs"], data["artifacts"],
        data["manifest"], data["result_tree"], data["candidate_links"],
        data["result_links"],
    )


class ExactCandidateGateTest(unittest.TestCase):
    def assert_blocked(self, data: dict):
        with self.assertRaises(module.GateError):
            evaluate(data)

    def test_hml_t01_exact_homologated_candidate_passes(self):
        summary = evaluate(valid_data())
        self.assertEqual(summary["run_id"], 123)
        self.assertEqual(summary["candidate_sha"], HEAD)

    def test_hml_t02_candidate_without_run_blocks(self):
        data = valid_data()
        data["runs"] = []
        self.assert_blocked(data)

    def test_hml_t03_run_in_progress_blocks(self):
        data = valid_data()
        data["runs"][0]["status"] = "in_progress"
        data["runs"][0]["conclusion"] = None
        self.assert_blocked(data)

    def test_hml_t04_failed_run_blocks(self):
        data = valid_data()
        data["runs"][0]["conclusion"] = "failure"
        self.assert_blocked(data)

    def test_hml_t05_cancelled_or_skipped_run_blocks(self):
        for conclusion in ("cancelled", "skipped"):
            with self.subTest(conclusion=conclusion):
                data = valid_data()
                data["runs"][0]["conclusion"] = conclusion
                self.assert_blocked(data)

    def test_hml_t06_wrong_sha_blocks(self):
        data = valid_data()
        data["runs"][0]["head_sha"] = "9" * 40
        self.assert_blocked(data)

    def test_hml_t07_wrong_branch_blocks(self):
        data = valid_data()
        data["runs"][0]["head_branch"] = "community"
        self.assert_blocked(data)

    def test_hml_t08_wrong_workflow_blocks(self):
        data = valid_data()
        data["runs"][0]["path"] = ".github/workflows/validacao-main.yml"
        self.assert_blocked(data)

    def test_hml_t09_missing_required_job_blocks(self):
        data = valid_data()
        data["jobs"] = data["jobs"][:1]
        self.assert_blocked(data)

    def test_hml_t10_missing_manifest_blocks(self):
        data = valid_data()
        data["manifest"] = None
        self.assert_blocked(data)

    def test_hml_t11_invalid_manifest_blocks(self):
        data = valid_data()
        data["manifest"]["schema_version"] = 5
        self.assert_blocked(data)
        data = valid_data()
        del data["manifest"]["package_sha256"]
        self.assert_blocked(data)

    def test_hml_t12_divergent_digest_blocks(self):
        buffer = io.BytesIO()
        with zipfile.ZipFile(buffer, "w") as archive:
            archive.writestr(module.MANIFEST_NAME,
                             json.dumps(valid_data()["manifest"]))
        payload = buffer.getvalue()
        digest = "sha256:" + hashlib.sha256(payload).hexdigest()
        self.assertEqual(module.extract_manifest(payload, digest)["candidate_sha"], HEAD)
        with self.assertRaises(module.GateError):
            module.extract_manifest(payload, "sha256:" + "0" * 64)

    def test_hml_t13_equivalent_tree_passes(self):
        data = valid_data()
        self.assertEqual(evaluate(data)["candidate_tree"], TREE)

    def test_hml_t14_divergent_tree_blocks(self):
        data = valid_data()
        data["result_tree"] = "9" * 40
        self.assert_blocked(data)

    def test_hml_t15_divergent_gitlink_blocks(self):
        data = valid_data()
        data["result_links"]["VEREDAS-Core"] = "9" * 40
        self.assert_blocked(data)

    def test_hml_t16_api_unavailable_blocks(self):
        def opener(request, timeout):
            raise urllib.error.URLError("indisponivel")
        client = module.GitHubClient("token-sintetico", opener=opener)
        with self.assertRaises(module.GateError):
            client.get_json("actions/workflows/homologacao.yml/runs")

    def test_hml_t17_multiple_runs_are_deterministic(self):
        data = valid_data()
        older_failure = copy.deepcopy(data["runs"][0])
        older_failure.update(id=122, conclusion="failure",
                             updated_at="2026-12-19T11:00:00Z")
        data["runs"].append(older_failure)
        self.assertEqual(evaluate(data)["run_id"], 123)
        newer_failure = copy.deepcopy(data["runs"][0])
        newer_failure.update(id=124, conclusion="failure",
                             updated_at="2026-12-19T13:00:00Z")
        data["runs"].append(newer_failure)
        self.assert_blocked(data)

    def test_hml_t18_candidate_change_requires_new_validation(self):
        data = valid_data()
        data["context"]["head_sha"] = "9" * 40
        self.assert_blocked(data)

    def test_hml_t19_completion_after_pr_open_allows_revalidation(self):
        data = valid_data()
        data["runs"][0]["status"] = "in_progress"
        data["runs"][0]["conclusion"] = None
        self.assert_blocked(data)
        data["runs"][0]["status"] = "completed"
        data["runs"][0]["conclusion"] = "success"
        data["runs"][0]["updated_at"] = "2026-12-19T12:20:00Z"
        self.assertEqual(evaluate(data)["run_id"], 123)

    def test_hml_t20_expired_evidence_blocks(self):
        data = valid_data()
        data["artifacts"][1]["expired"] = True
        self.assert_blocked(data)

    def test_hml_t21_unauthorized_context_blocks(self):
        data = valid_data()
        data["context"]["head_repository"] = "fork/VEREDAS"
        self.assert_blocked(data)
        data = valid_data()
        data["runs"][0]["repository"]["full_name"] = "fork/VEREDAS"
        self.assert_blocked(data)

    def test_hml_t22_unexpected_or_malformed_manifest_blocks(self):
        data = valid_data()
        data["manifest"]["token"] = "nao-deve-existir"
        self.assert_blocked(data)
        data = valid_data()
        data["manifest"]["component_refs"] = ["invalido"]
        self.assert_blocked(data)
        data = valid_data()
        data["manifest"]["generated_at"] = "ontem"
        self.assert_blocked(data)

    def test_hml_t23_manifest_v1_without_receipt_evidence_blocks(self):
        data = valid_data()
        data["manifest"]["schema_version"] = 1
        self.assert_blocked(data)
        for field in ("deployment_contract_version",
                      "deployment_script_sha256", "migration_versions",
                      "login_result"):
            with self.subTest(field=field):
                data = valid_data()
                del data["manifest"][field]
                self.assert_blocked(data)

    def test_hml_t24_core_artifact_must_match_run_attempt(self):
        data = valid_data()
        data["artifacts"][0]["name"] = f"core-{HEAD}"
        self.assert_blocked(data)
        data = valid_data()
        data["artifacts"][0]["name"] = f"core-{HEAD}-attempt-2"
        self.assert_blocked(data)
        data = valid_data()
        data["runs"][0]["run_attempt"] = 2
        data["artifacts"][0]["name"] = f"core-{HEAD}-attempt-2"
        data["artifacts"][1]["name"] = (
            f"homologacao-manifesto-{HEAD}-attempt-2")
        data["manifest"]["run_attempt"] = 2
        self.assertEqual(evaluate(data)["run_attempt"], 2)

    def test_hml_t25_deployment_script_must_match_candidate(self):
        data = valid_data()
        summary = module.evaluate_evidence(
            data["context"], data["runs"], data["jobs"], data["artifacts"],
            data["manifest"], data["result_tree"], data["candidate_links"],
            data["result_links"],
            expected_deployment_script_sha256="sha256:" + "9" * 64)
        self.assertEqual(summary["deployment_script_sha256"],
                         "sha256:" + "9" * 64)
        with self.assertRaises(module.GateError):
            module.evaluate_evidence(
                data["context"], data["runs"], data["jobs"],
                data["artifacts"], data["manifest"], data["result_tree"],
                data["candidate_links"], data["result_links"],
                expected_deployment_script_sha256="sha256:" + "0" * 64)

    def test_hml_t26_receipt_results_and_migration_versions_block(self):
        for field in ("deployment_result", "migrations_result",
                      "healthcheck_result", "login_result"):
            with self.subTest(field=field):
                data = valid_data()
                data["manifest"][field] = "failure"
                self.assert_blocked(data)
        version = r"DoctrineMigrations\Version20261211115830"
        for versions in ([], [version, version], ["Version20261211115830"],
                         "nao-e-lista"):
            with self.subTest(versions=versions):
                data = valid_data()
                data["manifest"]["migration_versions"] = versions
                self.assert_blocked(data)

    def test_hml_t27_operational_identity_must_match_candidate(self):
        data = valid_data()
        summary = module.evaluate_evidence(
            data["context"], data["runs"], data["jobs"], data["artifacts"],
            data["manifest"], data["result_tree"], data["candidate_links"],
            data["result_links"],
            expected_deployment_operational_sha256="sha256:" + "c" * 64)
        self.assertEqual(summary["deployment_operational_sha256"],
                         "sha256:" + "c" * 64)
        with self.assertRaises(module.GateError):
            module.evaluate_evidence(
                data["context"], data["runs"], data["jobs"],
                data["artifacts"], data["manifest"], data["result_tree"],
                data["candidate_links"], data["result_links"],
                expected_deployment_operational_sha256="sha256:" + "0" * 64)

    def test_hml_t28_component_states_are_exact(self):
        data = valid_data()
        data["manifest"]["components"]["pwas"]["gestor"]["state"] = "preserved"
        self.assert_blocked(data)
        data = valid_data()
        data["manifest"]["components"]["core"]["image_id"] = "sha256:" + "0" * 64
        self.assert_blocked(data)

    def test_hml_t29_operational_volumes_are_distinct(self):
        data = valid_data()
        data["manifest"]["checklist_volume"] = data["manifest"]["db_volume"]
        self.assert_blocked(data)

    def test_hml_t30_gateway_and_pwas_must_be_preserved(self):
        data = valid_data()
        data["manifest"]["gateway_result"] = "failure"
        self.assert_blocked(data)
        data = valid_data()
        data["manifest"]["pwa_result"] = "success"
        self.assert_blocked(data)


if __name__ == "__main__":
    unittest.main()
