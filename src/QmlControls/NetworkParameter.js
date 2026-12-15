.pragma library

function isAddress(name) {
    return ["NET_CFG_IPADDR", "NET_CFG_NETMASK", "NET_CFG_ROUTER", "NET_CFG_DNS"].indexOf(name) !== -1
}

function isNetwork(name) {
    return isAddress(name) || name === "NET_CFG_PROTO"
}

function protocolLabels() {
    return ["None", "Static", "DHCP", "Fallback"]
}

function display(name, value) {
    if (isAddress(name)) {
        var bits = Number(value) >>> 0
        return [bits >>> 24, (bits >>> 16) & 255, (bits >>> 8) & 255, bits & 255].join(".")
    }
    if (name === "NET_CFG_PROTO") {
        return protocolLabels()[Number(value)] || String(value)
    }
    return String(value)
}

// Match Maritime_INS_CFG.py: network byte order, represented as signed int32.
function parseAddress(text) {
    var parts = text.trim().split(".")
    if (parts.length !== 4) return null
    var bits = 0
    for (var i = 0; i < parts.length; ++i) {
        if (!/^[0-9]{1,3}$/.test(parts[i]) || Number(parts[i]) > 255) return null
        bits = (bits << 8) | Number(parts[i])
    }
    return bits
}
