function snapshot() {
    const ds = workspace.desktops;
    const windows = [];
    const index = d => ds.findIndex(x => x.id === d.id) + 1;
    for (const w of workspace.windowList()) {
        if (!w.normalWindow || w.skipTaskbar) continue;
        if (w.activities && w.activities.length && !w.activities.includes(workspace.currentActivity)) continue;
        const g = w.frameGeometry;
        for (const d of (w.desktops.length ? w.desktops : ds)) {
            const id = index(d);
            if (id) windows.push({internalId:String(w.internalId),class:String(w.resourceClass || w.desktopFileName || ""),workspace:{id:id},area:g.width*g.height});
        }
    }
    return {current:index(workspace.currentDesktop),count:ds.length,windows:windows.sort((a,b)=>b.area-a.area)};
}
function publish() {
    callDBus("org.eavendano.QsWindows","/Windows","org.eavendano.QsWindows","Update",JSON.stringify(snapshot()));
}
function observe(w) {
    for (const s of ["desktopsChanged","activitiesChanged","skipTaskbarChanged","resourceClassChanged","interactiveMoveResizeFinished"])
        if (w[s]) w[s].connect(publish);
}
workspace.windowList().forEach(observe);
workspace.windowAdded.connect(w=>{observe(w);publish()});
for (const s of ["windowRemoved","currentDesktopChanged","desktopsChanged","currentActivityChanged","windowActivated"])
    if (workspace[s]) workspace[s].connect(publish);
publish();
