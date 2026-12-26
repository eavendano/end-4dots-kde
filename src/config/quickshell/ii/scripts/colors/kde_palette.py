"""Render a private KDE scheme from the current Matugen palette."""
import configparser, json, os, re, subprocess, sys, tempfile
from pathlib import Path
home = Path.home()
data = Path(os.getenv('XDG_DATA_HOME', home/'.local/share'))
dirs = [data] + list(map(Path, (os.getenv('XDG_DATA_DIRS') or '/usr/local/share:/usr/share').split(':')))
base = next((d/'color-schemes/BreezeDark.colors' for d in dirs if (d/'color-schemes/BreezeDark.colors').is_file()), None)
if not base: sys.exit('BreezeDark.colors not found')
palette = json.loads(Path(sys.argv[1]).read_text())
def rgb(key):
    value = palette[key]
    if not re.fullmatch('#[0-9a-fA-F]{6}', value): raise ValueError(key)
    return ','.join(str(int(value[i:i+2],16)) for i in (1,3,5))
cfg = configparser.ConfigParser(interpolation=None, strict=False)
cfg.optionxform = str
cfg.read_string(base.read_text())
if 'Colors:Window' not in cfg: sys.exit('Invalid BreezeDark base')
current = subprocess.check_output(['kreadconfig6','--file','kdeglobals','--group','General','--key','ColorScheme'],text=True).strip()
name = 'EavMaterialB' if current == 'EavMaterialA' else 'EavMaterialA'
for section, bg, fg in [
    ('Window','surface_container','on_surface'),('View','background','on_background'),
    ('Button','surface_container_high','on_surface'),('Selection','primary','on_primary'),
    ('Tooltip','surface_container_highest','on_surface'),('Header','surface_container_low','on_surface'),
    ('Complementary','surface_container_low','on_surface')]:
    key = 'Colors:'+section
    if key not in cfg: cfg.add_section(key)
    group = cfg[key]
    for prop, color in {'BackgroundNormal':bg,'ForegroundNormal':fg,
        'BackgroundAlternate':'primary' if section=='Selection' else 'surface_container_low',
        'DecorationFocus':'primary','DecorationHover':'secondary',
        'ForegroundLink':fg if section=='Selection' else 'primary',
        'ForegroundVisited':fg if section=='Selection' else 'tertiary'}.items():
        group[prop]=rgb(color)
cfg['General']={'Name':name,'ColorScheme':name,'EavGenerated':'true'}
if 'WM' in cfg:
    cfg['WM'].update(activeBackground=rgb('surface_container_low'),activeForeground=rgb('on_surface'),
                     inactiveBackground=rgb('surface_container'),inactiveForeground=rgb('on_surface_variant'))
folder = data/'color-schemes'
folder.mkdir(parents=True,exist_ok=True)
target = folder/(name+'.colors')
if target.exists() and 'EavGenerated=true' not in target.read_text().splitlines():
    sys.exit('Refusing to overwrite '+str(target))
with tempfile.NamedTemporaryFile(mode='w',dir=folder,delete=False) as tmp:
    cfg.write(tmp,space_around_delimiters=False)
os.replace(tmp.name,target)
subprocess.run(['plasma-apply-colorscheme',name],check=True)
