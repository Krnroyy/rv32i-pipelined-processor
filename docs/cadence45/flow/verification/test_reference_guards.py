"""License-free regression of wrapper guards; mocks are not Cadence evidence."""
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
PASS = "PASS: basic RV32I smoke test; 37 instructions retired; illegal stop checked"


class ReferenceGuards(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.bin = self.root / "bin"
        self.bin.mkdir()
        (self.root / "reports").mkdir()
        self.gds = self.root / "design.gds"
        self.gds.write_bytes(b"mock design")
        self.deck = self.root / "rules"
        self.deck.touch()
        self.env = dict(os.environ, PATH=str(self.bin) + ":" + os.environ["PATH"],
                        RUN=str(self.root), REPO_ROOT=str(self.root), LIB44=str(self.root),
                        OUT=str(self.root), PVS_DRC_RULE=str(self.deck))

    def mock(self, name, code):
        path = self.bin / name
        path.write_text("#!/usr/bin/env bash\nset -eu\n" + code + "\n")
        path.chmod(0o755)

    def run_script(self, name, *args):
        return subprocess.run(["bash", str(HERE / name), *map(str, args)],
                              env=self.env, cwd=self.root,
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)

    def test_lvs_rejects_partial_count_override(self):
        env = dict(self.env, LVS=str(self.root), LVS_EXPECTED_INSTANCES="100")
        env.pop("LVS_EXPECTED_FILLERS", None)
        result = subprocess.run(["python3", str(HERE / "create_lvs_cdl.py")],
                                env=env, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Set both LVS_EXPECTED_INSTANCES and LVS_EXPECTED_FILLERS", result.stdout)

    def test_lvs_rejects_optimized_python(self):
        env = dict(self.env, LVS=str(self.root))
        result = subprocess.run(["python3", "-O", str(HERE / "create_lvs_cdl.py")],
                                env=env, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("validation assertions must be enabled", result.stdout)

    def test_smoke_accepts_expected_pass(self):
        self.mock("xrun", "echo '" + PASS + "'")
        self.assertEqual(self.run_script("run_smoke.sh").returncode, 0)

    def test_smoke_rejects_pass_and_fail(self):
        self.mock("xrun", "echo 'FAIL: mock failure'; echo '" + PASS + "'")
        self.assertNotEqual(self.run_script("run_smoke.sh").returncode, 0)

    def test_smoke_rejects_missing_pass(self):
        self.mock("xrun", "echo 'simulation ended'")
        self.assertNotEqual(self.run_script("run_smoke.sh").returncode, 0)

    def test_smoke_rejects_simulator_error(self):
        self.mock("xrun", "echo '" + PASS + "'; exit 2")
        self.assertNotEqual(self.run_script("run_smoke.sh").returncode, 0)

    def drc_mock(self, count, finished=True, change=False):
        code = """while [[ $# -gt 0 ]]; do
  case "$1" in
    -log) log="$2"; shift 2 ;;
    -gds) gds="$2"; shift 2 ;;
    *) shift ;;
  esac
done
"""
        if change:
            code += 'echo changed >> "$gds"\n'
        code += 'printf "%s\\n" "Total DRC RuleChecks : 572" "Total DRC Results : %s (%s)" > "$log"\n' % ("%s", count, count)
        if finished:
            code += 'echo "Design Rule Check Finished Normally" >> "$log"\n'
        self.mock("pvs", code)

    def test_drc_records_exact_hash_and_accepts_relative_path(self):
        self.drc_mock(0)
        result = self.run_script("run_drc.sh", self.gds.name)
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(Path(str(self.gds) + ".drc.sha256").read_text().strip(),
                         hashlib.sha256(self.gds.read_bytes()).hexdigest())

    def test_drc_rejects_violations_and_invalidates_previous_hash(self):
        checksum = Path(str(self.gds) + ".drc.sha256")
        checksum.write_text("stale")
        self.drc_mock(1)
        self.assertNotEqual(self.run_script("run_drc.sh", self.gds).returncode, 0)
        self.assertFalse(checksum.exists())

    def test_drc_requires_normal_completion(self):
        self.drc_mock(0, finished=False)
        self.assertNotEqual(self.run_script("run_drc.sh", self.gds).returncode, 0)
        self.assertFalse(Path(str(self.gds) + ".drc.sha256").exists())

    def test_drc_rejects_changed_input(self):
        self.drc_mock(0, change=True)
        self.assertNotEqual(self.run_script("run_drc.sh", self.gds).returncode, 0)
        self.assertFalse(Path(str(self.gds) + ".drc.sha256").exists())


if __name__ == "__main__":
    unittest.main()
