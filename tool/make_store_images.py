import sys,os
_HERE=os.path.dirname(os.path.abspath(__file__))
R=os.path.dirname(_HERE)
sys.path.insert(0,_HERE)
from frame_lib import *
pal=dict(bg1=(20,28,33),bg2=(84,110,122),accent=(255,179,0),fg=(255,255,255),fg2=(226,234,238))
B=f'{R}/assets/fonts/almarai/Almarai-ExtraBold.ttf'; Rg=f'{R}/assets/fonts/almarai/Almarai-Regular.ttf'
LB=f'{R}/assets/fonts/ubuntu/Ubuntu-Bold.ttf'; LR=f'{R}/assets/fonts/ubuntu/Ubuntu-Regular.ttf'
S=f'{R}/test/screenshots'
files=['01_home','02_quiz_answered','06_series7_options','04_exam','07_practice','05_stats','09_search','08_dark_quiz']
import importlib.util as _ilu
_spec = _ilu.spec_from_file_location(
    "set_config", os.path.join(R, "store", "screenshots", "tools", "set_config.py"))
_cfg = _ilu.module_from_spec(_spec)
_spec.loader.exec_module(_cfg)
caps = {k: list(v) for k, v in _cfg.CAPTIONS.items()}


def refuse_claims():
    """Run the fleet's copy gates before drawing anything.

    Refuses rather than skipping when the sheet is not importable: a gate that
    silently skips is how a free claim shipped in another app's art.
    """
    sheet = os.environ.get("SHEET_DIR") or os.path.abspath(
        os.path.join(R, "..", "roidnet-workflows", "store-sheet"))
    if os.path.isdir(os.path.join(sheet, "store-sheet")):
        sheet = os.path.join(sheet, "store-sheet")
    if not os.path.isdir(os.path.join(sheet, "sheet")):
        raise SystemExit("copy gates not importable: set SHEET_DIR to a "
                         "roidnet-workflows checkout (looked in %s)" % sheet)
    sys.path.insert(0, sheet)
    from sheet import gates
    bad = gates.no_price_claims(_cfg.as_frames()) or []
    if bad:
        for x in (bad if isinstance(bad, (list, tuple)) else [bad]):
            print("REFUSED:", x)
        raise SystemExit(1)
    print("copy gates: clean")

refuse_claims()
ft = _cfg.FEATURE
# Only the locales this listing actually publishes. tr-TR was pulled on
# purpose (a US securities exam with no Turkish market), so the compositor must
# not invent art for it: files for a locale nobody ships get found later and
# mistaken for something meant to be there.
PUBLISHED = ('en-US', 'ar')
for loc in PUBLISHED:
    rtl=loc=='ar'; od=f'{R}/fastlane/metadata/android/{loc}/images'
    if os.path.isdir(od+'/phoneScreenshots'):
        for f in os.listdir(od+'/phoneScreenshots'):
            if '_' in f: os.remove(od+'/phoneScreenshots/'+f)
    os.makedirs(od+'/phoneScreenshots',exist_ok=True)
    src=f'{S}/ar' if loc=='ar' else S
    for i,(f,(t,s)) in enumerate(zip(files,caps[loc]),1):
        frame(f'{src}/{f}.png',t,s,f'{od}/phoneScreenshots/{i:02d}.png',pal,B if rtl else LB,Rg if rtl else LR,rtl=rtl,lang='ar' if rtl else None,crop_top=0)
    feature(f'{R}/assets/icon/icon.png',ft[loc][0],ft[loc][1],[f'{src}/01_home.png',f'{src}/02_quiz_answered.png'],f'{od}/featureGraphic.png',pal,B if rtl else LB,Rg if rtl else LR,rtl=rtl,lang='ar' if rtl else None)
