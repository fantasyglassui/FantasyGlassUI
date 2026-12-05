"""14.6 version and strict release gate; never publishes."""
import pathlib, runpy, sys
sys.argv.append('--14.6')
runpy.run_path(str(pathlib.Path(__file__).with_name('release_gate145.py')), run_name='__main__')
