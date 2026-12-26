import subprocess
import sys
from pathlib import Path
import unittest


class Audio(unittest.TestCase):
    def test_simulated_outputs(self):
        """Cada execução precisa de um Lua novo, por isso run.py roda em outro processo."""
        run = Path(__file__).with_name("run.py")
        result = subprocess.run([sys.executable, "-IB", str(run)], capture_output=True, text=True, timeout=30)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(result.stdout.startswith("OK"), result.stdout)


if __name__ == "__main__":
    unittest.main()
