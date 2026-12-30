.pragma library
function pad(n) { return (n < 10 ? "0" : "") + n }
function duration(ms) {
    var s = Math.floor(ms / 1000)
    return (s >= 3600 ? Math.floor(s/3600) + ":" : "") + pad(Math.floor(s/60)%60) + ":" + pad(s%60)
}
function speed(w) {
    if (w.meters < 5 || !w.ms) return "—"
    if (w.sport === "Ride") return (w.meters*3600/w.ms).toFixed(1)
    var s = Math.round(w.ms/w.meters)
    return Math.floor(s/60) + ":" + pad(s%60)
}
function week(history) {
    var w = {meters:0,ms:0,count:0}
    for (var i=0; i<history.length; i++) {
        if (!history[i].recent) continue
        w.count++
        w.meters += history[i].meters
        w.ms += history[i].ms
    }
    return w
}
function splits(points) {
    var list = [], target = 1000, last = 0
    for (var i=1; i<points.length; i++) {
        var a = points[i-1], b = points[i]
        while (a.meters < target && b.meters >= target) {
            var ms = a.ms + (b.ms-a.ms)*(target-a.meters)/(b.meters-a.meters)
            list.push(duration(ms-last))
            last = ms
            target += 1000
        }
    }
    return list
}
function progress(history, sport, today) {
    var p = {meters:0, ms:0, count:0, longest:null, fastest:null, max:1, weeks:[]}
    var monday = Date.UTC(today.getFullYear(),today.getMonth(),today.getDate()-(today.getDay()+6)%7)
    for (var i=0; i<8; i++) {
        var date = new Date(monday-(7-i)*604800000)
        p.weeks.push({label:date.getUTCDate()+"."+(date.getUTCMonth()+1),meters:0})
    }
    for (i=0; i<history.length; i++) {
        var w = history[i]
        if (w.sport !== sport) continue
        p.count++
        p.meters += w.meters
        p.ms += w.ms
        if (!p.longest || w.meters > p.longest.meters) p.longest = w
        if (w.meters >= 1000 && w.ms > 0 && (!p.fastest || w.ms/w.meters < p.fastest.ms/p.fastest.meters)) p.fastest = w
        var parts = w.date.split("-")
        var index = 7+Math.floor((Date.UTC(+parts[0],parts[1]-1,+parts[2])-monday)/604800000)
        if (index >= 0 && index < 8) {
            p.weeks[index].meters += w.meters
            p.max = Math.max(p.max,p.weeks[index].meters)
        }
    }
    return p
}

function daily(history, today) {
    var days = [], keys = []
    for (var i = 6; i >= 0; --i) {
        var date = new Date(today.getFullYear(),today.getMonth(),today.getDate()-i)
        keys.push(Qt.formatDate(date,"yyyy-MM-dd"))
        days.push({label:Qt.formatDate(date,"ddd"), meters:0})
    }
    for (var j = 0; j < history.length; ++j) {
        var day = keys.indexOf(history[j].date)
        if (day >= 0) days[day].meters += history[j].meters
    }
    return days
}

function shortDate(iso) {
    var parts = iso.split("-")
    var day = new Date(+parts[0], +parts[1]-1, +parts[2])
    return Qt.formatDate(day, day.getFullYear() === new Date().getFullYear() ? "d MMM" : "d MMM yyyy")
}

function seconds(time) {
    var parts = time.split(":")
    var value = 0
    for (var i=0; i<parts.length; i++) value = value*60 + Number(parts[i])
    return value
}
