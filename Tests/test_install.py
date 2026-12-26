"""Ensaia install.sh em uma pasta temporária, com o Hammerspoon fingido."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

PROJECT = Path(__file__).resolve().parents[1]


class Install(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name) / "pasta com espaço"
        self.project, self.folder, self.log = root / "projeto", root / "hammerspoon", root / "calls.txt"
        (self.project / "Tests").mkdir(parents=True)
        shutil.copy(PROJECT / "install.sh", self.project)
        self.write(self.project / "bkp_init.lua", "-- versão 1\n")
        self.set_test("")
        for command in (["init", "-q"], ["add", "."], ["-c", "user.name=Demo", "-c", "user.email=demo@example.invalid",
                                                       "-c", "commit.gpgsign=false", "commit", "-qm", "1"]):
            subprocess.run(["git", *command], cwd=self.project, check=True)
        self.write(self.project / "bkp_init.lua", "-- versão 2\n")
        # O processo aberto é o arquivo running: pkill o apaga e open o cria.
        self.running = root / "running"
        self.running.touch()
        tools = root / "bin"
        tools.mkdir()
        for name, action in (("pgrep", f'test -e "{self.running}"'), ("pkill", f'rm "{self.running}"'),
                             ("open", f'touch "{self.running}"')):
            self.write(tools / name, f'#!/bin/bash\n[[ {name} == pgrep ]] || echo "{name} $*" >> "{self.log}"\n{action}\n')
            (tools / name).chmod(0o755)
        self.path = f"{tools}:{os.environ['PATH']}"

    def write(self, path, text):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def set_test(self, failure):
        self.write(self.project / "Tests/run.py", f"raise SystemExit({failure!r} or 0)")

    def install(self, *options):
        return subprocess.run([str(self.project / "install.sh"), *options], capture_output=True, text=True, timeout=30,
                              env={**os.environ, "PATH": self.path, "HAMMERSPOON_DIR": str(self.folder)})

    def files(self):
        return {f.name: f.read_text() for f in self.folder.iterdir()} if self.folder.exists() else {}

    def test_older_version_is_replaced_and_kept(self):
        self.write(self.folder / "init.lua", "-- versão 1\n")
        result = self.install()
        self.assertEqual(result.returncode, 0, result.stderr)
        files = self.files()
        self.assertEqual(files.pop("init.lua"), "-- versão 2\n")
        (name, content), = files.items()
        self.assertRegex(name, r"^init-\d{8}-\d{6}\.lua$")
        self.assertEqual(content, "-- versão 1\n")
        self.assertIn(name, result.stdout)
        self.assertEqual(self.log.read_text(), "pkill -x Hammerspoon\nopen -g -a Hammerspoon\n")
        self.assertIn("Nada mudou", self.install().stdout)
        self.assertEqual(len(self.files()), 2)

    def test_first_install(self):
        self.running.unlink()
        self.assertEqual(self.install().returncode, 0)
        self.assertEqual(self.files(), {"init.lua": "-- versão 2\n"})
        self.assertEqual(self.log.read_text(), "open -g -a Hammerspoon\n")

    def test_unknown_configuration_needs_replace(self):
        self.write(self.folder / "init.lua", "-- feita à mão\n")
        self.assertEqual(self.install().returncode, 3)
        self.assertEqual(self.files(), {"init.lua": "-- feita à mão\n"})
        self.assertEqual(self.install("--replace").returncode, 0)
        self.assertEqual(sorted(self.files().values()), ["-- feita à mão\n", "-- versão 2\n"])

    def test_nothing_changes_without_a_passing_test_or_with_check(self):
        self.write(self.folder / "init.lua", "-- versão 1\n")
        self.assertIn("versão anterior", self.install("--check").stdout)
        self.set_test("falhou")
        self.assertEqual(self.install().returncode, 4)
        self.assertEqual(self.install("--errada").returncode, 2)
        self.assertEqual(self.files(), {"init.lua": "-- versão 1\n"})
        self.assertFalse(self.log.exists())


if __name__ == "__main__":
    unittest.main()
