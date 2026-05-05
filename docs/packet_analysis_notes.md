# Packet Analysis Notes — Modul 4

Catatan jawaban pertanyaan teori pada §10.2 modul, plus rangkuman
hasil `tcpdump` yang dijalankan saat lab.

## 1. Apa itu ARP?

**ARP (Address Resolution Protocol)** adalah protokol layer 2 yang
mencari **MAC address** dari sebuah **IP address** di subnet lokal.
Sebelum host A mengirim paket IP ke host B (di subnet yang sama),
host A harus tahu MAC tujuan dulu — paket Ethernet butuh `dst MAC`
untuk dikirim ke kabel.

Cara kerja ringkas:

1. Host A broadcast: *"Who has 10.10.10.10? Tell 10.10.10.11"*
   (frame dengan dst MAC `ff:ff:ff:ff:ff:ff`).
2. Host yang punya IP itu menjawab unicast: *"10.10.10.10 is at 08:00:27:..."*.
3. Host A simpan mapping di **ARP cache** (`ip neigh show`) supaya
   tidak bertanya tiap kali.

ARP **hanya berlaku per-subnet**. Untuk tujuan di subnet lain,
host A tidak ARP IP tujuan akhir; dia ARP IP **gateway**, dan
mengirim paket ke MAC gateway.

## 2. Bedanya ICMP vs TCP?

| Aspek            | ICMP                              | TCP                                  |
|------------------|-----------------------------------|--------------------------------------|
| Layer            | 3 (network)                       | 4 (transport)                        |
| Connection       | Connectionless                    | Connection-oriented (3-way handshake)|
| Reliability      | Tidak ada (best-effort)           | Reliable (ACK, retransmit, ordering) |
| Port             | Tidak punya port                  | Pakai port (mis. 22, 80, 443)        |
| Use case         | Kontrol jaringan: ping, traceroute, error reporting | Aplikasi data: SSH, HTTP, dll. |
| Ukuran header    | 8 byte                            | 20 byte (minimum)                    |

ICMP fokus pada *"apakah host hidup, apa error jaringan"*.
TCP fokus pada *"kirim byte stream antar aplikasi dengan urut & utuh"*.

## 3. Apa Fungsi SYN?

`SYN` (Synchronize) adalah flag pada TCP header yang menandai
**permulaan koneksi**. SYN membawa **Initial Sequence Number (ISN)**
client. Server akan membalas dengan `SYN, ACK` (mengakui ISN client +
mengirim ISN-nya sendiri). Client membalas `ACK` terakhir.

Ini disebut **TCP 3-way handshake**:

```
client            server
  | --- SYN  seq=x ----------> |
  | <-- SYN, ACK seq=y ack=x+1 |
  | --- ACK  ack=y+1 --------> |
   <- koneksi established ->
```

Tanpa SYN, tidak ada koneksi TCP. SYN juga menyatakan "saya siap
sinkron sequence number" — itu kenapa namanya "synchronize", bukan
sekadar "start".

## 4. Kenapa Ping Bisa Gagal Tapi SSH Jalan?

Beberapa alasan umum:

1. **Firewall block ICMP saja.**
   Banyak admin block ICMP echo (`iptables ... -p icmp --icmp-type echo-request -j DROP`)
   tapi membiarkan TCP/22. Hasil: ping timeout, SSH connect.

2. **ICMP rate-limit.**
   Linux defaultnya rate-limit ICMP error/echo
   (`net.ipv4.icmp_ratelimit`). Ping pertama lolos, lanjutan didrop.
   SSH pakai TCP, tidak terdampak.

3. **Hanya routing balik yang putus untuk ICMP.**
   Mis. ada NAT/PAT di tengah yang melayani TCP (state-aware) tapi
   tidak melayani ICMP. SSH state ter-track, ICMP tidak.

4. **MTU / fragmentation.**
   Paket ICMP besar (`ping -s 4000`) tidak lewat tunnel ber-MTU kecil
   tapi SSH (TCP) negosiasi MSS otomatis.

Intinya: **ping bukan satu-satunya test konektivitas**. Ping hijau
bukan berarti aplikasi jalan; ping merah bukan berarti aplikasi mati.

## 5. Apa Arti TTL?

**TTL (Time To Live)** adalah field 8-bit pada IP header (nilai 0–255)
yang dikurangi 1 setiap kali paket dilewatkan oleh **router**.
Saat TTL mencapai 0, router membuang paket dan mengirim ICMP
*"Time exceeded"* kembali ke source.

Tujuannya:

- **Mencegah loop tak hingga.** Kalau routing salah dan paket berputar,
  TTL akan habis dan paket berhenti.
- **Mengindikasikan jumlah hop.** Tool `traceroute` justru memanfaatkan
  ini: kirim paket TTL=1 → router pertama balas "Time exceeded";
  TTL=2 → router kedua balas; dst.

Default TTL OS:

| OS              | Default TTL |
|-----------------|-------------|
| Linux           | 64          |
| Windows         | 128         |
| Cisco IOS       | 255         |

Pada lab ini, hasil `tcpdump` menunjukkan ICMP echo request dari adm01
dengan TTL 64 saat keluar; saat sampai di cli01 TTL = 63 (berkurang 1
karena melewati srv01 sebagai router). Ini bukti konkret routing
**bekerja**, bukan sekadar bridging.

## 6. Rangkuman Bukti `tcpdump`

| Test            | File evidence              | Yang terlihat                              |
|-----------------|----------------------------|--------------------------------------------|
| ICMP adm01→cli01| `evidence/tcpdump_icmp.txt`| `ICMP echo request` lalu `echo reply`, src `10.10.10.10` dst `10.20.10.2`, TTL turun 1 di srv01 |
| TCP SSH adm01→cli01 | `evidence/tcpdump_ssh.txt` | Paket `Flags [S]` → `[S.]` → `[.]` (SYN, SYN-ACK, ACK) di port 22 |
| ARP LAN-A       | `evidence/tcpdump_icmp.txt` (header) | `Request who-has 10.10.10.11 tell 10.10.10.10` |

Semua hasil menunjukkan paket sampai dengan IP source/destination yang
masuk akal sesuai topologi pada `routing_design_v1.md`.
