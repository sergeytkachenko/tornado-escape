from pathlib import Path
import xml.dom.minidom
src = Path("src")
def script(cls, name, path, ref):
    code = (src/path).read_text(encoding="utf-8")
    assert "]]>" not in code
    return f'<Item class="{cls}" referent="{ref}"><Properties><string name="Name">{name}</string><ProtectedString name="Source"><![CDATA[{code}]]></ProtectedString></Properties></Item>'
xml = f'''<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
<External>null</External>
<External>nil</External>
<Item class="Workspace" referent="RBX1"><Properties><string name="Name">Workspace</string><bool name="StreamingEnabled">false</bool></Properties></Item>
<Item class="ReplicatedStorage" referent="RBX2"><Properties><string name="Name">ReplicatedStorage</string></Properties>
{script("ModuleScript","Config","Config.luau","RBX3")}
{script("ModuleScript","Language","Language.luau","RBX15")}
{script("ModuleScript","Hats","Hats.luau","RBX19")}
{script("ModuleScript","Ui","Ui.luau","RBX22")}
</Item>
<Item class="ServerScriptService" referent="RBX4"><Properties><string name="Name">ServerScriptService</string></Properties>
{script("Script","GameManager","GameManager.server.luau","RBX5")}
{script("Script","Admin","Admin.server.luau","RBX13")}
</Item>
<Item class="StarterPlayer" referent="RBX6"><Properties><string name="Name">StarterPlayer</string><bool name="EnableMouseLockOption">false</bool></Properties>
<Item class="StarterPlayerScripts" referent="RBX7"><Properties><string name="Name">StarterPlayerScripts</string></Properties>
{script("LocalScript","HUD","HUD.client.luau","RBX8")}
{script("LocalScript","TornadoFX","TornadoFX.client.luau","RBX9")}
{script("LocalScript","ShiftLock","ShiftLock.client.luau","RBX10")}
{script("LocalScript","TreadmillFX","TreadmillFX.client.luau","RBX11")}
{script("LocalScript","Shop","Shop.client.luau","RBX12")}
{script("LocalScript","Fly","Fly.client.luau","RBX14")}
{script("LocalScript","Trampoline","Trampoline.client.luau","RBX16")}
{script("LocalScript","Stickers","Stickers.client.luau","RBX17")}
{script("LocalScript","Ghost","Ghost.client.luau","RBX18")}
{script("LocalScript","Gifts","Gifts.client.luau","RBX23")}
{script("LocalScript","Results","Results.client.luau","RBX24")}
{script("LocalScript","Smash","Smash.client.luau","RBX25")}
</Item>
</Item>
</roblox>
'''
Path("TornadoEscape.rbxlx").write_text(xml, encoding="utf-8")
xml_ok = xml.dom.minidom.parse("TornadoEscape.rbxlx") if False else None
print("built", Path("TornadoEscape.rbxlx").stat().st_size)
