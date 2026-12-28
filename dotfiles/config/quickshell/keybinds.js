.pragma library

// The binds in niri's config, in its order: { title, keys: ["Super", "D"], action: ["spawn-sh", "..."] }
// shortcut: one bind per line, as config.kdl has them; needs a real KDL parser if that changes
function parse(config) {
    const out = []
    let inside = false
    for (const line of config.split("\n")) {
        if (/^binds\s*\{/.test(line)) { inside = true; continue }
        if (inside && /^\}/.test(line)) break
        const m = inside && /^\s*([^\s\/{}]+)\s+(?:([^{]*?)\s*)?\{\s*(.+?);?\s*\}\s*$/.exec(line)
        if (!m) continue
        const action = (m[3].match(/"(?:\\.|[^"\\])*"|\S+/g) || []).map(w => w[0] === "\"" ? JSON.parse(w) : w)
        const titled = /hotkey-overlay-title="([^"]*)"/.exec(m[2] || "")
        const name = action.join(" ").replace(/^spawn(-sh)? /, "")
        out.push({
            title: titled ? titled[1] : (name[0].toUpperCase() + name.slice(1)).replace(/([a-z])-(?=[a-z])/g, "$1 "),
            keys: m[1].split("+").map(keyName),
            action: action
        })
    }
    return out
}

const NAMES = {
    Mod: "Super", Return: "Enter", Escape: "Esc", Left: "←", Right: "→", Up: "↑", Down: "↓",
    Comma: ",", Period: ".", Minus: "-", Plus: "+", WheelScrollDown: "Wheel down", WheelScrollUp: "Wheel up",
    TouchpadScrollDown: "Two fingers up", TouchpadScrollUp: "Two fingers down",
    TouchpadScrollLeft: "Two fingers right", TouchpadScrollRight: "Two fingers left"
}
function keyName(key) {
    return NAMES[key] || key.replace(/^XF86(Audio|Mon)?/, "").replace(/([a-z])(?=[A-Z])/g, "$1 ")
}

// Every word typed has to be in the title or the keys; most whole keys first
function search(binds, query) {
    const words = query.toLowerCase().split(/[\s+]+/).filter(w => w)
    const keysHit = b => words.filter(w => b.keys.some(k => k.toLowerCase() === w)).length
    return binds.filter(b => {
        const text = (b.title + " " + b.keys.join(" ")).toLowerCase()
        return words.every(w => text.includes(w))
    }).sort((a, b) => keysHit(b) - keysHit(a) || binds.indexOf(a) - binds.indexOf(b)) // QML's sort isn't stable
}
