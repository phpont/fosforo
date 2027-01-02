.pragma library
// WMO weather codes, shared by the shell, the lock and the login.
function kind(c) {
    if (c <= 1) return "clear";
    if (c === 2) return "partly";
    if (c === 3) return "cloudy";
    if (c <= 48) return "fog";
    if (c >= 95) return "storm";
    return (c >= 71 && c <= 77) || c === 85 || c === 86 ? "snow" : "rain";
}
const names = {
    1: "mostly clear", 2: "partly cloudy", 3: "cloudy", 45: "fog", 48: "freezing fog", 61: "light rain", 65: "heavy rain",
    80: "showers", 81: "showers", 82: "heavy showers", 95: "thunderstorm"
};
function label(c, day) {
    if (c === 0) return day ? "sunny" : "clear night";
    return names[c] || (c > 48 && c <= 57 ? "drizzle" : c > 95 ? "storm with hail" : kind(c));
}
// "south|first hour since 1970|temp/code/day/rain|...", see bin/fosforo-weather. Null once it runs out.
function pick(line, ms) {
    const p = (line || "").split("|"), hours = p.slice(2).map(h => h.split("/").map(Number));
    const at = Math.floor(ms / 3600000) - Number(p[1]);
    const h = hours[at];
    if (!h || h.length < 4 || h.some(isNaN)) return null;
    const next = hours.slice(at, at + 24), wet = next.findIndex(x => x[3] >= 50);
    return { south: p[0] === "1", temp: h[0], kind: kind(h[1]), label: label(h[1], h[2] === 1), day: h[2] === 1,
        low: Math.min(...next.map(x => x[0])), high: Math.max(...next.map(x => x[0])),
        rain: wet < 0 ? "" : wet === 0 ? "rain likely now" : "rain likely around " + new Date(ms + wet * 3600000).getHours() + "h" };
}
