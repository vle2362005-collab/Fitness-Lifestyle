# Dữ liệu dinh dưỡng món ăn Việt Nam

Bổ sung **59 món ăn và đồ uống phổ biến của Việt Nam** vào bảng `Foods` qua migration
[`20261203150000_AddVietnameseFoods`](../backend/Migrations/20261203150000_AddVietnameseFoods.cs).

## Quy ước

- Mỗi dòng ghi **4 chỉ số tính cho 1 khẩu phần** ghi trong ngoặc ở tên món: năng lượng (kcal), đạm (g), tinh bột (g), chất béo (g).
- Không đổi cấu trúc bảng `Foods`; người dùng ghi bữa ăn bằng **số khẩu phần** (ví dụ 0.5 tô, 2 ổ) và hệ thống tự nhân lên.
- Số liệu đã kiểm tra tính nhất quán: Calories lệch không quá ±10% so với công thức Atwater `4 × Protein + 4 × Carbs + 9 × Fat`.
- Migration an toàn khi chạy lại (`INSERT ... WHERE NOT EXISTS` theo tên món). Khi gỡ (`Down`), chỉ xóa món chưa được ghi vào nhật ký dinh dưỡng.

## Nguồn tham khảo và giới hạn

- *Bảng thành phần thực phẩm Việt Nam* — Viện Dinh dưỡng Quốc gia (Bộ Y tế), cho nguyên liệu (gạo, thịt, trứng, rau, trái cây…).
- Các bảng dinh dưỡng món ăn phổ biến đã công bố, cho món hỗn hợp (phở, bún, cơm tấm, bánh mì…).
- **Đây là giá trị ước tính** cho khẩu phần thông thường. Món hỗn hợp chênh lệch đáng kể theo công thức, lượng dầu mỡ, nước dùng và cỡ phần thực tế. Dữ liệu phục vụ theo dõi xu hướng ăn uống trong ứng dụng, không thay thế tư vấn dinh dưỡng chuyên môn.

## Danh sách món

### Món nước

| # | Món (khẩu phần) | Calories (kcal) | Protein (g) | Carbs (g) | Fat (g) |
|---|---|---:|---:|---:|---:|
| 1 | Phở bò (1 tô ~500g) | 430 | 26 | 55 | 11 |
| 2 | Phở gà (1 tô ~500g) | 400 | 28 | 52 | 8 |
| 3 | Bún bò Huế (1 tô ~500g) | 480 | 28 | 55 | 16 |
| 4 | Bún riêu cua (1 tô ~500g) | 410 | 20 | 55 | 12 |
| 5 | Hủ tiếu Nam Vang (1 tô ~500g) | 420 | 24 | 58 | 10 |
| 6 | Mì Quảng (1 tô ~450g) | 520 | 27 | 62 | 18 |
| 7 | Bánh canh cua (1 tô ~500g) | 450 | 22 | 60 | 13 |
| 8 | Bún mọc (1 tô ~500g) | 400 | 22 | 54 | 10 |
| 9 | Bún cá (1 tô ~500g) | 380 | 24 | 52 | 8 |
| 10 | Cháo lòng (1 tô ~400g) | 410 | 20 | 40 | 19 |
| 11 | Cháo gà (1 tô ~400g) | 300 | 18 | 42 | 6 |
| 12 | Miến gà (1 tô ~450g) | 380 | 22 | 55 | 8 |

### Cơm, bún khô và món mặn ăn kèm cơm

| # | Món (khẩu phần) | Calories (kcal) | Protein (g) | Carbs (g) | Fat (g) |
|---|---|---:|---:|---:|---:|
| 13 | Cơm tấm sườn bì chả (1 đĩa ~450g) | 680 | 32 | 80 | 25 |
| 14 | Cơm gà Hội An (1 đĩa ~400g) | 600 | 32 | 75 | 18 |
| 15 | Cơm rang dưa bò (1 đĩa ~400g) | 650 | 25 | 80 | 25 |
| 16 | Cơm chiên Dương Châu (1 đĩa ~350g) | 580 | 18 | 78 | 22 |
| 17 | Cơm trắng (1 chén ~150g) | 195 | 4 | 43 | 0.4 |
| 18 | Bún chả Hà Nội (1 suất ~450g) | 560 | 28 | 60 | 23 |
| 19 | Bún thịt nướng (1 tô ~400g) | 520 | 24 | 65 | 18 |
| 20 | Bún đậu mắm tôm (1 mẹt ~450g) | 650 | 30 | 60 | 32 |
| 21 | Bún bò Nam Bộ (1 tô ~400g) | 480 | 26 | 58 | 16 |
| 22 | Cá kho tộ (1 phần ~150g) | 260 | 24 | 8 | 15 |
| 23 | Thịt kho trứng (1 phần ~200g) | 420 | 26 | 8 | 31 |
| 24 | Canh chua cá (1 bát ~300g) | 150 | 15 | 12 | 5 |
| 25 | Rau muống xào tỏi (1 đĩa ~150g) | 110 | 4 | 7 | 8 |
| 26 | Đậu phụ sốt cà chua (1 phần ~200g) | 220 | 14 | 10 | 14 |
| 27 | Gà luộc (100g) | 200 | 25 | 0 | 11 |

### Bánh và món ăn sáng

| # | Món (khẩu phần) | Calories (kcal) | Protein (g) | Carbs (g) | Fat (g) |
|---|---|---:|---:|---:|---:|
| 28 | Bánh mì thịt (1 ổ ~200g) | 450 | 18 | 55 | 17 |
| 29 | Bánh mì ốp la (1 ổ + 2 trứng) | 420 | 17 | 48 | 18 |
| 30 | Bánh cuốn (1 đĩa ~300g) | 380 | 14 | 58 | 10 |
| 31 | Xôi xéo (1 gói ~250g) | 520 | 12 | 80 | 17 |
| 32 | Xôi gà (1 gói ~250g) | 480 | 20 | 70 | 13 |
| 33 | Bánh xèo (1 cái ~200g) | 420 | 12 | 40 | 24 |
| 34 | Bánh bao nhân thịt (1 cái ~150g) | 330 | 12 | 45 | 11 |
| 35 | Bánh chưng (1/4 cái ~200g) | 400 | 12 | 60 | 12 |
| 36 | Bánh giò (1 cái ~180g) | 320 | 9 | 40 | 14 |
| 37 | Bánh bột lọc (10 cái ~150g) | 250 | 7 | 45 | 4 |

### Món cuốn và ăn vặt

| # | Món (khẩu phần) | Calories (kcal) | Protein (g) | Carbs (g) | Fat (g) |
|---|---|---:|---:|---:|---:|
| 38 | Gỏi cuốn tôm thịt (2 cuốn ~200g) | 220 | 13 | 30 | 5 |
| 39 | Chả giò (5 cuốn ~150g) | 420 | 14 | 30 | 27 |
| 40 | Nem nướng Nha Trang (1 suất ~250g) | 480 | 24 | 50 | 20 |
| 41 | Bột chiên (1 đĩa ~250g) | 520 | 12 | 60 | 26 |
| 42 | Bánh tráng trộn (1 phần ~150g) | 350 | 8 | 50 | 13 |
| 43 | Ốc luộc (1 đĩa ~200g) | 175 | 25 | 8 | 5 |
| 44 | Bắp luộc (1 trái ~200g) | 190 | 6 | 38 | 2 |
| 45 | Khoai lang luộc (1 củ ~200g) | 172 | 3 | 40 | 0.2 |
| 46 | Trứng vịt lộn (1 quả ~70g) | 182 | 13.6 | 4 | 12.4 |
| 47 | Tàu hũ nước đường (1 chén ~250g) | 210 | 8 | 35 | 4 |

### Chè và tráng miệng

| # | Món (khẩu phần) | Calories (kcal) | Protein (g) | Carbs (g) | Fat (g) |
|---|---|---:|---:|---:|---:|
| 48 | Chè đậu xanh (1 ly ~300g) | 280 | 8 | 55 | 3 |
| 49 | Chè ba màu (1 ly ~300g) | 350 | 6 | 62 | 9 |
| 50 | Chè chuối (1 chén ~250g) | 320 | 3 | 55 | 10 |
| 51 | Sữa chua (1 hũ 100g) | 100 | 3.5 | 15 | 3 |

### Đồ uống

| # | Món (khẩu phần) | Calories (kcal) | Protein (g) | Carbs (g) | Fat (g) |
|---|---|---:|---:|---:|---:|
| 52 | Cà phê sữa đá (1 ly ~250ml) | 180 | 3 | 30 | 5 |
| 53 | Cà phê đen đá không đường (1 ly ~200ml) | 5 | 0.3 | 0.5 | 0 |
| 54 | Trà sữa trân châu (1 ly ~500ml) | 450 | 4 | 80 | 13 |
| 55 | Nước mía (1 ly ~300ml) | 180 | 0.5 | 45 | 0 |
| 56 | Sinh tố bơ (1 ly ~350ml) | 360 | 5 | 40 | 20 |
| 57 | Sữa đậu nành (1 ly ~250ml) | 130 | 7 | 15 | 4.5 |

### Trái cây

| # | Món (khẩu phần) | Calories (kcal) | Protein (g) | Carbs (g) | Fat (g) |
|---|---|---:|---:|---:|---:|
| 58 | Xoài chín (1 quả ~200g) | 130 | 1.6 | 30 | 0.8 |
| 59 | Thanh long (1 quả ~300g) | 180 | 3.6 | 39 | 1.2 |

### Idempotent: chỉ thêm món chưa có (so theo tên), chạy lại không tạo bản ghi trùng.

| # | Món (khẩu phần) | Calories (kcal) | Protein (g) | Carbs (g) | Fat (g) |
|---|---|---:|---:|---:|---:|

### Giữ lại món đã được người dùng ghi vào nhật ký dinh dưỡng để không vi phạm khóa ngoại.

| # | Món (khẩu phần) | Calories (kcal) | Protein (g) | Carbs (g) | Fat (g) |
|---|---|---:|---:|---:|---:|