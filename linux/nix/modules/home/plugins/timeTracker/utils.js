.pragma library

function sum(list, key) {
    return list.reduce((total, item) => total + (item[key] || 0), 0);
}

function fmtMinutes(minutes) {
    const m = Math.max(0, Math.round(minutes || 0));
    if (m < 60)
        return m + "m";
    const rest = m % 60;
    return Math.floor(m / 60) + "h" + (rest ? " " + String(rest).padStart(2, "0") + "m" : "");
}

function parseDuration(text) {
    const t = String(text ?? "").trim().toLowerCase();
    const clock = /^(\d+):(\d{1,2})$/.exec(t);
    if (clock)
        return +clock[1] * 60 + +clock[2];
    const m = /^(?:(\d+(?:[.,]\d+)?)\s*h)?\s*(?:(\d+)\s*m?)?$/.exec(t);
    if (!t || !m || (!m[1] && !m[2]))
        return NaN;
    return Math.round(parseFloat((m[1] ?? "0").replace(",", ".")) * 60) + +(m[2] ?? 0);
}

function isDate(text) {
    return /^\d{4}-\d{2}-\d{2}$/.test(text) && !isNaN(Date.parse(text));
}

function displayName(app) {
    return app ? (app.product_name || app.name || "") : "";
}

function posterKey(name) {
    return name.toLowerCase().replace(/[^a-z0-9]/g, "_").replace(/_+/g, "_").replace(/^_|_$/g, "");
}

function isoDate(d) {
    return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
}

function dailyTotals(timeline, days) {
    const totals = {};
    for (const row of timeline)
        totals[row.date] = (totals[row.date] || 0) + (row.duration || 0);
    const out = [];
    const d = new Date();
    d.setDate(d.getDate() - days + 1);
    for (let i = 0; i < days; i++) {
        const key = isoDate(d);
        out.push({
            "date": key,
            "label": days <= 7 ? d.toLocaleDateString(Qt.locale(), "ddd") : String(d.getDate()),
            "value": totals[key] || 0
        });
        d.setDate(d.getDate() + 1);
    }
    return out;
}

function weekdayTotals(timeline) {
    const sums = [0, 0, 0, 0, 0, 0, 0];
    for (const row of timeline)
        sums[(new Date(row.date + "T00:00:00").getDay() + 6) % 7] += row.duration || 0;
    return ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"].map((label, i) => ({
                "label": label,
                "value": sums[i]
            }));
}

function groupRuns(rows) {
    const groups = [];
    for (const row of rows) {
        const last = groups[groups.length - 1];
        if (last && last.app_id === row.app_id) {
            last.rows.push(row);
            last.total += row.duration || 0;
            last.from = row.date;
        } else {
            groups.push({
                "app_id": row.app_id,
                "rows": [row],
                "total": row.duration || 0,
                "from": row.date,
                "to": row.date
            });
        }
    }
    return groups;
}

function byMonth(groups) {
    const months = [];
    for (const g of groups) {
        const key = g.to.slice(0, 7);
        if (!months.length || months[months.length - 1].key !== key)
            months.push({
                "key": key,
                "label": new Date(key + "-01T00:00:00").toLocaleDateString(Qt.locale(), "MMMM yyyy"),
                "total": 0,
                "groups": []
            });
        months[months.length - 1].groups.push(g);
        months[months.length - 1].total += g.total;
    }
    return months;
}

function fmtDay(date, format) {
    const d = new Date(date + "T00:00:00");
    const today = new Date();
    if (isoDate(today) === date)
        return "Today";
    today.setDate(today.getDate() - 1);
    if (isoDate(today) === date)
        return "Yesterday";
    return d.toLocaleDateString(Qt.locale(), format || "dddd, d MMMM yyyy");
}

function daysAgo(n) {
    const d = new Date();
    d.setDate(d.getDate() - n);
    return isoDate(d);
}

function periodRange(period) {
    const d = new Date();
    const weekday = (d.getDay() + 6) % 7;
    switch (period) {
    case "today":
        return [daysAgo(0), daysAgo(0)];
    case "yesterday":
        return [daysAgo(1), daysAgo(1)];
    case "week":
        return [daysAgo(weekday), daysAgo(0)];
    case "lastWeek":
        return [daysAgo(weekday + 7), daysAgo(weekday + 1)];
    case "7d":
        return [daysAgo(6), daysAgo(0)];
    case "30d":
        return [daysAgo(29), daysAgo(0)];
    case "month":
        return [isoDate(new Date(d.getFullYear(), d.getMonth(), 1)), daysAgo(0)];
    case "lastMonth":
        return [isoDate(new Date(d.getFullYear(), d.getMonth() - 1, 1)), isoDate(new Date(d.getFullYear(), d.getMonth(), 0))];
    default:
        return ["", "9999"];
    }
}

function inPeriod(rows, period) {
    const range = periodRange(period);
    return rows.filter(r => r.date >= range[0] && r.date <= range[1]);
}

function yearTotals(timeline) {
    const sums = {};
    for (const row of timeline)
        sums[row.date.slice(0, 4)] = (sums[row.date.slice(0, 4)] || 0) + (row.duration || 0);
    return Object.keys(sums).sort().map(y => ({
                "label": y,
                "value": sums[y]
            }));
}
