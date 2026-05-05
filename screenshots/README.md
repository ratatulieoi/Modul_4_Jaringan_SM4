# Screenshot Index — Modul 4

Screenshot terminal yang menjadi bukti utama pemenuhan rubrik
(§11 modul) dan Definition of Done (§13). Disengaja minimal supaya
tiap screenshot benar-benar mewakili satu butir penilaian.

1. `01-ping-cross-subnet.png` — adm01 (LAN-A `10.10.10.10`) menambahkan
   static route ke `10.20.10.0/24` lalu berhasil ping cli01
   (`10.20.10.2`). Sekaligus bukti **routing + IP forwarding + static
   route** semuanya jalan (rubrik 30 + 15 poin).
2. `02-tcpdump-icmp.png` — `tcpdump -i enp0s8 icmp` di srv01 saat ping
   pada (1) berlangsung. Terlihat ICMP echo request & reply dengan
   src/dst yang benar (rubrik 15 poin).
3. `03-tcpdump-ssh-handshake.png` — `tcpdump -i any tcp port 22` di
   srv01 saat adm01 SSH ke cli01. Terlihat `Flags [S]`, `[S.]`, `[.]`
   = SYN, SYN-ACK, ACK (rubrik 20 poin).

Catatan tambahan: bukti tekstual lengkap (output mentah `tcpdump`,
`ip route`, `sysctl`, NAT, dll.) ada di folder `evidence/`.
