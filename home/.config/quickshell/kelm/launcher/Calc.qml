pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var lengthUnits: ({
        "mm": 0.001, "millimeter": 0.001, "millimeters": 0.001,
        "cm": 0.01,  "centimeter": 0.01,  "centimeters": 0.01,
        "m": 1.0,    "meter": 1.0,        "meters": 1.0,
        "km": 1000.0, "kilometer": 1000.0, "kilometers": 1000.0,
        "in": 0.0254, "inch": 0.0254,     "inches": 0.0254,
        "ft": 0.3048, "foot": 0.3048,     "feet": 0.3048,
        "yd": 0.9144, "yard": 0.9144,     "yards": 0.9144,
        "mi": 1609.344, "mile": 1609.344, "miles": 1609.344
    })

    readonly property var massUnits: ({
        "mg": 0.001, "g": 1.0, "gram": 1.0, "grams": 1.0,
        "kg": 1000.0, "kilogram": 1000.0, "kilograms": 1000.0,
        "oz": 28.349523125, "lb": 453.59237, "lbs": 453.59237, "pound": 453.59237, "pounds": 453.59237
    })

    readonly property var dataUnits: ({
        "b": 1, "byte": 1, "bytes": 1,
        "kb": 1000, "mb": 1000000, "gb": 1000000000, "tb": 1000000000000,
        "kib": 1024, "mib": 1048576, "gib": 1073741824, "tib": 1099511627776
    })

    readonly property var timeUnits: ({
        "ms": 0.001, "s": 1, "sec": 1, "secs": 1, "second": 1, "seconds": 1,
        "min": 60, "mins": 60, "minute": 60, "minutes": 60,
        "h": 3600, "hr": 3600, "hrs": 3600, "hour": 3600, "hours": 3600,
        "d": 86400, "day": 86400, "days": 86400,
        "w": 604800, "wk": 604800, "week": 604800, "weeks": 604800
    })

    readonly property var tzAliases: ({
        "utc": "UTC", "gmt": "UTC",
        "ist": "Asia/Kolkata", "kolkata": "Asia/Kolkata", "india": "Asia/Kolkata", "mumbai": "Asia/Kolkata", "delhi": "Asia/Kolkata",
        "london": "Europe/London", "uk": "Europe/London",
        "paris": "Europe/Paris", "berlin": "Europe/Berlin", "cet": "Europe/Berlin",
        "tokyo": "Asia/Tokyo", "jst": "Asia/Tokyo", "japan": "Asia/Tokyo",
        "seoul": "Asia/Seoul", "singapore": "Asia/Singapore", "dubai": "Asia/Dubai",
        "sydney": "Australia/Sydney",
        "nyc": "America/New_York", "ny": "America/New_York", "new york": "America/New_York", "est": "America/New_York", "edt": "America/New_York",
        "chicago": "America/Chicago", "cst": "America/Chicago",
        "la": "America/Los_Angeles", "sf": "America/Los_Angeles", "pst": "America/Los_Angeles", "pdt": "America/Los_Angeles"
    })

    function formatNumber(n) {
        if (!isFinite(n) || isNaN(n))
            return "";
        if (Math.abs(n) < 1e-12)
            n = 0;
        const rounded = Math.round(n * 1e10) / 1e10;
        if (Math.abs(rounded) >= 1e13 || (rounded !== 0 && Math.abs(rounded) < 1e-6))
            return rounded.toExponential(6).replace(/\.?0+e/, "e");
        const s = String(rounded);
        if (s.indexOf(".") !== -1)
            return s.replace(/\.?0+$/, "");
        return s;
    }

    function evaluate(rawInput) {
        const s = String(rawInput || "").trim();
        if (s.length < 2 || s.length > 160)
            return null;

        const tzHit = _tryWorldClock(s);
        if (tzHit)
            return tzHit;

        const dateHit = _tryDateMath(s);
        if (dateHit)
            return dateHit;

        const unitHit = _tryUnitConvert(s);
        if (unitHit)
            return unitHit;

        return _tryMathExpr(s);
    }

    function _tryWorldClock(s) {
        const m = /^(?:time\s+(?:in\s+)?|tz\s+)([a-zA-Z0-9_\/\-\s]+)$/i.exec(s);
        if (!m)
            return null;
        const key = m[1].trim().toLowerCase();
        const tz = tzAliases[key] || (m[1].indexOf("/") !== -1 ? m[1].trim() : "");
        if (!tz)
            return null;
        try {
            const now = new Date();
            const fmt = new Intl.DateTimeFormat("en-GB", {
                timeZone: tz,
                hour: "2-digit",
                minute: "2-digit",
                weekday: "short",
                day: "2-digit",
                month: "short",
                hour12: false
            });
            const formatted = fmt.format(now);
            return {
                ok: true,
                kind: "clock",
                copyValue: formatted,
                display: formatted,
                detail: "World Clock · " + tz
            };
        } catch (e) {
            return null;
        }
    }

    function _parseDateToken(tok) {
        const t = tok.trim().toLowerCase();
        const now = new Date();
        const base = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        if (t === "today" || t === "now")
            return base;
        if (t === "tomorrow") {
            base.setDate(base.getDate() + 1);
            return base;
        }
        if (t === "yesterday") {
            base.setDate(base.getDate() - 1);
            return base;
        }
        const iso = /^(\d{4})-(\d{2})-(\d{2})$/.exec(t);
        if (iso) {
            const y = parseInt(iso[1], 10);
            const mo = parseInt(iso[2], 10) - 1;
            const d = parseInt(iso[3], 10);
            const dt = new Date(y, mo, d);
            if (dt.getFullYear() === y && dt.getMonth() === mo && dt.getDate() === d)
                return dt;
        }
        return null;
    }

    function _fmtDate(dt) {
        const y = dt.getFullYear();
        const m = String(dt.getMonth() + 1).padStart(2, "0");
        const d = String(dt.getDate()).padStart(2, "0");
        const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        return days[dt.getDay()] + ", " + y + "-" + m + "-" + d;
    }

    function _tryDateMath(s) {
        // today + 14 days / 2027-01-01 - 2 weeks
        const m1 = /^(today|tomorrow|yesterday|\d{4}-\d{2}-\d{2})\s*([+\-])\s*(\d+)\s*(d|day|days|w|wk|week|weeks|m|mo|month|months|y|yr|year|years)$/i.exec(s);
        if (m1) {
            const dt = _parseDateToken(m1[1]);
            if (!dt)
                return null;
            const sign = m1[2] === "-" ? -1 : 1;
            const qty = parseInt(m1[3], 10) * sign;
            const unit = m1[4].toLowerCase();
            if (unit.indexOf("d") === 0)
                dt.setDate(dt.getDate() + qty);
            else if (unit.indexOf("w") === 0)
                dt.setDate(dt.getDate() + qty * 7);
            else if (unit.indexOf("m") === 0)
                dt.setMonth(dt.getMonth() + qty);
            else if (unit.indexOf("y") === 0)
                dt.setFullYear(dt.getFullYear() + qty);
            const formatted = _fmtDate(dt);
            return {
                ok: true,
                kind: "date",
                copyValue: formatted,
                display: formatted,
                detail: "Date · Enter to copy"
            };
        }

        // days until 2027-12-31 OR 2027-12-31 - today
        const m2 = /^(?:days\s+(?:until|since|to)\s+)?(today|tomorrow|yesterday|\d{4}-\d{2}-\d{2})(?:\s*-\s*(today|tomorrow|yesterday|\d{4}-\d{2}-\d{2}))$/i.exec(s);
        const m3 = /^days\s+(?:until|to)\s+(today|tomorrow|yesterday|\d{4}-\d{2}-\d{2})$/i.exec(s);
        if (m2) {
            const a = _parseDateToken(m2[1]);
            const b = _parseDateToken(m2[2]);
            if (!a || !b)
                return null;
            const diff = Math.round((a.getTime() - b.getTime()) / 86400000);
            const out = diff + (Math.abs(diff) === 1 ? " day" : " days");
            return { ok: true, kind: "date", copyValue: out, display: out, detail: "Date diff · Enter to copy" };
        }
        if (m3) {
            const target = _parseDateToken(m3[1]);
            const today = _parseDateToken("today");
            if (!target || !today)
                return null;
            const diff = Math.round((target.getTime() - today.getTime()) / 86400000);
            const out = diff + (Math.abs(diff) === 1 ? " day" : " days");
            return { ok: true, kind: "date", copyValue: out, display: out, detail: "Days until · Enter to copy" };
        }
        return null;
    }

    function _normTempUnit(u) {
        const l = u.toLowerCase();
        if (l === "c" || l === "degc" || l === "celsius") return "C";
        if (l === "f" || l === "degf" || l === "fahrenheit") return "F";
        if (l === "k" || l === "kelvin") return "K";
        return "";
    }

    function _tryUnitConvert(s) {
        const m = /^([+\-]?\d+(?:\.\d+)?)\s*([a-zA-Z]+)\s+(?:to|in|as)\s+([a-zA-Z]+)$/i.exec(s);
        if (!m)
            return null;
        const val = parseFloat(m[1]);
        if (isNaN(val))
            return null;
        const uFrom = m[2].toLowerCase();
        const uTo = m[3].toLowerCase();

        // Temperature
        const tf = _normTempUnit(uFrom);
        const tt = _normTempUnit(uTo);
        if (tf && tt) {
            let cVal = val;
            if (tf === "F") cVal = (val - 32.0) * 5.0 / 9.0;
            else if (tf === "K") cVal = val - 273.15;
            let res = cVal;
            if (tt === "F") res = cVal * 9.0 / 5.0 + 32.0;
            else if (tt === "K") res = cVal + 273.15;
            const out = formatNumber(res) + " °" + tt;
            return { ok: true, kind: "unit", copyValue: out, display: out, detail: "Convert · Enter to copy" };
        }

        const tables = [lengthUnits, massUnits, dataUnits, timeUnits];
        for (let i = 0; i < tables.length; ++i) {
            const tbl = tables[i];
            if (tbl[uFrom] !== undefined && tbl[uTo] !== undefined) {
                const res = val * tbl[uFrom] / tbl[uTo];
                const out = formatNumber(res) + " " + m[3];
                return { ok: true, kind: "unit", copyValue: out, display: out, detail: "Convert · Enter to copy" };
            }
        }
        return null;
    }

    // Recursive-descent math tokenizer + parser (zero eval/Function)
    function _tryMathExpr(s) {
        // Reject bare numbers or bare words immediately
        if (/^[+\-]?\d+(?:\.\d+)?$/.test(s))
            return null;
        if (/^[a-zA-Z_]+$/.test(s))
            return null;

        const tokens = [];
        let i = 0;
        let hasOpOrFn = false;

        while (i < s.length) {
            const ch = s[i];
            if (ch === " " || ch === "\t") {
                i += 1;
                continue;
            }
            if ((ch >= "0" && ch <= "9") || ch === ".") {
                let start = i;
                let dotCount = 0;
                while (i < s.length && ((s[i] >= "0" && s[i] <= "9") || s[i] === ".")) {
                    if (s[i] === ".") dotCount += 1;
                    i += 1;
                }
                if (dotCount > 1) return null;
                const num = parseFloat(s.slice(start, i));
                if (isNaN(num)) return null;
                tokens.push({ t: "num", v: num });
                continue;
            }
            if ((ch >= "a" && ch <= "z") || (ch >= "A" && ch <= "Z") || ch === "_") {
                let start = i;
                while (i < s.length && ((s[i] >= "a" && s[i] <= "z") || (s[i] >= "A" && s[i] <= "Z") || (s[i] >= "0" && s[i] <= "9") || s[i] === "_"))
                    i += 1;
                const ident = s.slice(start, i).toLowerCase();
                tokens.push({ t: "id", v: ident });
                continue;
            }
            if ("+-*/^%(),".indexOf(ch) !== -1) {
                if ("+-*/^%".indexOf(ch) !== -1)
                    hasOpOrFn = true;
                tokens.push({ t: "op", v: ch });
                i += 1;
                continue;
            }
            return null;
        }

        if (tokens.length === 0)
            return null;

        let pos = 0;
        function peek() { return pos < tokens.length ? tokens[pos] : null; }
        function consume() { return tokens[pos++]; }

        function parseExpr() {
            let left = parseTerm();
            if (left === null) return null;
            while (peek() && peek().t === "op" && (peek().v === "+" || peek().v === "-")) {
                const op = consume().v;
                const right = parseTerm();
                if (right === null) return null;
                left = (op === "+") ? (left + right) : (left - right);
            }
            return left;
        }

        function parseTerm() {
            let left = parsePower();
            if (left === null) return null;
            while (peek() && peek().t === "op" && (peek().v === "*" || peek().v === "/" || peek().v === "%")) {
                const op = consume().v;
                const right = parsePower();
                if (right === null) return null;
                if (op === "*") left = left * right;
                else if (op === "/") {
                    if (right === 0) return null;
                    left = left / right;
                } else {
                    if (right === 0) return null;
                    left = left % right;
                }
            }
            return left;
        }

        function parsePower() {
            let base = parseUnary();
            if (base === null) return null;
            if (peek() && peek().t === "op" && peek().v === "^") {
                consume();
                const exp = parsePower();
                if (exp === null) return null;
                return Math.pow(base, exp);
            }
            return base;
        }

        function parseUnary() {
            if (peek() && peek().t === "op" && (peek().v === "+" || peek().v === "-")) {
                const op = consume().v;
                const v = parseUnary();
                if (v === null) return null;
                return op === "-" ? -v : v;
            }
            return parsePrimary();
        }

        function callFunc(name, args) {
            hasOpOrFn = true;
            if (args.length === 1) {
                const x = args[0];
                if (name === "sqrt") return x < 0 ? null : Math.sqrt(x);
                if (name === "abs") return Math.abs(x);
                if (name === "sin") return Math.sin(x);
                if (name === "cos") return Math.cos(x);
                if (name === "tan") return Math.tan(x);
                if (name === "asin") return Math.asin(x);
                if (name === "acos") return Math.acos(x);
                if (name === "atan") return Math.atan(x);
                if (name === "ln") return x <= 0 ? null : Math.log(x);
                if (name === "log" || name === "log10") return x <= 0 ? null : Math.log(x) / Math.LN10;
                if (name === "log2") return x <= 0 ? null : Math.log(x) / Math.LN2;
                if (name === "exp") return Math.exp(x);
                if (name === "floor") return Math.floor(x);
                if (name === "ceil") return Math.ceil(x);
                if (name === "round") return Math.round(x);
                if (name === "deg") return x * 180.0 / Math.PI;
                if (name === "rad") return x * Math.PI / 180.0;
                if (name === "fact") {
                    if (x < 0 || x > 170 || Math.floor(x) !== x) return null;
                    let r = 1;
                    for (let k = 2; k <= x; ++k) r *= k;
                    return r;
                }
            } else if (args.length >= 2) {
                if (name === "pow" && args.length === 2) return Math.pow(args[0], args[1]);
                if (name === "min") return Math.min.apply(null, args);
                if (name === "max") return Math.max.apply(null, args);
            }
            return null;
        }

        function parsePrimary() {
            const tok = peek();
            if (!tok) return null;

            if (tok.t === "num") {
                consume();
                return tok.v;
            }
            if (tok.t === "id") {
                consume();
                const name = tok.v;
                if (peek() && peek().t === "op" && peek().v === "(") {
                    consume();
                    const args = [];
                    if (!(peek() && peek().t === "op" && peek().v === ")")) {
                        while (true) {
                            const arg = parseExpr();
                            if (arg === null) return null;
                            args.push(arg);
                            if (peek() && peek().t === "op" && peek().v === ",") {
                                consume();
                                continue;
                            }
                            break;
                        }
                    }
                    if (!(peek() && peek().t === "op" && peek().v === ")"))
                        return null;
                    consume();
                    return callFunc(name, args);
                }
                if (name === "pi") return Math.PI;
                if (name === "e") return Math.E;
                if (name === "tau") return Math.PI * 2.0;
                return null;
            }
            if (tok.t === "op" && tok.v === "(") {
                consume();
                const v = parseExpr();
                if (v === null) return null;
                if (!(peek() && peek().t === "op" && peek().v === ")"))
                    return null;
                consume();
                return v;
            }
            return null;
        }

        const value = parseExpr();
        if (value === null || pos !== tokens.length || !hasOpOrFn || !isFinite(value) || isNaN(value))
            return null;

        const formatted = formatNumber(value);
        if (!formatted)
            return null;
        return {
            ok: true,
            kind: "math",
            copyValue: formatted,
            display: "= " + formatted,
            detail: "Calculator · Enter to copy"
        };
    }
}
