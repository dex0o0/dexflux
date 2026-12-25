/** Formats a string according to the args that are passed in. */
function format(str, ...args) {
    return str.replace(/{(\d+)}/g, (match, index) => typeof args[index] !== "undefined" ? args[index] : match);
}

function getDomain(url) {
    const match = url.match(/^(?:https?:\/\/)?(?:www\.)?([^\/]+)/);
    return match ? match[1] : null;
}

function getBaseUrl(url) {
    const match = url.match(/^(https?:\/\/[^\/]+)(\/.*)?$/);
    return match ? match[1] : null;
}

function shellSingleQuoteEscape(str) {
    return String(str).replace(/'/g, "'\\''");
}

function escapeHtml(str) {
    if (typeof str !== "string") return str;
    return str.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\"/g, "&quot;").replace(/'/g, "&#39;");
}
