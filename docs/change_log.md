# Change Log — lab-admin (Modul 4)

Format setiap entri: `YYYY-MM-DD HH:MM — host — perubahan — alasan — evidence`.

Lanjutan dari `change_log.md` Modul 2. Modul 4 fokus pada perubahan
peran `srv01` menjadi router internal antara LAN-A dan LAN-B.

## Modul 4 — 2026-05-05

1. **2026-05-05 08:30 — srv01 — Tambah NIC kedua (LAN-A) dan ketiga (LAN-B) di VirtualBox**
   srv01 sekarang punya 3 adapter: NAT, LAN-A (Internal Network `lanA`),
   LAN-B (Internal Network `lanB`). cli01 dipindahkan dari LAN-A ke LAN-B.
   Evidence: `evidence/route_table_srv01.txt` (bagian `IP A`).

2. **2026-05-05 08:42 — srv01 — Konfigurasi IP statik LAN-A & LAN-B via nmcli**
   `enp0s8` → `lanA` `10.10.10.11/24`, `enp0s9` → `lanB` `10.20.10.1/24`.
   Tidak ada gateway karena srv01 *adalah* gateway untuk kedua LAN.
   Evidence: `evidence/route_table_srv01.txt`,
   `configs/routing_commands.txt` (bagian §1).

3. **2026-05-05 08:50 — cli01 — Pindah ke LAN-B, set IP & gateway**
   `lan0` → `10.20.10.2/24`, gateway `10.20.10.1`.
   Test: `ping 10.20.10.1` OK.
   Evidence: `configs/routing_commands.txt` (bagian §1.3).

4. **2026-05-05 09:05 — srv01 — Aktifkan IP forwarding (sementara + permanen)**
   `sysctl -w net.ipv4.ip_forward=1` untuk runtime; tambah file
   `/etc/sysctl.d/99-routing.conf` agar persistent setelah reboot.
   Validasi `sysctl net.ipv4.ip_forward = 1` setelah reboot test.
   Evidence: `evidence/ip_forward_check.txt`.

5. **2026-05-05 09:20 — adm01 — Tambah static route ke LAN-B**
   `sudo ip route add 10.20.10.0/24 via 10.10.10.11`.
   Setelah ini `ping 10.20.10.2` OK dari adm01 (sebelumnya
   "Network is unreachable").
   Evidence: `evidence/route_table_srv01.txt` (bagian `ROUTE_ADM01`),
   `configs/routing_commands.txt` (bagian §3).

6. **2026-05-05 09:35 — srv01 — Capture ICMP dengan tcpdump**
   `sudo tcpdump -i enp0s8 -n icmp -c 8` saat adm01 ping cli01.
   Terlihat echo request dari `10.10.10.10` → `10.20.10.2` dan reply
   sebaliknya. TTL turun dari 64 menjadi 63 di sisi cli01.
   Evidence: `evidence/tcpdump_icmp.txt`.

7. **2026-05-05 09:50 — srv01 — Capture TCP handshake SSH**
   `sudo tcpdump -i any -n tcp port 22 -c 12` saat adm01 SSH ke cli01.
   Terlihat berturut-turut `Flags [S]`, `[S.]`, `[.]` — SYN, SYN-ACK,
   ACK. Lalu data ditukar.
   Evidence: `evidence/tcpdump_ssh.txt`.

8. **2026-05-05 10:05 — srv01 — Pasang nftables masquerade (BONUS)**
   Buat table `ip nat` + chain `postrouting` dengan rule
   `oifname "enp0s3" masquerade`. Dump dengan `nft list ruleset`.
   Test: dari cli01 `ping 8.8.8.8` OK (sebelumnya "Destination Net Unreachable").
   Evidence: `configs/nftables_nat.nft`,
   `evidence/route_table_srv01.txt` (bagian `NFT_RULESET`).

9. **2026-05-05 10:20 — semua host — Tulis script `net-check.sh`**
   Script kecil untuk audit cepat: `ip a`, `ip r`, `sysctl ip_forward`,
   `ping -c 2` ke gateway dan ke remote subnet. Disimpan di
   `scripts/net-check.sh`, mode 755. Tidak diinstall ke `/usr/local/bin`
   karena masih versi lab.
   Evidence: file script + log eksekusi pada `evidence/route_table_srv01.txt`
   (bagian `NET_CHECK`).
