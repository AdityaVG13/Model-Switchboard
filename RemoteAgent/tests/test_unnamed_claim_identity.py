"""Claims with no model identity must not be gated on a port-N placeholder.

A port-claim folder that carries no MODEL*/REQUEST_MODEL/SERVER_MODEL_ID hint
has no operator-asserted identity. The synthetic "port-N" name is a placeholder,
not an identity - so the health probe must accept any served OpenAI id (the
endpoint proves itself), and status must adopt the live served id as the row's
name while the server is up. A claim WITH a hint keeps strict identity matching.
"""

from __future__ import annotations

import json
import os
import stat
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

AGENT_DIR = Path(__file__).resolve().parents[1]
if str(AGENT_DIR) not in sys.path:
    sys.path.insert(0, str(AGENT_DIR))

import discovery  # noqa: E402
import model_switchboard_agent as agent  # noqa: E402


def _write_executable(path: Path, text: str = "#!/bin/sh\n") -> None:
    path.write_text(text, encoding="utf-8")
    path.chmod(path.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


class UnnamedClaimTests(unittest.TestCase):
    def test_claim_without_any_model_hint_flags_any_id(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            claim_dir = Path(tmp) / "8050"
            claim_dir.mkdir()
            _write_executable(claim_dir / "ctrl.sh")
            claims = discovery.scan_port_claim_directories(roots=[Path(tmp)], listeners=[])
            self.assertEqual(len(claims), 1)
            profile = discovery.profile_from_claim(claims[0])
            self.assertTrue(profile.healthcheck_any_id)
            self.assertNotIn("HEALTHCHECK_ANY_ID", profile.values)
            self.assertEqual(profile.request_model, "port-8050")
            self.assertEqual(profile.display_name, "Port 8050")

    def test_claim_uses_explicit_request_model_for_readiness_and_benchmark(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            claim_dir = root / "19011"
            claim_dir.mkdir()
            _write_executable(claim_dir / "launch.sh")
            weights = str(root / "DemoWeights")
            alias = "demo-chat"
            (claim_dir / "flags.env").write_text(
                f'MODEL="{weights}"\nREQUEST_MODEL={alias}\n',
                encoding="utf-8",
            )
            service = agent.AgentService(agent.AgentConfiguration(root=root, profiles_dir=root))
            profile = service.resolve_profile(f"port-{claim_dir.name}")
            self.assertEqual(profile.get("MODEL_PATH"), weights)
            self.assertEqual(profile.display_name, "DemoWeights")
            for model_id, expected_ready in ((alias, True), ("other-model", False)):
                with self.subTest(model_id=model_id):
                    body = json.dumps({"data": [{"id": model_id}]}).encode()
                    self.assertEqual(
                        service._health_from_openai_models(profile, body), (expected_ready, [model_id])
                    )
            request = agent._benchmark_chat_request(profile, {"prompt": "Hello"})
            assert isinstance(request.data, bytes)
            self.assertEqual(json.loads(request.data)["model"], alias)

    def test_external_claim_board_requires_the_configured_model_id(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            profiles = root / "profiles"
            profiles.mkdir()
            claim_port, unmanaged_port = 19011, 19012
            claim_id, unmanaged_id = f"port-{claim_port}", f"discovered-{unmanaged_port}"
            claim = root / "launch" / str(claim_port)
            claim.mkdir(parents=True)
            _write_executable(claim / "launch.sh")
            (claim / "flags.env").write_text("REQUEST_MODEL=expected-alias\n", encoding="utf-8")
            service = agent.AgentService(agent.AgentConfiguration(root=root, profiles_dir=profiles))
            listeners = [{"port": claim_port}, {"port": unmanaged_port, "command": "llama-server"}]
            benchmark_models = []

            def response(request, timeout):
                if request.full_url.endswith("/chat/completions"):
                    benchmark_models.append(json.loads(request.data)["model"])
                    payload = {"usage": {"prompt_tokens": 8, "completion_tokens": 16}}
                elif request.full_url.endswith("/health"):
                    payload = {}
                else:
                    ids = served_ids if f":{claim_port}/" in request.full_url else ["unmanaged"]
                    payload = {"data": [{"id": model_id} for model_id in ids]}
                result = mock.MagicMock()
                result.__enter__.return_value = result
                result.status = 200
                result.read.return_value = json.dumps(payload).encode()
                return result

            with (
                mock.patch.dict(os.environ, {"HOME": str(root / "home"), discovery.SCAN_ROOTS_ENV: str(claim.parent)}),
                mock.patch.object(agent, "list_listening_tcp", return_value=listeners),
                mock.patch.object(agent, "port_is_listening", return_value=True),
                mock.patch.object(discovery, "port_is_listening", return_value=True),
                mock.patch.object(agent, "urlopen_no_redirect", side_effect=response),
                mock.patch.object(discovery, "urlopen_no_redirect", side_effect=response),
            ):
                for served_ids, ready in ((["wrong-model"], False), ([], False), (["expected-alias"], True)):
                    with self.subTest(served_ids=served_ids):
                        rows = {row["profile"]: row for row in service.status_payload()["statuses"]}
                        external_claim = rows[claim_id]
                        self.assertEqual(external_claim["request_model"], "expected-alias")
                        self.assertEqual(external_claim["server_ids"], served_ids)
                        self.assertEqual(external_claim["ready"], ready)
                        self.assertTrue(rows[unmanaged_id]["ready"])
                with mock.patch.object(agent, "DISCOVERY_PROBE_BUDGET", 1):
                    rows = {row["profile"]: row for row in service.status_payload()["statuses"]}
                    self.assertTrue(rows[claim_id]["ready"])
                    self.assertFalse(rows[unmanaged_id]["ready"])
                with self.assertRaises(agent.ProfileNotFoundError):
                    service.start(unmanaged_id)
                for name in (unmanaged_id, f"port-{unmanaged_port}"):
                    with self.assertRaises(agent.ProfileNotFoundError):
                        service.start_benchmark(profiles=[name])

                with (
                    mock.patch.object(agent.threading.Thread, "start", autospec=True, side_effect=lambda thread: thread.run()),
                    mock.patch.object(service, "switch_profile", side_effect=AssertionError("ready model was switched")),
                    mock.patch.object(service, "stop", side_effect=AssertionError("ready model was stopped")),
                ):
                    service.start_benchmark(profiles=[claim_id])
                latest = json.loads(service._benchmark_latest_json().read_text(encoding="utf-8"))
                self.assertEqual(latest["profiles"], [claim_id])
                report, = latest["benchmarks"]
                self.assertEqual(report["profile"], claim_id)
                self.assertEqual(benchmark_models, ["expected-alias", "expected-alias"])
                self.assertGreater(report["averages"]["e2e_tokens_per_sec"], 0)

    def test_gguf_model_file_infers_llamacpp_runtime(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            claim_dir = Path(tmp) / "8038"
            claim_dir.mkdir()
            _write_executable(claim_dir / "launch.sh")
            (claim_dir / "flags.env").write_text(
                "MODEL_FILE=/data/models/jackrong/DeepSeek-Q8_0.gguf\n",
                encoding="utf-8",
            )
            claims = discovery.scan_port_claim_directories(roots=[Path(tmp)], listeners=[])
            self.assertEqual(len(claims), 1)
            self.assertEqual(claims[0]["runtime_hint"], "llama.cpp")

    def test_server_model_id_flag_is_carried(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            claim_dir = Path(tmp) / "8051"
            claim_dir.mkdir()
            _write_executable(claim_dir / "ctrl.sh")
            (claim_dir / "flags.env").write_text(
                "MODEL_DIR=/data/models/Qwen/Qwen3.8-27B\nSERVER_MODEL_ID=balesh-parent-A\n",
                encoding="utf-8",
            )
            claims = discovery.scan_port_claim_directories(roots=[Path(tmp)], listeners=[])
            self.assertEqual(len(claims), 1)
            profile = discovery.profile_from_claim(claims[0])
            self.assertNotIn("HEALTHCHECK_ANY_ID", profile.values)
            self.assertEqual(profile.server_model_id, "balesh-parent-A")


class ClaimRuntimeFromLauncherTests(unittest.TestCase):
    """A claim names its runtime by what its launcher execs, not by a list of
    famous flag names. The exec target (flags.env variables expanded) is
    matched against known runtimes; an unrecognized server binary becomes its
    own runtime id instead of "unknown"; a container/interpreter wrapper with
    no recognizable server stays unknown rather than being named "docker"."""

    def _runtime_hint(self, launch: str, flags: str = "") -> str:
        with tempfile.TemporaryDirectory() as tmp:
            claim_dir = Path(tmp) / "8040"
            claim_dir.mkdir()
            _write_executable(claim_dir / "launch.sh", launch)
            if flags:
                (claim_dir / "flags.env").write_text(flags, encoding="utf-8")
            claims = discovery.scan_port_claim_directories(roots=[Path(tmp)], listeners=[])
            self.assertEqual(len(claims), 1)
            return claims[0]["runtime_hint"]

    def test_exec_variable_resolves_through_flags_env(self) -> None:
        launch = '#!/usr/bin/env bash\nsource "$DIR/flags.env"\nexec "$VLLM" serve "$MODEL" \\\n  --port "$PORT"\n'
        self.assertEqual(self._runtime_hint(launch, "VLLM=/data/venvs/vllm/bin/vllm\n"), "vllm")
        braced = '#!/bin/sh\nexec "${VLLM_SERVER}" --model "$MODEL"\n'
        flags = "VLLM_SERVER=/data/builds/fork/examples/vllm-server\n"
        self.assertEqual(self._runtime_hint(braced, flags), "vllm")

    def test_unrecognized_server_binary_becomes_its_own_runtime(self) -> None:
        launch = '#!/bin/sh\nexec "${SERVER}" --port 8040\n'
        self.assertEqual(self._runtime_hint(launch, "SERVER=/opt/zeta/bin/Zeta_Serve\n"), "zeta-serve")

    def test_python_module_launch_uses_module_hint(self) -> None:
        launch = "#!/bin/sh\nexec /usr/bin/python3 -m sglang.launch_server --port 8040\n"
        self.assertEqual(self._runtime_hint(launch), "sglang")

    def test_wrapper_without_known_server_stays_unknown(self) -> None:
        self.assertEqual(self._runtime_hint("#!/bin/sh\nexec docker run --gpus all img:1\n"), "unknown")
        self.assertEqual(self._runtime_hint("#!/bin/sh\necho no exec here\n"), "unknown")

    def _claim(self, launch: str, flags: str = "") -> dict:
        with tempfile.TemporaryDirectory() as tmp:
            claim_dir = Path(tmp) / "8070"
            claim_dir.mkdir()
            _write_executable(claim_dir / "launch.sh", launch)
            if flags:
                (claim_dir / "flags.env").write_text(flags, encoding="utf-8")
            claims = discovery.scan_port_claim_directories(roots=[Path(tmp)], listeners=[])
            self.assertEqual(len(claims), 1)
            return claims[0]

    _DOCKER = (
        "#!/usr/bin/env bash\nexec 9>>/tmp/gpu.lock\n"
        'docker run --name "$CONTAINER" --gpus all --ipc=host --network host \\\n'
        '    -e A=1 -v "$SOURCE:$SOURCE:ro" --rm -it "$IMAGE" serve "$MODEL" \\\n'
        '    --port "$PORT"\n'
    )

    def test_container_launch_is_named_after_its_image(self) -> None:
        claim = self._claim(self._DOCKER, "IMAGE=ghcr.io/acme/zeta-serve:0.6.1\n")
        self.assertEqual(claim["runtime_hint"], "zeta-serve")

    def test_launcher_claim_is_labelled_by_the_program_it_runs(self) -> None:
        claim = self._claim(self._DOCKER, "RUNTIME=command\nIMAGE=tensorfold-spark:0.6.1-8070\n")
        self.assertEqual(claim["runtime_hint"], "command")
        self.assertEqual(discovery.profile_from_claim(claim).runtime_spec[0], "tensorfold-spark")
        named = self._claim(self._DOCKER, "RUNTIME=command\nRUNTIME_LABEL=TensorFold\nIMAGE=tf:1\n")
        self.assertEqual(discovery.profile_from_claim(named).runtime_spec[0], "TensorFold")
        # An image the launcher never defines cannot name anything.
        unresolved = self._claim(self._DOCKER, "RUNTIME=command\n")
        self.assertEqual(discovery.profile_from_claim(unresolved).runtime_spec[0], "Custom")

    def test_explicit_runtime_flag_still_wins(self) -> None:
        launch = '#!/bin/sh\nexec "$VLLM" serve m\n'
        flags = "RUNTIME=command\nVLLM=/data/venvs/vllm/bin/vllm\n"
        self.assertEqual(self._runtime_hint(launch, flags), "command")


class LauncherRuntimeLabelTests(unittest.TestCase):
    """Mirror of the Mac controller's RuntimeCatalog.displayLabel: a launcher
    profile is labelled by the program it runs; scripts, interpreters and
    containers fall back to "Custom"; RUNTIME_LABEL always wins."""

    def _label(self, **values: str) -> str:
        base = {"REQUEST_MODEL": "m", "PORT": "8081", "RUNTIME": "custom"}
        return agent.Profile(name="p", values={**base, **values}).runtime_spec[0]

    def test_label_resolution(self) -> None:
        self.assertEqual(
            self._label(START_COMMAND="exec /usr/bin/env TF=1 /home/a/.local/bin/tensorfold serve /m"),
            "tensorfold",
        )
        self.assertEqual(self._label(SERVER_BIN="~/bin/zeta-serve", START_COMMAND="./run.sh"), "zeta-serve")
        self.assertEqual(self._label(START_COMMAND="/data/launch/8070/launch.sh"), "Custom")
        self.assertEqual(self._label(START_COMMAND="python3 -m my_server"), "Custom")
        self.assertEqual(self._label(START_COMMAND="tensorfold serve", RUNTIME_LABEL="TensorFold"), "TensorFold")
        self.assertEqual(self._label(RUNTIME="llama.cpp"), "llama.cpp")


class AnyIdHealthTests(unittest.TestCase):
    MODELS_BODY = b'{"object":"list","data":[{"id":"balesh-parent-A"}]}'

    class _FakeResponse:
        def __init__(self, body: bytes) -> None:
            self._body = body

        def read(self) -> bytes:
            return self._body

        def __enter__(self) -> "AnyIdHealthTests._FakeResponse":
            return self

        def __exit__(self, *args: object) -> bool:
            return False

    def _service(self, root: Path) -> agent.AgentService:
        profiles = root / "profiles"
        profiles.mkdir(parents=True, exist_ok=True)
        return agent.AgentService(
            agent.AgentConfiguration(root=root, profiles_dir=profiles)
        )

    def test_any_id_profile_ready_when_served_list_is_nonempty(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            service = self._service(Path(tmp))
            profile = agent.Profile(
                name="port-8050",
                values={"REQUEST_MODEL": "port-8050", "PORT": "8050", "HEALTHCHECK_ANY_ID": "1"},
            )
            with mock.patch.object(
                agent, "urlopen_no_redirect", lambda request, timeout: self._FakeResponse(self.MODELS_BODY)
            ):
                ready, ids = service._probe_health(profile)
            self.assertTrue(ready)
            self.assertEqual(ids, ["balesh-parent-A"])

    def test_named_profile_still_requires_id_match(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            service = self._service(Path(tmp))
            profile = agent.Profile(
                name="port-8050",
                values={
                    "REQUEST_MODEL": "port-8050",
                    "PORT": "8050",
                    "HEALTHCHECK_EXPECT_ID": "some-other-model",
                },
            )
            with mock.patch.object(
                agent, "urlopen_no_redirect", lambda request, timeout: self._FakeResponse(self.MODELS_BODY)
            ):
                ready, ids = service._probe_health(profile)
            self.assertFalse(ready)
            self.assertEqual(ids, ["balesh-parent-A"])


class UnnamedStatusAdoptionTests(unittest.TestCase):
    def _service(self, root: Path) -> agent.AgentService:
        profiles = root / "profiles"
        profiles.mkdir(parents=True, exist_ok=True)
        return agent.AgentService(
            agent.AgentConfiguration(root=root, profiles_dir=profiles)
        )

    def test_status_adopts_live_served_id_for_unnamed_claim(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            service = self._service(Path(tmp))
            profile = agent.Profile(
                name="port-8050",
                values={"REQUEST_MODEL": "port-8050", "PORT": "8050", "HEALTHCHECK_ANY_ID": "1"},
            )
            with (
                mock.patch.object(service, "_probe_health", return_value=(True, ["balesh-parent-A"])),
                mock.patch.object(service, "_read_pid", return_value=None),
            ):
                payload = service.status(profile, allow_port_fallback=False, listeners=[])
            self.assertEqual(payload["profile"], "port-8050")
            self.assertEqual(payload["request_model"], "port-8050")
            self.assertEqual(payload["server_model_id"], "port-8050")
            self.assertEqual(payload["display_name"], "balesh-parent-A")

    def test_status_keeps_asserted_identity_for_named_claim(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            service = self._service(Path(tmp))
            profile = agent.Profile(
                name="port-8040",
                values={"REQUEST_MODEL": "Intern-S2-Mobius-FP8", "PORT": "8040"},
            )
            with (
                mock.patch.object(service, "_probe_health", return_value=(True, ["Intern-S2-Mobius-FP8"])),
                mock.patch.object(service, "_read_pid", return_value=None),
            ):
                payload = service.status(profile, allow_port_fallback=False, listeners=[])
            self.assertEqual(payload["request_model"], "Intern-S2-Mobius-FP8")
            self.assertEqual(payload["display_name"], "Intern-S2-Mobius-FP8")


if __name__ == "__main__":
    unittest.main()
