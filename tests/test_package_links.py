"""(15.7) .github/package.sh: a pack project CurseForge hasn't approved yet is left out of the optional links and
the upload tried again; any other failure is passed on."""
import os, subprocess, tempfile, textwrap
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FAKE = textwrap.dedent('''
    while [ $# -gt 0 ]; do [ "$1" = "-m" ] && meta="$2"; shift; done
    for s in $PENDING; do
      if grep -qE "^ *- *$s *$" "$meta"; then echo '{"errorMessage":"Invalid slug in project relations: \\\\u0027'$s'\\\\u0027 does not exist"}'; exit 1; fi
    done
    echo LINKS; sed -n '/optional-dependencies/,$p' "$meta"; exit 0
''')


def run(pending, meta='.pkgmeta', script=FAKE):
    with tempfile.NamedTemporaryFile('w', suffix='.sh', delete=False) as f:
        f.write(script)
    try:
        p = subprocess.run(['bash', '.github/package.sh', f.name, meta, '-n', 'x'], cwd=ROOT, capture_output=True,
                           text=True, env=dict(os.environ, PENDING=pending, GITHUB_STEP_SUMMARY=os.devnull))
        return p.returncode, p.stdout.split('LINKS', 1)[-1].split('::notice::', 1)[0]
    finally:
        os.unlink(f.name)


def test_pending_links_are_dropped_and_the_rest_kept():
    code, links = run('fantasy-glass-ui-planner fantasy-glass-ui-analytics')
    assert code == 0
    assert 'fantasy-glass-ui-gold' in links and 'fantasy-glass-ui-workbench' in links
    assert 'fantasy-glass-ui-planner' not in links and 'fantasy-glass-ui-analytics' not in links


def test_all_approved_keeps_every_link():
    code, links = run('')
    assert code == 0 and all(f'fantasy-glass-ui-{p}' in links for p in ('planner', 'gold', 'analytics', 'workbench'))


def test_gold_uploads_without_planner_while_it_is_in_review():
    code, links = run('fantasy-glass-ui-planner', '.pkgmeta-gold')
    assert code == 0 and 'planner' not in links and 'optional-dependencies' not in links


def test_any_other_failure_is_passed_on():
    code, _ = run('', script='echo broke; exit 1\n')
    assert code == 1
