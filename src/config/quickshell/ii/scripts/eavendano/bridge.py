import dbus, dbus.service, dbus.mainloop.glib, json, signal
from gi.repository import GLib
from pathlib import Path
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
name = 'org.eavendano.QsWindows'
owner = dbus.service.BusName(name,bus,do_not_queue=True)
loop = GLib.MainLoop()
class Receiver(dbus.service.Object):
    @dbus.service.method(name,in_signature='s',out_signature='',sender_keyword='sender')
    def Update(self,data,sender=None):
        if sender == bus.get_name_owner('org.kde.KWin'):
            print(json.dumps(json.loads(data)),flush=True)
receiver = Receiver(bus,'/Windows')
key = 'eavendano-qs-windows'
api = dbus.Interface(bus.get_object('org.kde.KWin','/Scripting'),'org.kde.kwin.Scripting')
def unload():
    if api.isScriptLoaded(key): api.unloadScript(key)
unload()
script = bus.call_blocking("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "loadScript", "ss", (str(Path(__file__).with_suffix(".js")), key))
if int(script)<0: raise RuntimeError('KWin rejected bridge')
signal.signal(signal.SIGTERM,lambda *_:loop.quit())
try:
    api.start()
    loop.run()
finally:
    unload()
