import os, sys, itertools
root = sys.argv[1]; out = sys.argv[2]
lobby = '--lobby' in sys.argv  # arma el lugar del Lobby en vez del Hotel
ref = itertools.count(1)
def esc(s): return s.replace('&','&amp;').replace('<','&lt;').replace('>','&gt;')
def item(cls, name, children='', source=None, extra=''):
    props = f'<string name="Name">{esc(name)}</string>'
    if source is not None:
        assert ']]>' not in source
        props += f'<ProtectedString name="Source"><![CDATA[{source}]]></ProtectedString>'
    props += extra
    return f'<Item class="{cls}" referent="RBX{next(ref)}"><Properties>{props}</Properties>{children}</Item>'
def read(p): return open(p, encoding='utf-8').read()
def modules(d, skip):
    parts=[]
    for f in sorted(os.listdir(d)):
        if f.endswith('.luau') and f not in skip:
            parts.append(item('ModuleScript', f[:-5], source=read(os.path.join(d,f))))
    return ''.join(parts)
s = os.path.join(root,'src')
def personajes():
    # Si existe assets/Personajes.rbxmx (exportado desde Studio), se mete dentro de la carpeta
    p = os.path.join(root,'assets','Personajes.rbxmx')
    if os.path.exists(p):
        x = read(p)
        a = x.index('<Item'); b = x.rindex('</roblox>')
        return x[a:b]
    return item('Folder','Personajes')
shared = item('Folder','Shared', modules(os.path.join(s,'shared'), set()))
sd = os.path.join(s,'lobby','server') if lobby else os.path.join(s,'server')
cd = os.path.join(s,'lobby','client') if lobby else os.path.join(s,'client')
server = item('Script','Server', modules(sd, {'init.server.luau'}), source=read(os.path.join(sd,'init.server.luau')))
client = item('LocalScript','Client', modules(cd, {'init.client.luau'}), source=read(os.path.join(cd,'init.client.luau')))
xml = ('<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
  + item('Workspace','Workspace')
  + item('Lighting','Lighting', extra='<token name="Technology">3</token>')
  + item('ReplicatedStorage','ReplicatedStorage', shared)
  + item('ServerScriptService','ServerScriptService', server)
  + ('' if lobby else item('ServerStorage','ServerStorage', personajes()))
  + item('StarterPlayer','StarterPlayer', item('StarterPlayerScripts','StarterPlayerScripts', client))
  + '</roblox>')
open(out,'w',encoding='utf-8').write(xml)
print(len(xml))
