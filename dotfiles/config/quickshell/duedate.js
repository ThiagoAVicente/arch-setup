.pragma library

// Due dates typed at the end of a task: "Buy milk @tomorrow"
const DAYS = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
const pad = n => (n < 10 ? "0" : "") + n
const iso = d => d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
function midnight(plusDays) {
    const d = new Date()
    return new Date(d.getFullYear(), d.getMonth(), d.getDate() + (plusDays || 0))
}

// "tomorrow", "+3", "friday", "25/12", "2026-12-25" -> "2026-12-25", or null
function resolve(token) {
    const t = token.toLowerCase(), today = midnight()
    if (t === "today") return iso(today)
    if (t === "tomorrow" || t === "tmr") return iso(midnight(1))
    if (DAYS.includes(t)) return iso(midnight((DAYS.indexOf(t) - today.getDay() + 6) % 7 + 1))
    if (/^\+\d{1,4}d?$/.test(t)) return iso(midnight(parseInt(t.slice(1))))
    if (/^\d{4}-\d{2}-\d{2}$/.test(t)) return isNaN(new Date(t + "T00:00:00")) ? null : t
    if (!/^\d{1,2}\/\d{1,2}(\/(\d{2}|\d{4}))?$/.test(t)) return null
    // Portuguese day-first: 25/12, 25/12/26, 25/12/2026. Without a year it's
    // the next 25/12 to come
    const [dd, mm, yy] = t.split("/").map(n => parseInt(n))
    const on = year => new Date(year, mm - 1, dd)
    let d = on(yy === undefined ? today.getFullYear() : yy < 100 ? 2000 + yy : yy)
    if (yy === undefined && d < today) d = on(today.getFullYear() + 1)
    return d.getMonth() === mm - 1 && d.getDate() === dd ? iso(d) : null
}

function parse(s) {
    const m = s.match(/^(.*?)\s*@(\S+)\s*$/)
    const due = m && resolve(m[2])
    return due ? { text: m[1].trim() || s.trim(), due: due } : { text: s.trim(), due: null }
}

// What the @ being typed at the end can become: [{ token, due }], [] without one
function suggest(s) {
    const m = s.match(/(?:^|\s)@(\S*)$/)
    if (!m) return []
    const t = m[1].toLowerCase()
    let tokens
    if (t === "") tokens = ["today", "tomorrow", "+7", iso(midnight(30)).slice(5).split("-").reverse().join("/")]
    else if (t[0] === "+") tokens = [t, "+1", "+3", "+7", "+14", "+30"].filter(o => o.startsWith(t))
    else if (/^\d{1,2}(\/\d{0,2})?$/.test(t)) {
        const [day, month] = t.split("/")
        tokens = Array.from({ length: 12 }, (_, i) => i + 1)
            .filter(n => !month || pad(n).startsWith(month) || String(n).startsWith(month))
            .map(n => day + "/" + pad(n))
            .sort((a, b) => (resolve(a) || "~") < (resolve(b) || "~") ? -1 : 1)
    } else tokens = ["today", "tomorrow"].concat(DAYS).filter(o => o.startsWith(t)).concat(t)
    return [...new Set(tokens)].map(o => ({ token: o, due: resolve(o) })).filter(o => o.due).slice(0, 5)
}

function complete(s, token) { return s.replace(/@\S*$/, "@" + token) }
