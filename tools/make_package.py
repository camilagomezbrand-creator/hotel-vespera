# Arma un paquete .rbxmx (una carpeta para ServerScriptService) con todo el juego.
# Uso: python3 tools/make_package.py <raíz> <salida.rbxmx> [--lobby]
import os, sys, itertools
root = sys.argv[1]; out = sys.argv[2]
lobby = '--lobby' in sys.argv
ref = itertools.count(1)
def esc(s): return s.replace('&','&amp;').replace('<','&lt;').replace('>','&gt;')
def item(cls, name, children='', source=None):
    props = f'<string name="Name">{esc(name)}</string>'
    if source is not None:
        assert ']]>' not in source
        props += f'<ProtectedString name="Source"><![CDATA[{source}]]></ProtectedString>'
    return f'<Item class="{cls}" referent="PKG{next(ref)}"><Properties>{props}</Properties>{children}</Item>'
def read(p): return open(p, encoding='utf-8').read()
def modules(d, skip):
    return ''.join(item('ModuleScript', f[:-5], source=read(os.path.join(d,f))) for f in sorted(os.listdir(d)) if f.endswith('.luau') and f not in skip)
s = os.path.join(root,'src')
sd = os.path.join(s,'lobby','server') if lobby else os.path.join(s,'server')
cd = os.path.join(s,'lobby','client') if lobby else os.path.join(s,'client')
children = (
    item('Script','Instalador', source=read(os.path.join(root,'tools','installer.server.luau')))
  + item('Folder','Shared', modules(os.path.join(s,'shared'), set()))
  + item('Script','Server', modules(sd, {'init.server.luau'}), source=read(os.path.join(sd,'init.server.luau')))
  + item('LocalScript','Client', modules(cd, {'init.client.luau'}), source=read(os.path.join(cd,'init.client.luau')))
)
if not lobby:
    p = os.path.join(root,'assets','Personajes.rbxmx')
    if os.path.exists(p):
        x = read(p); children += x[x.index('<Item'):x.rindex('</roblox>')]
name = 'LobbyVespera' if lobby else 'HotelVespera'
xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
  + item('Folder', name, children) + '</roblox>')
open(out,'w',encoding='utf-8').write(xml)
print(len(xml))
