.pragma library

// $PAPUPD,hhmmss.ss,lat_deg,lon_deg,alt_m,hacc_m,vacc_m,heading_deg,heading_acc_deg,flags
// Checksum is added by the transport.
// The flag comes from the mode, never from the user: align = 0, nav = 1.
// Nav never carries a heading (the autopilot ignores it in nav).
const Mode = { Align: 0, Nav: 1 }

// Shared by every dialog instance (.pragma library): the map opens a new dialog per click,
// so this must outlive any one dialog. Set by a successful ALIGN send, cleared when the
// user confirms OK on the NAV prompt.
const sendState = { lastSentAlign: false }

// fields: [utc, lat, lon, alt, hacc, vacc, heading, headingAcc]
function sentenceFromFields(fields, mode) {
    if (fields.length !== 8 || (mode !== Mode.Align && mode !== Mode.Nav)) return ""
    const cleaned = fields.map(function(field) { return String(field).trim() })
    for (let i = 0; i < cleaned.length; ++i) {
        if (/[^\x20-\x7e]|[,$*!]/.test(cleaned[i])) return ""
    }

    // heading is align only
    if (mode === Mode.Nav) {
        cleaned[6] = ""
        cleaned[7] = ""
    }

    const decimal = /^[+-]?(?:\d+(?:\.\d*)?|\.\d+)$/
    function optionalNumber(text) {
        if (!text.length) return null
        if (!decimal.test(text)) return NaN
        const value = Number(text)
        return isFinite(value) ? value : NaN
    }

    // UTC is optional
    if (cleaned[0].length && !/^(?:[01]\d|2[0-3])[0-5]\d[0-5]\d(?:\.\d+)?$/.test(cleaned[0])) return ""

    const latitude = optionalNumber(cleaned[1])
    const longitude = optionalNumber(cleaned[2])
    const altitude = optionalNumber(cleaned[3])
    const hAcc = optionalNumber(cleaned[4])
    const vAcc = optionalNumber(cleaned[5])
    const heading = optionalNumber(cleaned[6])
    const headingAcc = optionalNumber(cleaned[7])
    const values = [latitude, longitude, altitude, hAcc, vAcc, heading, headingAcc]
    for (let i = 0; i < values.length; ++i) {
        if (values[i] !== null && isNaN(values[i])) return ""
    }

    // position: both or neither, within range
    if ((latitude === null) !== (longitude === null)) return ""
    if (latitude !== null && (latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180)) return ""

    // heading in degrees, accuracy only meaningful with a heading
    if (heading !== null && (heading < -180 || heading > 360)) return ""
    if (heading === null) cleaned[7] = ""

    // accuracies are 1-sigma and must be positive when given (blank: 5 m / 5 deg on the autopilot)
    if ((hAcc !== null && hAcc <= 0) || (vAcc !== null && vAcc <= 0) ||
            (heading !== null && headingAcc !== null && headingAcc <= 0)) return ""

    // nav is only useful with a position; align may be heading-only or a bare mode request
    if (mode === Mode.Nav && latitude === null) return ""

    return "$PAPUPD," + cleaned.join(",") + "," + String(mode)
}