"""A standalone smoke shard run must fail closed on reported errors or warnings."""
import importlib.util
from pathlib import Path

def module():
    path = Path(__file__).with_name("smoke_shards.py")
    spec = importlib.util.spec_from_file_location("smoke_shards", path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m

def test_shard_report_exit_status(monkeypatch):
    m = module()
    for code, error, warning, expected in [
        (0, "no errors", "none", 0),
        (0, "broken", "none", 1),
        (0, "no errors", "guard printed a warning", 1),
        (1, "no errors", "none", 1),
    ]:
        def fake(mode, at, parts, timeout):
            out = f"syntax: all 357 files OK\nerrors: {error}\nin-game error messages that would print: {warning}\n"
            return mode, at, code, out, 0
        monkeypatch.setattr(m, "run_part", fake)
        assert m.main(["--parts", "1", "--jobs", "1"]) == expected

def test_shard_missing_result_is_failure(monkeypatch):
    m = module()
    monkeypatch.setattr(m, "run_part", lambda mode, at, parts, timeout: (mode, at, -1, "TIMED OUT", 0))
    assert m.main(["--parts", "1", "--jobs", "1"]) == 1
