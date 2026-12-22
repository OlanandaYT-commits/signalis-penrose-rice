pragma Singleton

import QtQuick

// Calculator for the launcher. The text is parsed by hand (recursive
// descent) and never passed to eval, Function or a shell, so whatever is
// typed cannot run as code. Allowed: numbers, + - * / % ^ ( ), a few
// constants and functions. Decimal comma works as well as a point.
QtObject {
    id: root

    readonly property var constants: ({ "pi": Math.PI, "π": Math.PI, "e": Math.E })
    readonly property var functions: ({
        "sqrt": Math.sqrt, "abs": Math.abs, "round": Math.round, "floor": Math.floor,
        "ceil": Math.ceil, "sin": Math.sin, "cos": Math.cos, "tan": Math.tan,
        "ln": Math.log, "log": Math.log10, "exp": Math.exp
    })

    // -> { ok: bool, value: number, text: string }
    // Plain numbers ("42") are not an expression, so apps still win for them.
    function evaluate(input) {
        const bad = { ok: false, value: 0, text: "" };
        let src = String(input).trim();
        if (src.startsWith("="))
            src = src.slice(1);
        if (src === "" || src.length > 200)
            return bad;
        src = src.replace(/×/g, "*").replace(/÷/g, "/").replace(/[−–]/g, "-")
                 .replace(/(\d),(\d)/g, "$1.$2").replace(/\s+/g, "");
        // Tokens
        const tokens = [];
        const re = /(\d+\.?\d*|\.\d+)|([a-zπ]+)|([-+*\/%^()])/gy;
        let pos = 0;
        let m;
        while (pos < src.length) {
            re.lastIndex = pos;
            m = re.exec(src);
            if (!m)
                return bad;
            if (m[1] !== undefined)
                tokens.push({ t: "n", v: parseFloat(m[1]) });
            else if (m[2] !== undefined)
                tokens.push({ t: "w", v: m[2] });
            else
                tokens.push({ t: "o", v: m[3] });
            pos = re.lastIndex;
        }
        let i = 0;
        let sawOperation = false;
        const peek = () => tokens[i];
        const isOp = v => tokens[i] && tokens[i].t === "o" && tokens[i].v === v;
        let fail = false;

        function primary() {
            const tk = tokens[i];
            if (!tk) { fail = true; return 0; }
            if (tk.t === "n") { i++; return tk.v; }
            if (tk.t === "w") {
                i++;
                if (Object.prototype.hasOwnProperty.call(root.constants, tk.v))
                    return root.constants[tk.v];
                if (Object.prototype.hasOwnProperty.call(root.functions, tk.v) && isOp("(")) {
                    sawOperation = true;
                    i++;
                    const a = additive();
                    if (!isOp(")")) { fail = true; return 0; }
                    i++;
                    return root.functions[tk.v](a);
                }
                fail = true;
                return 0;
            }
            if (isOp("(")) {
                sawOperation = true;
                i++;
                const a = additive();
                if (!isOp(")")) { fail = true; return 0; }
                i++;
                return a;
            }
            fail = true;
            return 0;
        }
        function unary() {
            if (isOp("-")) { i++; return -unary(); }
            if (isOp("+")) { i++; return unary(); }
            return power();
        }
        function power() {
            const base = primary();
            if (isOp("^")) {
                i++;
                sawOperation = true;
                return Math.pow(base, unary());
            }
            return base;
        }
        function multiplicative() {
            let a = unary();
            while (!fail && (isOp("*") || isOp("/") || isOp("%"))) {
                const op = tokens[i].v;
                i++;
                sawOperation = true;
                const b = unary();
                a = op === "*" ? a * b : op === "/" ? a / b : a % b;
            }
            return a;
        }
        function additive() {
            let a = multiplicative();
            while (!fail && (isOp("+") || isOp("-"))) {
                const op = tokens[i].v;
                i++;
                sawOperation = true;
                const b = multiplicative();
                a = op === "+" ? a + b : a - b;
            }
            return a;
        }

        const value = additive();
        if (fail || i !== tokens.length || !sawOperation || !isFinite(value))
            return bad;
        return { ok: true, value: value, text: root.format(value) };
    }

    // 0.1+0.2 -> 0.3: round away binary noise, no exponent for sane sizes.
    function format(v) {
        let r = parseFloat(v.toPrecision(12));
        if (Math.abs(r) >= 1e15 || (r !== 0 && Math.abs(r) < 1e-9))
            return r.toExponential(6).replace(/\.?0+e/, "e");
        return String(r);
    }
}
