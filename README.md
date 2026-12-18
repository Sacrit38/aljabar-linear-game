# Planet Flyer: Simulasi Pesawat Mengelilingi Bumi (Godot 4)

Simulasi/permainan sederhana di mana sebuah pesawat terbang mengelilingi bumi berbentuk bola. Pesawat selalu bergerak maju dengan kecepatan konstan, pemain hanya mengarahkan (belok kiri/kanan dan naik/turun), dan program menjaga agar pesawat **mengikuti lengkungan bumi** menggunakan konsep **aljabar linear**: transformasi linier, normalisasi vektor, dot product, serta cross product dan basis ortonormal.

| | |
|---|---|
| **Mata kuliah** | Aljabar Linear |
| **Nama / NPM** | Daffa Salmanaufal Adhyasta / 140810250057 |
| **Repository** | https://github.com/Sacrit38/aljabar-linear-game |
| **Engine / Bahasa** | Godot 4.x / GDScript |
| **Demo / Slide** | `<tautan video YouTube atau slide>` |

---

## 1. Latar Belakang

Pada permainan terbang biasa, arah "atas" selalu tetap (sumbu +Y). Pada bumi berbentuk bola, arah "atas" bergantung pada posisi pesawat: yaitu arah dari pusat bumi menuju pesawat. Tanpa penanganan khusus, pesawat akan bergerak lurus dan meninggalkan bumi.

Masalah yang muncul dan cara penyelesaiannya:

1. **Pesawat terbang lurus ke luar angkasa.** Arah hidung pesawat harus terus diputar ke bawah mengikuti lengkungan bumi.
2. **Efek miring (bank) merusak orientasi** saat pesawat berada di sisi atau bawah bumi. Maka hanya model visual yang dimiringkan, sedangkan badan fisik selalu dijaga sejajar permukaan bumi.
3. **Belok membuat pesawat menukik**, karena sumbu putar yaw ikut miring. Ini diselesaikan dengan menjaga basis pesawat tetap rata terhadap permukaan bumi setiap frame.
4. **Jarak ke bumi berubah sendiri tanpa input** (masalah pada laporan progress). Ini diselesaikan dengan *feed-forward* rotasi lengkungan dan kontrol berbasis sudut tanjak.

## 2. Fitur

- Penerbangan berkecepatan konstan dengan kontrol yaw (kiri/kanan) dan pitch (naik/turun)
- Pesawat otomatis mengikuti lengkungan bumi
- Input pitch menentukan **sudut tanjak**, sehingga hasilnya sama di jarak berapa pun
- Efek miring (bank) hanya pada model visual
- Kecepatan sedikit berkurang saat berbelok tajam

## 3. Landasan Teori Singkat

**Magnitude dan jarak.** Magnitude vektor `|a|` adalah panjangnya. Jarak dua titik `a` dan `b` adalah `|a - b|`. Pada program: `length = (posisi_pesawat - pusat_bumi).length()`.

**Normalisasi.** `â = a / |a|` menghasilkan vektor dengan arah sama dan magnitude 1. Pada program: `radial_up = to_ship / length`.

**Dot product.** Untuk `a = (a1, a2, a3)` dan `b = (b1, b2, b3)`:

```
a · b = a1*b1 + a2*b2 + a3*b3 = |a| |b| cos(θ)
```

Bila kedua vektor sudah dinormalisasi, `â · b̂ = cos(θ)`, sehingga sudut antar vektor dapat dihitung.

**Penerapan pada pesawat.** Misalkan `f` adalah arah hidung pesawat dan `r̂` adalah arah dari bumi ke pesawat (keduanya normal). Pesawat sejajar permukaan bumi jika `f · r̂ = 0` (tegak lurus, 90°).

- `f · r̂ > 0` → hidung menjauhi bumi → pesawat harus diputar **ke bawah**
- `f · r̂ < 0` → hidung menuju bumi → pesawat harus diputar **ke atas**

Sudut tanjak (hidung di atas horizon lokal) dihitung dengan `climb = asin(r̂ · f)`.

**Transformasi linier (rotasi).** Orientasi pesawat adalah matriks 3×3 `B` yang kolom-kolomnya adalah sumbu lokal (kanan, atas, belakang). Yaw dan pitch adalah transformasi linier berupa matriks rotasi yang dikalikan dari sisi lokal:

```
R_y(φ) = [ cos φ   0   sin φ ]      R_x(θ) = [ 1    0       0    ]
         [  0      1    0    ]               [ 0  cos θ  -sin θ ]
         [-sin φ   0   cos φ ]               [ 0  sin θ   cos θ ]

B' = B · R_y(φ) · R_x(θ)
```

**Cross product dan basis ortonormal.** `a × b` menghasilkan vektor yang tegak lurus terhadap `a` dan `b`. Ini dipakai untuk membangun ulang basis ortonormal agar sayap pesawat selalu sejajar permukaan bumi.

## 4. Cara Menjalankan (Lokal)

**Kebutuhan:** Godot 4.x (disarankan 4.2 atau lebih baru), unduh di https://godotengine.org

1. Clone repository:
   ```
   git clone https://github.com/Sacrit38/aljabar-linear-game.git
   ```
2. Buka Godot → **Import** → pilih file `project.godot` di folder hasil clone.
3. Jalankan scene utama dengan menekan **F5**.

**Kontrol**

| Aksi | Tombol |
|---|---|
| Belok kiri / kanan (yaw) | `A` / `D` |
| Naik / turun (pitch) | `W` / `S` |

> Aksi input (`move_left`, `move_right`, `move_up`, `move_down`) diatur di **Project Settings → Input Map**.

**Konfigurasi scene** (jika membuat dari awal)

1. `Planet` (Node3D) di posisi (0, 0, 0), berisi mesh bola dan `StaticBody3D` + `CollisionShape3D`.
2. `Ship` (CharacterBody3D) dengan script `ship_controller.gd`. Anaknya: `CollisionShape3D`, `Model` (Node3D berisi mesh), dan `Camera3D` (anak dari `Ship`, bukan dari `Model`).
3. Letakkan pesawat di atas bumi, misalnya `(0, radius_bumi + 10, 0)`, tanpa rotasi.
4. Di Inspector `Ship`, isi `Origin` dengan `Planet` dan `Model` dengan node `Model`.

## 5. Arsitektur Program

```
aljabar-linear-game/
├── project.godot
├── <folder scene>/        # scene utama: bumi, pesawat, kamera
├── <folder script>/
│   └── ship_controller.gd # seluruh logika pergerakan pesawat
└── README.md
```

Pohon node pesawat:

```
Ship (CharacterBody3D, ship_controller.gd)
├── CollisionShape3D
├── Model (Node3D)        <- hanya bagian ini yang miring (bank)
│   └── MeshInstance3D
└── Camera3D
Planet (Node3D)           <- diisi pada properti `origin`
```

Alur pada setiap frame fisika (`_physics_process`):

```
Input → sumbu lokal + radial_up → wish_dir → dot product
      → yaw → pitch (kontrol sudut tanjak) → bank model
      → ratakan basis → kecepatan → move_and_slide
```

## 6. Penerapan Aljabar Linear pada Kode (`ship_controller.gd`)

| Konsep | Potongan kode | Fungsi |
|---|---|---|
| **Basis / matriks rotasi** | `basis_now.x`, `.y`, `.z` → `right`, `up`, `forward` | Kolom matriks rotasi pesawat adalah sumbu lokalnya di ruang dunia. |
| **Pengurangan vektor, magnitude** | `to_ship = global_position - origin.global_position`, `length = to_ship.length()` | Jarak dan arah dari pusat bumi ke pesawat. |
| **Normalisasi** | `radial_up = to_ship / length`, `.normalized()` | Vektor satuan "atas" lokal bumi, dan arah keinginan pemain. |
| **Kombinasi linier** | `wish_dir = (forward + right * turn_input + up * pitch_input).normalized()` | Arah yang diinginkan dari arah hadap saat ini ditambah input. |
| **Dot product** | `forward.dot(wish_dir)`, `right.dot(wish_dir)` | Seberapa sejajar arah pesawat dengan arah keinginan; mengatur kecepatan belok, kecepatan maju, dan bank. |
| **Dot product → sudut** | `climb = asin(radial_up.dot(forward))` | Sudut hidung terhadap horizon lokal bumi. |
| **Transformasi linier (rotasi)** | `rotate_object_local(Vector3.UP, …)`, `rotate_object_local(Vector3.RIGHT, …)` | Yaw dan pitch sebagai perkalian matriks rotasi pada basis. |
| **Cross product** | `level_right = fwd.cross(radial_up)` | Vektor "kanan" ketika sayap sejajar permukaan bumi. |
| **Basis ortonormal** | `Basis(level_right, level_right.cross(fwd), -fwd)` | Membangun ulang basis kanan-tangan yang ortonormal setiap frame. |
| **Laju rotasi dari geometri** | `curve_rate = speed * cos(climb) / length` | Laju putar (rad/s) agar pesawat mengikuti lingkaran berjari-jari `length`. |

### Ide Utama: Kontrol Sudut Tanjak

Input pitch tidak langsung menambah rotasi, melainkan menentukan **sudut tanjak target**; kode lalu memutar pesawat ke arah sudut tersebut:

```
target_climb = pitch_input * max_climb_angle
pitch_rate   = (target_climb - climb) * turn_rate - curve_rate
```

`curve_rate` meniadakan efek lengkungan bumi (agar jarak tidak berubah sendiri), dan suku pertama hanya mengoreksi selisih sudut. Melepas tombol membuat pesawat kembali rata pada jarak berapa pun.

## 7. Perkembangan dari Laporan Progress

| Kondisi di laporan progress | Kondisi sekarang |
|---|---|
| Jarak bumi–pesawat berubah tanpa input | Ditambahkan `curve_rate` (feed-forward) dan kontrol sudut tanjak |
| Koreksi `up_dot + ... / (length / 360)` dengan satuan tidak konsisten | Seluruh rotasi memakai satuan rad/s × `delta` |
| Bank memutar seluruh badan (`rotation.z`) | Bank hanya pada `Model`; badan diratakan dengan basis ortonormal |
| Kecepatan di rumus lengkungan berbeda dengan kecepatan sebenarnya | `speed` dihitung sekali dan dipakai di kedua tempat |
| Mode gerak bawaan (Grounded) | `MOTION_MODE_FLOATING` |

## 8. Parameter yang Dapat Diatur

| Variabel | Default | Arti |
|---|---|---|
| `cruise_speed` | 25.0 | Kecepatan maju (unit/detik) |
| `turn_rate` | 2.5 | Respons yaw dan pitch (rad/detik) |
| `max_climb_angle` | 0.6 | Sudut naik/turun maksimum (rad, ≈34°) |
| `turn_boost_gain` | 0.8 | Tambahan kecepatan belok saat arah jauh melenceng |
| `bank_angle` | 0.65 | Kemiringan visual maksimum (rad, ≈37°) |
| `bank_smooth` | 5.0 | Kehalusan gerakan miring |

## 9. Keterbatasan dan Rencana Pengembangan

- Tinggi terbang belum ditahan: setelah naik atau turun, pesawat bertahan di ketinggian baru. Dapat ditambah `target_altitude` yang memengaruhi `target_climb`.
- `max_climb_angle` harus di bawah 90°, karena jika tidak, perataan basis menjadi singular (`fwd` sejajar `radial_up`).
- Fungsi dot product, normalisasi, dan cross product masih memakai fungsi bawaan Godot; dapat diganti implementasi sendiri.
- Grafis masih sederhana dan belum ada kondisi menang atau kalah.

## 10. Referensi

- Dokumentasi Godot: `CharacterBody3D`, `Basis`, `Node3D.rotate_object_local`
- Materi kuliah Aljabar Linear: vektor, dot product, cross product, transformasi linier, matriks rotasi