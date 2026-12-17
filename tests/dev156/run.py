# The owner's 15.6 contract tests (from the Refinement DEV04 developer package), run from the repo root.
import pathlib, io, contextlib, sys, os
from lupa import LuaRuntime
root = pathlib.Path(__file__).resolve().parents[2]; os.chdir(root)
bad = []
for p in sorted(pathlib.Path('tests/dev156').glob('*.lua')):
    try:
        out = io.StringIO()
        with contextlib.redirect_stdout(out): LuaRuntime(unpack_returned_tuples=True).execute(p.read_text(encoding='utf-8'))
    except Exception as e:
        bad.append(f"{p.name}: {str(e).splitlines()[0]}")
print(f"15.6 contracts: {len(list(pathlib.Path('tests/dev156').glob('*.lua')))} files, {len(bad)} failed")
for b in bad: print("FAIL", b)
sys.exit(1 if bad else 0)
