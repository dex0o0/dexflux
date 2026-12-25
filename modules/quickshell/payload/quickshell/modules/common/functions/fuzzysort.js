.pragma library

// Small Quickshell-oriented fuzzy matcher.
// It keeps the prepare()/go() API used by AppSearch without a runtime package.

function normalize(value) {
    return String(value ?? "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
}

function prepare(target) {
    const text = String(target ?? "");
    return { _dexfluxPrepared: true, target: text, _targetLower: normalize(text) };
}

function readPath(object, path) {
    if (typeof path === "function") return path(object);
    if (Array.isArray(path)) return path.reduce((value, key) => value == null ? undefined : value[key], object);
    return String(path).split(".").reduce((value, key) => value == null ? undefined : value[key], object);
}

function scoreToken(token, target) {
    if (!token) return { score: 1, indexes: [] };
    const exact = target.indexOf(token);
    if (exact >= 0) {
        const indexes = [];
        for (let i = 0; i < token.length; i++) indexes.push(exact + i);
        const prefixBonus = exact === 0 ? 0.35 : 0.18 / (1 + exact);
        return { score: 0.72 + prefixBonus + 0.12 / (1 + Math.max(0, target.length - token.length)), indexes };
    }
    const indexes = [];
    let cursor = 0;
    let gaps = 0;
    for (let i = 0; i < token.length; i++) {
        const found = target.indexOf(token[i], cursor);
        if (found < 0) return null;
        if (indexes.length > 0) gaps += found - cursor;
        indexes.push(found);
        cursor = found + 1;
    }
    const compactness = token.length / Math.max(token.length, gaps + token.length);
    const startBonus = indexes[0] === 0 ? 0.18 : 0.08 / (1 + indexes[0]);
    const lengthPenalty = Math.min(0.2, Math.max(0, target.length - token.length) * 0.003);
    return { score: Math.max(0, 0.4 + 0.35 * compactness + startBonus - lengthPenalty), indexes };
}

function match(search, target) {
    const query = normalize(search).trim();
    const value = normalize(target);
    if (!query || !value) return null;
    const tokens = query.split(/\s+/).filter(Boolean);
    const allIndexes = [];
    let total = 0;
    for (const token of tokens) {
        const part = scoreToken(token, value);
        if (!part) return null;
        total += part.score;
        allIndexes.push(...part.indexes);
    }
    const indexes = [...new Set(allIndexes)].sort((a, b) => a - b);
    return { score: Math.max(0, Math.min(1, total / tokens.length)), indexes };
}

function go(search, targets, options = {}) {
    const results = [];
    const threshold = Number(options.threshold ?? 0);
    const limit = options.all ? Infinity : Number(options.limit ?? Infinity);
    for (const object of targets ?? []) {
        const rawTarget = options.key ? readPath(object, options.key) : object;
        if (rawTarget == null) continue;
        const target = rawTarget && rawTarget._dexfluxPrepared ? rawTarget.target : String(rawTarget);
        const result = match(search, target);
        if (!result || result.score < threshold) continue;
        results.push({ target, obj: object, score: result.score, indexes: result.indexes });
    }
    results.sort((a, b) => b.score - a.score);
    results.total = results.length;
    return results.slice(0, Math.max(0, limit));
}

function single(search, target) {
    const text = target && target._dexfluxPrepared ? target.target : String(target ?? "");
    const result = match(search, text);
    return result ? { target: text, score: result.score, indexes: result.indexes } : null;
}

function highlight(result, open = "<b>", close = "</b>") {
    if (!result || !Array.isArray(result.indexes)) return String(result?.target ?? "");
    const matches = new Set(result.indexes);
    let output = "";
    let active = false;
    for (let i = 0; i < result.target.length; i++) {
        const selected = matches.has(i);
        if (selected && !active) output += open;
        if (!selected && active) output += close;
        output += result.target[i];
        active = selected;
    }
    if (active) output += close;
    return output;
}

function cleanup() {}
