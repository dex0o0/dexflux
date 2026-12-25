function toPlainObject(qtObj) {
    if (qtObj === null || typeof qtObj !== "object") return qtObj;
    if (Array.isArray(qtObj)) return qtObj.map(toPlainObject);
    const result = {};
    for (const key in qtObj) {
        if (typeof qtObj[key] !== "function" && !key.startsWith("objectName") && !key.startsWith("children") && !key.startsWith("object") && !key.startsWith("parent") && !key.startsWith("metaObject") && !key.startsWith("destroyed") && !key.startsWith("reloadableId")) {
            result[key] = toPlainObject(qtObj[key]);
        }
    }
    return result;
}

function applyToQtObject(qtObj, jsonObj) {
    if (!qtObj || typeof jsonObj !== "object" || jsonObj === null) return;
    for (const key in jsonObj) {
        if (!Object.prototype.hasOwnProperty.call(qtObj, key)) continue;
        const value = qtObj[key];
        const jsonValue = jsonObj[key];
        if (value && typeof value === "object" && !Array.isArray(value)) applyToQtObject(value, jsonValue);
        else qtObj[key] = jsonValue;
    }
}
