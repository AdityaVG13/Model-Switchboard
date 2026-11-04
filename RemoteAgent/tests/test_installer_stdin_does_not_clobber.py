"""Mac Update runs the installer via `bash -s`; leftover $PWD files must not win."""

from __future__ import annotations

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

AGENT_DIR = Path(__file__).resolve().parents[1]


class InstallerStdinTests(unittest.TestCase):
    def test_stdin_install_keeps_pushed_modules_over_home_leftovers(self) -> None:
        installer = (AGENT_DIR / "install-remote-agent.sh").read_text(encoding="utf-8")
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "home"
            home.mkdir()
            install_root = home / ".local/share/model-switchboard-agent"
            install_root.mkdir(parents=True)
            (home / ".local/bin").mkdir(parents=True)
            for name in ("agent_core.py", "discovery.py", "model_switchboard_agent.py"):
                shutil.copy(AGENT_DIR / name, install_root / name)
            (home / "agent_core.py").write_text("# LEFTOVER_CLOBBER\n", encoding="utf-8")

            fake_bin = Path(tmp) / "bin"
            fake_bin.mkdir()
            systemctl = fake_bin / "systemctl"
            systemctl.write_text("#!/bin/sh\nexit 1\n", encoding="utf-8")
            systemctl.chmod(0o755)

            env = os.environ.copy()
            env["HOME"] = str(home)
            env["PATH"] = f"{fake_bin}{os.pathsep}{env.get('PATH', '')}"
            env.pop("XDG_RUNTIME_DIR", None)

            result = subprocess.run(
                ["bash", "-s", "--", "--port", "8877"],
                input=installer,
                cwd=str(home),
                env=env,
                capture_output=True,
                text=True,
                timeout=30,
                check=False,
            )
            self.assertEqual(
                result.returncode,
                0,
                msg=result.stderr + result.stdout,
            )
            core = (install_root / "agent_core.py").read_text(encoding="utf-8")
            self.assertNotIn("LEFTOVER_CLOBBER", core)
            self.assertIn("def path_is_regular_file", core)



class InstallerUpgradeTests(unittest.TestCase):
    """Mac Update passes --upgrade: replace the code, keep how the agent runs.

    The Mac always sends its own bind flags (--tailscale for direct gateways,
    loopback for SSH ones). Without --upgrade semantics an Update silently
    rebinds a LAN (--unsafe-bind) or unauthenticated install, minting a new
    token or moving the listener off the address the Mac talks to.
    """

    def _home(self, tmp: str) -> tuple[Path, Path, Path]:
        home = Path(tmp) / "home"
        install_root = home / ".local/share/model-switchboard-agent"
        install_root.mkdir(parents=True)
        (home / ".local/bin").mkdir(parents=True)
        for name in ("agent_core.py", "discovery.py", "model_switchboard_agent.py"):
            shutil.copy(AGENT_DIR / name, install_root / name)
        fake_bin = Path(tmp) / "bin"
        fake_bin.mkdir()
        return home, install_root, fake_bin

    def _stub(self, path: Path, body: str) -> None:
        path.write_text("#!/bin/sh\n" + body, encoding="utf-8")
        path.chmod(0o755)

    def _run(self, home: Path, fake_bin: Path, args: list[str]) -> subprocess.CompletedProcess[str]:
        env = os.environ.copy()
        env["HOME"] = str(home)
        env["PATH"] = f"{fake_bin}{os.pathsep}{env.get('PATH', '')}"
        env.pop("XDG_RUNTIME_DIR", None)
        return subprocess.run(
            ["bash", "-s", "--", *args],
            input=(AGENT_DIR / "install-remote-agent.sh").read_text(encoding="utf-8"),
            cwd=str(home),
            env=env,
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )

    def test_upgrade_keeps_existing_systemd_serve_flags(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home, _, fake_bin = self._home(tmp)
            calls = Path(tmp) / "systemctl.calls"
            self._stub(fake_bin / "systemctl", f'echo "$*" >> "{calls}"\nexit 0\n')
            self._stub(fake_bin / "loginctl", "exit 0\n")
            self._stub(fake_bin / "curl", 'printf 200\n')
            token = Path(tmp) / "lan.token"
            token.write_text("lan-token-0123456789abcdef\n", encoding="utf-8")
            unit = home / ".config/systemd/user/model-switchboard-agent.service"
            unit.parent.mkdir(parents=True)
            existing = f"--port 9100 --unsafe-bind 0.0.0.0 --auth-token-file {token}"
            unit.write_text(
                f"[Service]\nExecStart={home}/.local/bin/model-switchboard-agent serve {existing}\n",
                encoding="utf-8",
            )

            result = self._run(home, fake_bin, ["--port", "8877", "--tailscale", "--upgrade"])

            self.assertEqual(result.returncode, 0, msg=result.stderr + result.stdout)
            self.assertIn(f"serve {existing}\n", unit.read_text(encoding="utf-8"))
            self.assertIn("restart model-switchboard-agent.service", calls.read_text(encoding="utf-8"))
            self.assertIn("AUTH_TOKEN=lan-token-0123456789abcdef", result.stdout)
            self.assertFalse((home / ".config/model-switchboard-agent.token").exists())

    def test_upgrade_restarts_a_manually_started_agent_with_its_flags(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home, install_root, fake_bin = self._home(tmp)
            self._stub(fake_bin / "systemctl", "exit 1\n")
            self._stub(fake_bin / "curl", 'printf 200\n')
            # Stand-in for the old agent: same argv shape as a nohup'd agent.
            old = subprocess.Popen(
                ["bash", "-c", f'exec -a "python3 {install_root}/model_switchboard_agent.py --root {install_root} serve --port 9200" sleep 60'],
            )
            try:
                result = self._run(home, fake_bin, ["--port", "8877", "--upgrade"])
                self.assertEqual(result.returncode, 0, msg=result.stderr + result.stdout)
                # Old process stopped; the new code serves with the old flags.
                self.assertIsNotNone(old.wait(timeout=10))
                relaunched = subprocess.run(
                    ["pgrep", "-f", f"{install_root}.* serve --port 9200"],
                    capture_output=True, text=True, check=False,
                )
                self.assertTrue(relaunched.stdout.strip(), msg=result.stdout + result.stderr)
            finally:
                if old.poll() is None:
                    old.kill()
                subprocess.run(["pkill", "-f", str(home)], check=False)


if __name__ == "__main__":
    unittest.main()
