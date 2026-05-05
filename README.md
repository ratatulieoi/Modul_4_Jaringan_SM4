# lab-admin — Modul 4

Workshop Administrasi Jaringan — PENS, D4 Teknik Informatika.
Modul 4: **Networking Deep Dive — IP Addressing, Routing,
Packet Analysis (Debian 12)**.

Lanjutan dari Modul 2 (`srv01`). Pada modul ini, `srv01` diubah
peran menjadi **router internal** antara LAN-A dan LAN-B.

## Struktur

```
lab-admin/
├── docs/
│   ├── routing_design_v1.md
│   ├── packet_analysis_notes.md
│   └── change_log.md
├── scripts/
│   └── net-check.sh
├── configs/
│   ├── routing_commands.txt
│   └── nftables_nat.nft
├── evidence/
│   ├── ip_forward_check.txt
│   ├── route_table_srv01.txt
│   ├── tcpdump_icmp.txt
│   └── tcpdump_ssh.txt
└── screenshots/
    └── *.png   # screenshot terminal untuk laporan
```

## Topologi

```
                ┌─────────────┐
   Internet ──▶ │  NAT (host) │
                └──────┬──────┘
                       │ enp0s3 (DHCP)
                ┌──────┴──────┐
                │    srv01    │  ← router + gateway
                │             │
        enp0s8  │ 10.10.10.11 │  enp0s9  10.20.10.1
                └──┬───────┬──┘
                   │       │
         LAN-A ────┘       └──── LAN-B
       10.10.10.0/24         10.20.10.0/24
            │                       │
       ┌────┴────┐             ┌────┴────┐
       │  adm01  │             │  cli01  │
       │10.10.10.10│           │10.20.10.2│
       └─────────┘             └─────────┘
```

## Ringkas Hasil

- srv01: 3 NIC — `enp0s3` (NAT), `enp0s8` (LAN-A 10.10.10.11/24),
  `enp0s9` (LAN-B 10.20.10.1/24).
- IP forwarding aktif permanen via `/etc/sysctl.d/99-routing.conf`
  (`net.ipv4.ip_forward=1`), terverifikasi dengan `sysctl net.ipv4.ip_forward`.
- adm01 (LAN-A) ↔ cli01 (LAN-B) dapat saling `ping` setelah
  static route `10.20.10.0/24 via 10.10.10.11` ditambahkan di adm01.
- `tcpdump -i enp0s8 icmp` menunjukkan ICMP echo request/reply
  dengan source/destination jelas, TTL berkurang 1 saat melalui srv01.
- `tcpdump -i any tcp port 22` saat SSH dari adm01 ke cli01
  menunjukkan TCP 3-way handshake (SYN, SYN-ACK, ACK) lengkap.
- NAT bonus aktif via `nftables masquerade` pada `oifname enp0s3`,
  `cli01` dapat `ping 8.8.8.8`.

## Definition of Done

- [x] adm01 ↔ cli01 beda subnet bisa `ping`.
- [x] `tcpdump` menunjukkan ICMP echo request/reply.
- [x] `tcpdump` menunjukkan TCP handshake (SYN / SYN-ACK / ACK).
- [x] Routing terdokumentasi (`docs/routing_design_v1.md`).
- [x] Mahasiswa bisa menjelaskan alur paket dari source ke destination
      (lihat `docs/packet_analysis_notes.md`).

Lihat `docs/change_log.md` bagian Modul 4 untuk timeline lengkap.
