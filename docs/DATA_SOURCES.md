# Sumber data dan lisensi

| Data | Sumber | Lisensi / ketentuan |
|---|---|---|
| Teks Arab Uthmani | The Noble Qur'an Encyclopedia (quranenc.com), via npm `quran-json` 3.1.2 | CC BY-SA 4.0 (paket) |
| Terjemahan Indonesia | Kementerian Agama RI, via quranenc.com | idem |
| Terjemahan Inggris | Saheeh International, via tanzil.net | idem; ketentuan Tanzil: non-komersial |
| Transliterasi | tanzil.net | idem |
| Juz, halaman | npm `quran-meta` 7.1.0 | MIT |
| Murottal per ayat | cdn.islamic.network (AlQuran.cloud): streaming/unduh untuk penggunaan pribadi non-komersial | tidak dibundel di APK |
| Azan | Internet Archive `MakkahAzan`: azan Jumat dan azan Subuh Masjidil Haram (diunggah "Maahir", 2009) | Ditandai Public Domain oleh pengunggah; kepemilikan asli tidak bisa diverifikasi (diunduh saat dipakai) |
| Foto Masjid Nabawi | Wikimedia Commons, [Al Masjid an Nabawi.jpg](https://commons.wikimedia.org/wiki/File:Al_Masjid_an_Nabawi.jpg), Aymanzaid2 | CC BY-SA 4.0; dipotong dan digelapkan (diunduh saat dipakai) |
| Foto Masjid Al-Qibli (Al-Aqsa) | Wikimedia Commons, "Jerusalem-2013-Temple Mount-Al-Aqsa Mosque (NE exposure).jpg", Godot13 | CC BY-SA 4.0; dipotong dan digelapkan (diunduh saat dipakai) |
| Foto masjid Makassar | Wikimedia Commons, "Masjid Al-Markaz Al-Islami Makassar.jpg", Si Gam (Nabil Berri) | CC BY-SA 4.0; dipotong dan digelapkan (diunduh saat dipakai) |
| Foto masjid Jakarta | Wikimedia Commons, "Masjid Istiqlal Jakarta.jpg", AR El Syarif | CC BY-SA 4.0; dipotong dan digelapkan (diunduh saat dipakai) |
| Foto masjid Surabaya | Wikimedia Commons, "Masjid Nasional Al-Akbar Surabaya-26.jpg", Indonesiagood | CC BY 4.0; dipotong dan digelapkan (diunduh saat dipakai) |
| Foto masjid Medan | Wikimedia Commons, "Masjid Raya Al Mashun Medan.jpg", Herusutimbul | CC BY-SA 4.0; dipotong dan digelapkan (diunduh saat dipakai) |
| Foto masjid Banda Aceh | Wikimedia Commons, "Meuseujid Raya Baiturrahman, Aceh.jpg", Si Gam | CC BY-SA 3.0; dipotong dan digelapkan (diunduh saat build) |
| Daftar 514 kabupaten/kota dan koordinat | [cahyadsn/wilayah](https://github.com/cahyadsn/wilayah), Cahya DSN | MIT |
| Foto daerah lain | Dicari otomatis saat dipakai: masjid daerah itu, ilustrasi artikel Wikipedia Indonesia, pemandangan daerah, masjid raya provinsi, lalu daerah tetangga terdekat (berkas Wikimedia Commons); pembuat dan lisensi ditampilkan di kartu | Hanya CC atau domain publik |
| Zikir pagi dan petang (Arab, latin, terjemahan, keutamaan, rujukan) | [fitrahive/dua-dhikr](https://github.com/fitrahive/dua-dhikr) commit 326251f, disalin apa adanya ke `assets/dzikir/` | MIT, (c) 2023 Fitrahive. Rujukan hadits berasal dari penyusun data dan belum diperiksa ustadz |
| Font | Amiri Quran, Plus Jakarta Sans | SIL OFL 1.1 |
| Waktu shalat | `com.batoulapps.adhan:adhan:1.2.1` | MIT |

## Verifikasi
- Teks Arab dicek silang dengan sumber independen (`@muslims-community/quran` 1.1.0, basis Tanzil): 6236 ayat cocok
  pada **kerangka huruf**. Harakat dan tanda waqaf **tidak** dibandingkan antar sumber.
- Tes otomatis: jumlah surah/ayat, 30 batas juz, 604 halaman.
- Perubahan pada teks: nomor rujukan catatan kaki (mis. `96)`) dan soft hyphen dihapus dari terjemahan.
  Saat ditampilkan saja, U+0657/065E/0656 dipetakan ke U+08F0–08F2 (tanwin terbuka) agar font menggambar dengan benar.
- Disarankan: minta seorang yang hafizh/pentashih membandingkan beberapa halaman dengan mushaf cetak sebelum disebarluaskan.
