from pathlib import Path
import plistlib
root=Path(__file__).resolve().parents[1]
addon=root/'Addons/HaogeSpringTwelveSnapper'
def fail(msg): raise SystemExit('FAIL: '+msg)
def read_plist(p):
    with p.open('rb') as f: return plistlib.load(f)
settings=read_plist(root/'HaogeSpringTwelvePrefs/Resources/HaogeSpringTwelveRoot.plist')
entries=[x for x in settings['items'] if x.get('label')=='区域截图']
if len(entries)!=1 or entries[0].get('detail')!='Snapper4RootListController': fail('Settings Collection root link')
page=read_plist(root/'HaogeSpringTwelvePrefs/Resources/Root.plist')
labels=[x.get('label') for x in page['items']]
if page.get('title')!='区域截图' or '选择自定义图标' in labels: fail('screenshot settings page/icon removal')
ai=read_plist(root/'HaogeSpringTwelvePrefs/Resources/AIServiceSettings.plist')
ailabels=[x.get('label') for x in ai['items']]
if not {'编辑 AI 互译提示词','编辑 AI 问答提示词','文字识别 (OCR)'} <= set(ailabels): fail('AI/OCR settings missing')
if any('翻译方式'==x or x in ('翻译引擎','Sileo 长按翻译') for x in ailabels): fail('ordinary/Sileo translation still in settings')
entry=(addon/'Sources/Snapper4Entry.m').read_text()
if 'initWithToolIndex:0' not in entry or 'initWithToolIndex:1' not in entry or 'AxsTranslatePlugin' in entry or 'AxsSileoTranslate' in entry: fail('plugin registration range')
alltext='\n'.join(p.read_text(errors='ignore') for p in addon.rglob('*') if p.is_file() and p.suffix in ('.m','.h','.plist'))
for token in ('AxsTranslatePlugin','AxsTranslateEngine','AxsSnapper4Translator','AxsSileoTranslate','AxsSileoGestureTarget','iconThemeFolder','diyicon','BaiduTranslateAppID'):
    if token in alltext: fail('removed feature reference '+token)
resources=root/'layout/Library/Application Support/Snapper4/Snapper4Resources.bundle'
if (resources/'diyicon').exists(): fail('custom icon themes packaged')
for asset in ('huyi@3x.png','long@3x.png','ocr@3x.png','tag@3x.png','url@3x.png'):
    if not (resources/asset).is_file(): fail('default icon missing '+asset)
make=(root/'Makefile').read_text()
if 'HaogeSpringTwelveSnapper_FILES' not in make or 'TWEAK_NAME = HaogeSpringTwelve\nTWEAK_NAME += HaogeSpringTwelveSnapper' not in make: fail('runtime target not wired')
print('PASS: 89 root entry; page settings; both AI tools; OCR; no regular/Sileo translation; no custom icon selector/themes; default icons present; runtime target wired')
