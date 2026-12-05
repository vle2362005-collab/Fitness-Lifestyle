using FitnessLifestyle.API.Data;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

namespace FitnessLifestyle.API.Migrations;

/// <summary>
/// Bổ sung ~60 món ăn/đồ uống phổ biến của Việt Nam.
/// Mỗi giá trị (Calories kcal, Protein g, Carbs g, Fat g) tính theo khẩu phần ghi trong tên món.
/// Số liệu ước tính, tham khảo Bảng thành phần thực phẩm Việt Nam (Viện Dinh dưỡng Quốc gia)
/// và các bảng dinh dưỡng phổ biến; món hỗn hợp có thể chênh lệch theo công thức và khẩu phần thực tế.
/// Không đổi cấu trúc bảng Foods, nên không cần cập nhật ModelSnapshot.
/// </summary>
[DbContext(typeof(ApplicationDbContext))]
[Migration("20261203150000_AddVietnameseFoods")]
public sealed class AddVietnameseFoods : Migration
{
    // (Tên món kèm khẩu phần, Calories, Protein, Carbs, Fat)
    internal static readonly (string Name, double Calories, double Protein, double Carbs, double Fat)[] Foods =
    [
        // Món nước
        ("Phở bò (1 tô ~500g)", 430, 26, 55, 11),
        ("Phở gà (1 tô ~500g)", 400, 28, 52, 8),
        ("Bún bò Huế (1 tô ~500g)", 480, 28, 55, 16),
        ("Bún riêu cua (1 tô ~500g)", 410, 20, 55, 12),
        ("Hủ tiếu Nam Vang (1 tô ~500g)", 420, 24, 58, 10),
        ("Mì Quảng (1 tô ~450g)", 520, 27, 62, 18),
        ("Bánh canh cua (1 tô ~500g)", 450, 22, 60, 13),
        ("Bún mọc (1 tô ~500g)", 400, 22, 54, 10),
        ("Bún cá (1 tô ~500g)", 380, 24, 52, 8),
        ("Cháo lòng (1 tô ~400g)", 410, 20, 40, 19),
        ("Cháo gà (1 tô ~400g)", 300, 18, 42, 6),
        ("Miến gà (1 tô ~450g)", 380, 22, 55, 8),

        // Cơm, bún khô và món mặn ăn kèm cơm
        ("Cơm tấm sườn bì chả (1 đĩa ~450g)", 680, 32, 80, 25),
        ("Cơm gà Hội An (1 đĩa ~400g)", 600, 32, 75, 18),
        ("Cơm rang dưa bò (1 đĩa ~400g)", 650, 25, 80, 25),
        ("Cơm chiên Dương Châu (1 đĩa ~350g)", 580, 18, 78, 22),
        ("Cơm trắng (1 chén ~150g)", 195, 4, 43, 0.4),
        ("Bún chả Hà Nội (1 suất ~450g)", 560, 28, 60, 23),
        ("Bún thịt nướng (1 tô ~400g)", 520, 24, 65, 18),
        ("Bún đậu mắm tôm (1 mẹt ~450g)", 650, 30, 60, 32),
        ("Bún bò Nam Bộ (1 tô ~400g)", 480, 26, 58, 16),
        ("Cá kho tộ (1 phần ~150g)", 260, 24, 8, 15),
        ("Thịt kho trứng (1 phần ~200g)", 420, 26, 8, 31),
        ("Canh chua cá (1 bát ~300g)", 150, 15, 12, 5),
        ("Rau muống xào tỏi (1 đĩa ~150g)", 110, 4, 7, 8),
        ("Đậu phụ sốt cà chua (1 phần ~200g)", 220, 14, 10, 14),
        ("Gà luộc (100g)", 200, 25, 0, 11),

        // Bánh và món ăn sáng
        ("Bánh mì thịt (1 ổ ~200g)", 450, 18, 55, 17),
        ("Bánh mì ốp la (1 ổ + 2 trứng)", 420, 17, 48, 18),
        ("Bánh cuốn (1 đĩa ~300g)", 380, 14, 58, 10),
        ("Xôi xéo (1 gói ~250g)", 520, 12, 80, 17),
        ("Xôi gà (1 gói ~250g)", 480, 20, 70, 13),
        ("Bánh xèo (1 cái ~200g)", 420, 12, 40, 24),
        ("Bánh bao nhân thịt (1 cái ~150g)", 330, 12, 45, 11),
        ("Bánh chưng (1/4 cái ~200g)", 400, 12, 60, 12),
        ("Bánh giò (1 cái ~180g)", 320, 9, 40, 14),
        ("Bánh bột lọc (10 cái ~150g)", 250, 7, 45, 4),

        // Món cuốn và ăn vặt
        ("Gỏi cuốn tôm thịt (2 cuốn ~200g)", 220, 13, 30, 5),
        ("Chả giò (5 cuốn ~150g)", 420, 14, 30, 27),
        ("Nem nướng Nha Trang (1 suất ~250g)", 480, 24, 50, 20),
        ("Bột chiên (1 đĩa ~250g)", 520, 12, 60, 26),
        ("Bánh tráng trộn (1 phần ~150g)", 350, 8, 50, 13),
        ("Ốc luộc (1 đĩa ~200g)", 175, 25, 8, 5),
        ("Bắp luộc (1 trái ~200g)", 190, 6, 38, 2),
        ("Khoai lang luộc (1 củ ~200g)", 172, 3, 40, 0.2),
        ("Trứng vịt lộn (1 quả ~70g)", 182, 13.6, 4, 12.4),
        ("Tàu hũ nước đường (1 chén ~250g)", 210, 8, 35, 4),

        // Chè và tráng miệng
        ("Chè đậu xanh (1 ly ~300g)", 280, 8, 55, 3),
        ("Chè ba màu (1 ly ~300g)", 350, 6, 62, 9),
        ("Chè chuối (1 chén ~250g)", 320, 3, 55, 10),
        ("Sữa chua (1 hũ 100g)", 100, 3.5, 15, 3),

        // Đồ uống
        ("Cà phê sữa đá (1 ly ~250ml)", 180, 3, 30, 5),
        ("Cà phê đen đá không đường (1 ly ~200ml)", 5, 0.3, 0.5, 0),
        ("Trà sữa trân châu (1 ly ~500ml)", 450, 4, 80, 13),
        ("Nước mía (1 ly ~300ml)", 180, 0.5, 45, 0),
        ("Sinh tố bơ (1 ly ~350ml)", 360, 5, 40, 20),
        ("Sữa đậu nành (1 ly ~250ml)", 130, 7, 15, 4.5),

        // Trái cây
        ("Xoài chín (1 quả ~200g)", 130, 1.6, 30, 0.8),
        ("Thanh long (1 quả ~300g)", 180, 3.6, 39, 1.2),
    ];

    private static string Num(double value) => value.ToString(System.Globalization.CultureInfo.InvariantCulture);
    private static string Text(string value) => "N'" + value.Replace("'", "''") + "'";

    protected override void Up(MigrationBuilder migrationBuilder)
    {
        var rows = string.Join(",\n                ", Foods.Select(f =>
            $"({Text(f.Name)}, {Num(f.Calories)}, {Num(f.Protein)}, {Num(f.Carbs)}, {Num(f.Fat)})"));

        // Idempotent: chỉ thêm món chưa có (so theo tên), chạy lại không tạo bản ghi trùng.
        migrationBuilder.Sql($"""
            INSERT INTO [Foods] ([Name], [Calories], [Protein], [Carbs], [Fat])
            SELECT v.[Name], v.[Calories], v.[Protein], v.[Carbs], v.[Fat]
            FROM (VALUES
                {rows}
            ) AS v([Name], [Calories], [Protein], [Carbs], [Fat])
            WHERE NOT EXISTS (SELECT 1 FROM [Foods] AS f WHERE f.[Name] = v.[Name]);
            """);
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        var names = string.Join(", ", Foods.Select(f => Text(f.Name)));

        // Giữ lại món đã được người dùng ghi vào nhật ký dinh dưỡng để không vi phạm khóa ngoại.
        migrationBuilder.Sql($"""
            DELETE f FROM [Foods] AS f
            WHERE f.[Name] IN ({names})
              AND NOT EXISTS (SELECT 1 FROM [NutritionLogs] AS n WHERE n.[FoodId] = f.[Id]);
            """);
    }
}
