"""(15.7) The translations folder as one text, in its TOC's order: Locales.lua, then Locales_<code>.lua per language.
Tools and tests that read the translations use this, so they work the same as when it was one Locales.lua."""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDER = os.path.join(ROOT, 'FantasyGlassUI_Locales')


def locale_files(folder=FOLDER):
    toc = os.path.join(folder, 'FantasyGlassUI_Locales.toc')
    # (17.0: three core folders) 17.0's words (Remastered\Languages.lua, in the same folder) are not the 16.x tables
    names = [l.strip() for l in open(toc, encoding='utf-8-sig') if l.strip().endswith('.lua') and not l.startswith(('#', 'Remastered'))]
    return [os.path.join(folder, n) for n in names]


def locales_text(folder=FOLDER):
    return '\n'.join(open(p, encoding='utf-8').read() for p in locale_files(folder))


def language_file(code, folder=FOLDER):
    """The file a language's lines live in (esMX and ptPT share esES and ptBR)."""
    code = {'esMX': 'esES', 'ptPT': 'ptBR'}.get(code, code)
    return os.path.join(folder, f'Locales_{code}.lua')
