import QtQuick
import QtTest
import "../../src/QmlControls/NetworkParameter.js" as NetworkParameter

TestCase {
    name: "NetworkParameter"
    function test_addresses_data() {
        return [
            {tag: "IP", text: "192.168.0.3", value: -1062731773},
            {tag: "router", text: "192.168.0.254", value: -1062731522},
            {tag: "mask", text: "255.255.255.0", value: -256},
            {tag: "reference", text: "10.10.0.1", value: 168427521},
            {tag: "zero", text: "0.0.0.0", value: 0},
            {tag: "max", text: "255.255.255.255", value: -1},
            {tag: "signed boundary", text: "128.0.0.0", value: -2147483648}
        ]
    }
    function test_addresses(data) {
        compare(NetworkParameter.parseAddress(data.text), data.value)
        for (const name of ["NET_CFG_IPADDR", "NET_CFG_NETMASK", "NET_CFG_ROUTER", "NET_CFG_DNS"]) {
            verify(NetworkParameter.isAddress(name))
            compare(NetworkParameter.display(name, data.value), data.text)
        }
    }
    function test_invalid() {
        for (const text of ["", "1.2.3", "1.2.3.4.5", "256.0.0.1", "-1.0.0.0", "1e2.0.0.1", "a.b.c.d", "1..2.3", "1.2.3.4; reboot"]) {
            compare(NetworkParameter.parseAddress(text), null)
        }
        compare(NetworkParameter.parseAddress(" 192.168.0.3 "), -1062731773)
        verify(!NetworkParameter.isNetwork("MAV_2_REMOTE_IP"))
    }
    function test_protocols() {
        const names = ["None", "Static", "DHCP", "Fallback"]
        for (var i = 0; i < names.length; ++i) compare(NetworkParameter.display("NET_CFG_PROTO", i), names[i])
        compare(NetworkParameter.display("NET_CFG_PROTO", 4), "4")
    }
}
