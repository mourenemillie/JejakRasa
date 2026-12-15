# Rootie / House of Rooties

Aplikasi Flutter toko kue dan dessert.

## Konfigurasi

Konfigurasi nama aplikasi, prefix kelompok, data toko, dan API key berada di
`lib/config/app_config.dart`. Kredensial admin tidak di-hardcode; autentikasi
menggunakan kredensial yang disediakan pengguna.

Aplikasi hanya mendukung pemesanan online melalui Pickup atau Delivery.
Keranjang dikelola lokal dan dikosongkan lewat `DELETE /cart` setelah checkout
dikonfirmasi. Checkout serta status pesanan adalah simulasi UI; aplikasi tidak
mengirim permintaan pembuatan pesanan.
