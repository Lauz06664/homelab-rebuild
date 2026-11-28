# Netzwerktopologie

Physische Verkabelung und Segmentierung des Heimnetzes (UniFi). Reine Bestandsaufnahme — Details und Firewall-Regeln siehe [`../docs/Zielzustand.md`](../docs/Zielzustand.md#netzwerktopologie-unifi).

## Physische Struktur

```mermaid
flowchart TD
    INET[Internet]
    UDM["UDM SE<br/>Gateway / Router / Firewall"]
    SW["USW Pro Max 24 PoE<br/>STP Root"]
    AP1["U7 Pro Unten<br/>Uplink 2,5 GbE"]
    AP2["U7 Outdoor<br/>Uplink FE (100 Mbit) ⚠"]
    AP3["U7 Pro Oben<br/>Uplink FE (100 Mbit) ⚠"]

    INET -->|WAN| UDM
    UDM -->|SFP+ 10 GbE, Port 11| SW
    SW -->|Port 17| AP1
    SW -->|Port 21| AP2
    SW -->|Port 22| AP3
```

**Bekannte Auffälligkeiten** (siehe `docs/Offene-Punkte.md`): U7 Outdoor und U7 Pro Oben verhandeln nur FE (100 Mbit) statt 2,5 GbE — nach einem Neustart kurzzeitig 2,5G, sinkt dann über die Zeit wieder ab, was eher auf Auto-Negotiation/Kabelqualität als auf einen fix konfigurierten Port hindeutet. Der USW Flex Mini (war seit rund 118 Tagen offline) wurde inzwischen aus dem Controller entfernt.

## VLAN-Segmentierung

```mermaid
flowchart LR
    subgraph Zone_Internal["Firewall-Zone: Internal"]
        MGMT["Management VLAN 1"]
        TRUST["Trusted VLAN 10"]
        SRV["Server VLAN 30"]
        IOT["IoT VLAN 178<br/>(isoliert per Regel)"]
    end
    subgraph Zone_Hotspot["Firewall-Zone: Hotspot"]
        GUEST["Guest VLAN 20"]
    end

    MGMT -->|voller Zugriff| TRUST
    MGMT -->|voller Zugriff| SRV
    MGMT -->|voller Zugriff| IOT
    TRUST -->|erlaubt| SRV
    TRUST -->|erlaubt| IOT
    SRV -->|erlaubt| IOT
    IOT -.->|nur begrenzt, u.a. Port 53| SRV
    GUEST -.->|nur Internet, isoliert| INET2[Internet]
    HA(["VM 110 · Home Assistant<br/>2 NICs"])
    HA ===|enp6s18 · 192.168.30.12| SRV
    HA ===|enp6s19 · 192.168.178.121| IOT
```

Kernprinzip: IoT ist per Default gegen alle internen Netze geblockt, mit einer schmalen Ausnahme für begrenzten Zugriff auf das Server-VLAN (u. a. DNS). Management und Trusted haben vollen internen Zugriff. Guest ist über die vordefinierte Hotspot-Zone komplett isoliert.

**Seit 28.11.2026:** Home Assistant hängt mit einer zweiten NIC direkt im IoT-VLAN (Xiaomi miio und Shelly Gen1 funktionieren nur im selben Subnetz). Diese Verbindung läuft nicht über die UniFi-Firewall — bewusste Entscheidung, siehe [`../docs/ioBroker-Migration.md`](../docs/ioBroker-Migration.md).
