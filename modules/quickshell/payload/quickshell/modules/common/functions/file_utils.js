/**
 * Converts a Qt URL or string path into a local filesystem path.
 * @param {url|string} value
 * @returns {string}
 */
function trimFileProtocol(value) {
    if (value && typeof value.toLocalFile === "function") {
        return value.toLocalFile();
    }

    const path = value == null ? "" : value.toString();
    return path.startsWith("file://")
        ? decodeURIComponent(path.slice(7))
        : path;
}
