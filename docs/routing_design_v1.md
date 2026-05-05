# Routing Design v1 — srv01 sebagai Router Internal

Dokumen ini mencatat desain jaringan Modul 4 di lab `lab-admin`,
lanjutan dari baseline Modul 2. Pada modul ini `srv01` berubah peran
dari "server tunggal di satu subnet" menjadi **router internal**
yang menghubungkan dua LAN privat.

## 1. IP Plan

| Host  | Interface | Subnet         | IP            | Peran              |
|-------|-----------|----------------|---------------|--------------------|
| srv01 | `enp0s3`  | NAT (host-only)| via DHCP      | Akses internet      |
| srv01 | `enp0s8`  | LAN-A `10.10.10.0/24` | `10.10.10.11/24` | Gateway LAN-A |
| srv01 | `enp0s9`  | LAN-B `10.20.10.0/24` | `10.20.10.1/24`  | Gateway LAN-B |
| adm01 | `lan0`    | LAN-A          | `10.10.10.10/24` (gw `10.10.10.11`) | Admin workstation |
| cli01 | `lan0`    | LAN-B          | `10.20.10.2/24`  (gw `10.20.10.1`)  | Client biasa      |

Block CIDR sengaja tidak overlap. Subnet mask `/24` cukup untuk lab
(maksimal 254 host per LAN, kita hanya pakai 1–2 host per LAN).

## 2. Routing Logic

Ada tiga "layer" routing yang harus benar agar paket adm01 → cli01
sampai dan kembali:

1. **adm01** harus tahu bahwa `10.20.10.0/24` tidak local.
   Tanpa default gateway, adm01 akan menjawab "Network is unreachable".
   Solusi: tambahkan static route
   `ip route add 10.20.10.0/24 via 10.10.10.11`.
   Alternatif lebih simpel: jadikan `10.10.10.11` sebagai default
   gateway di adm01 (`nmcli con modify lan0 ipv4.gateway 10.10.10.11`).

2. **srv01** harus mau **forward** paket antar interface.
   Default Linux: `net.ipv4.ip_forward=0` → paket masuk dari `enp0s8`
   tujuan `10.20.10.x` akan **didrop** di IP layer karena bukan
   ditujukan untuk srv01 sendiri.
   Solusi: `net.ipv4.ip_forward=1` (lihat `configs/routing_commands.txt`
   bagian §2 dan `evidence/ip_forward_check.txt`).

3. **cli01** harus tahu jalan balik ke `10.10.10.0/24`.
   Tanpa default gateway `10.20.10.1`, cli01 menerima ICMP echo request
   tapi tidak bisa mengembalikan echo reply → ping akan timeout.
   Solusi: set `ipv4.gateway 10.20.10.1` di cli01.

## 3. Kenapa Butuh Gateway?

Saat sebuah host hendak mengirim paket, kernel memutuskan rutenya
dari **routing table**:

```
ip route
```

- Jika destination IP cocok dengan subnet pada salah satu interface
  lokal (misal `10.10.10.0/24` di adm01), paket dikirim langsung
  ke MAC address tujuan via **ARP** pada layer 2.
- Jika tidak cocok dengan subnet lokal manapun, kernel mencari rute
  yang lebih spesifik, dan terakhir jatuh ke `default via <gateway>`.
  Paket dikirim ke MAC address **gateway** (bukan MAC tujuan akhir),
  dengan IP destination tetap = IP tujuan akhir. Inilah yang membuat
  router seperti srv01 bisa melanjutkan paket ke subnet berikutnya.

Tanpa gateway, host hanya bisa berkomunikasi dengan tetangga di
subnet yang sama.

## 4. Forwarding vs Routing

Sering tertukar:

- **Routing** = proses **memilih** rute (mengisi/membaca routing table).
- **Forwarding** = proses **mengirim ulang** paket dari satu interface
  ke interface lain berdasarkan routing table.

Linux selalu melakukan routing untuk dirinya sendiri, tetapi
forwarding (untuk orang lain) **harus diaktifkan eksplisit**
(`net.ipv4.ip_forward=1`). Ini fitur keamanan default.

## 5. NAT (Bonus)

Agar host di LAN-B bisa mengakses internet via srv01, srv01 harus
melakukan **source NAT (masquerade)** pada interface yang menuju
internet (`enp0s3`):

```
nft add table ip nat
nft add chain ip nat postrouting { type nat hook postrouting priority 100 \; }
nft add rule ip nat postrouting oifname "enp0s3" masquerade
```

Konfigurasi disimpan di `configs/nftables_nat.nft` agar persistent
(loaded oleh service `nftables.service`).

## 6. Validasi

Tiga test wajib lulus:

1. `ping` antar subnet (adm01 ↔ cli01).
2. `tcpdump` membaca ICMP dengan source/dest yang benar.
3. `tcpdump` membaca SYN / SYN-ACK / ACK saat SSH antar subnet.

Lihat `evidence/` untuk hasil aktual.
