import '../models/models.dart';
import '../utils/formatters.dart';

class DemoData {
  static List<CategoryItem> categories() => const [
        CategoryItem(
          id: 'cat_food',
          name: 'อาหารและเครื่องดื่ม',
          type: TransactionType.expense,
          icon: 'restaurant',
          color: '#F97316',
        ),
        CategoryItem(
          id: 'cat_cafe',
          name: 'กาแฟ/ของหวาน',
          type: TransactionType.expense,
          icon: 'local_cafe',
          color: '#D97706',
        ),
        CategoryItem(
          id: 'cat_transport',
          name: 'เดินทาง',
          type: TransactionType.expense,
          icon: 'directions_car',
          color: '#3B82F6',
        ),
        CategoryItem(
          id: 'cat_home',
          name: 'ที่อยู่อาศัยและบิล',
          type: TransactionType.expense,
          icon: 'home',
          color: '#8B5CF6',
        ),
        CategoryItem(
          id: 'cat_shopping',
          name: 'ช้อปปิ้ง',
          type: TransactionType.expense,
          icon: 'shopping_bag',
          color: '#EC4899',
        ),
        CategoryItem(
          id: 'cat_health',
          name: 'สุขภาพ',
          type: TransactionType.expense,
          icon: 'medical_services',
          color: '#EF4444',
        ),
        CategoryItem(
          id: 'cat_fun',
          name: 'บันเทิง',
          type: TransactionType.expense,
          icon: 'movie',
          color: '#EAB308',
        ),
        CategoryItem(
          id: 'cat_salary',
          name: 'เงินเดือน',
          type: TransactionType.income,
          icon: 'payments',
          color: '#0D9488',
        ),
        CategoryItem(
          id: 'cat_freelance',
          name: 'งานเสริม',
          type: TransactionType.income,
          icon: 'work',
          color: '#14B8A6',
        ),
        CategoryItem(
          id: 'cat_invest',
          name: 'ลงทุน/ดอกเบี้ย',
          type: TransactionType.income,
          icon: 'trending_up',
          color: '#06B6D4',
        ),
      ];

  static List<TransactionItem> transactions(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    String d(int daysAgo) => Formatters.dateKey(today.subtract(Duration(days: daysAgo)));
    String mDay(int monthsAgo, int day) {
      final base = DateTime(now.year, now.month - monthsAgo, 1);
      final maxDay = DateTime(base.year, base.month + 1, 0).day;
      final safeDay = day > maxDay ? maxDay : day;
      return Formatters.dateKey(DateTime(base.year, base.month, safeDay));
    }

    final list = <TransactionItem>[
      // เดือนปัจจุบัน (แสดงกราฟรายวัน + งบเหลือง/แดงครบ)
      TransactionItem(
        id: 'demo_tx_01',
        date: d(0),
        type: TransactionType.expense,
        amount: 165,
        categoryId: 'cat_food',
        note: 'ข้าวผัดกะเพรา + ชาเย็น',
        createdAt: '${d(0)}T12:15:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_02',
        date: d(0),
        type: TransactionType.expense,
        amount: 85,
        categoryId: 'cat_cafe',
        note: 'อเมริกาโน่เย็น',
        createdAt: '${d(0)}T09:10:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_03',
        date: d(1),
        type: TransactionType.expense,
        amount: 420,
        categoryId: 'cat_transport',
        note: 'เติมน้ำมันรถ',
        createdAt: '${d(1)}T18:20:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_04',
        date: d(1),
        type: TransactionType.income,
        amount: 3500,
        categoryId: 'cat_freelance',
        note: 'ออกแบบโปสเตอร์ให้ลูกค้า',
        createdAt: '${d(1)}T15:00:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_05',
        date: d(2),
        type: TransactionType.expense,
        amount: 1890,
        categoryId: 'cat_shopping',
        note: 'เสื้อเชิ้ตและของใช้ในบ้าน',
        createdAt: '${d(2)}T19:40:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_06',
        date: d(2),
        type: TransactionType.expense,
        amount: 350,
        categoryId: 'cat_food',
        note: 'ชาบูกับเพื่อน',
        createdAt: '${d(2)}T13:00:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_07',
        date: d(3),
        type: TransactionType.expense,
        amount: 640,
        categoryId: 'cat_fun',
        note: 'ดูหนัง + ป๊อปคอร์น',
        createdAt: '${d(3)}T20:10:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_08',
        date: d(4),
        type: TransactionType.expense,
        amount: 245,
        categoryId: 'cat_cafe',
        note: 'เค้กและกาแฟวันหยุด',
        createdAt: '${d(4)}T14:30:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_09',
        date: d(5),
        type: TransactionType.expense,
        amount: 1200,
        categoryId: 'cat_health',
        note: 'ซื้อวิตามินและยาประจำบ้าน',
        createdAt: '${d(5)}T11:20:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_10',
        date: d(6),
        type: TransactionType.expense,
        amount: 950,
        categoryId: 'cat_food',
        note: 'ซื้อของสดเข้าตู้เย็น',
        createdAt: '${d(6)}T17:45:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_11',
        date: mDay(0, 1),
        type: TransactionType.income,
        amount: 35000,
        categoryId: 'cat_salary',
        note: 'เงินเดือนประจำเดือน',
        createdAt: '${mDay(0, 1)}T09:00:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_12',
        date: mDay(0, 2),
        type: TransactionType.expense,
        amount: 6500,
        categoryId: 'cat_home',
        note: 'ค่าเช่าห้อง + ค่าน้ำไฟ + เน็ต',
        createdAt: '${mDay(0, 2)}T10:30:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_13',
        date: mDay(0, 3),
        type: TransactionType.expense,
        amount: 3200,
        categoryId: 'cat_food',
        note: 'ค่าอาหารต้นเดือน',
        createdAt: '${mDay(0, 3)}T12:00:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_14',
        date: mDay(0, 5),
        type: TransactionType.expense,
        amount: 1650,
        categoryId: 'cat_shopping',
        note: 'รองเท้าวิ่งลดราคา',
        createdAt: '${mDay(0, 5)}T16:10:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_15',
        date: mDay(0, 6),
        type: TransactionType.expense,
        amount: 880,
        categoryId: 'cat_transport',
        note: 'ค่าบัตรรถไฟฟ้า BTS รายเดือน',
        createdAt: '${mDay(0, 6)}T08:05:00Z',
      ),
      TransactionItem(
        id: 'demo_tx_16',
        date: mDay(0, 7),
        type: TransactionType.income,
        amount: 850,
        categoryId: 'cat_invest',
        note: 'เงินปันผลกองทุน',
        createdAt: '${mDay(0, 7)}T10:00:00Z',
      ),
      // ย้อนหลัง 5 เดือนสำหรับกราฟแท่งรายเดือน
      TransactionItem(
        id: 'demo_m1_inc',
        date: mDay(1, 1),
        type: TransactionType.income,
        amount: 37500,
        categoryId: 'cat_salary',
        note: 'เงินเดือน + โบนัสเล็กน้อย',
        createdAt: '${mDay(1, 1)}T09:00:00Z',
      ),
      TransactionItem(
        id: 'demo_m1_exp1',
        date: mDay(1, 4),
        type: TransactionType.expense,
        amount: 6400,
        categoryId: 'cat_home',
        note: 'ค่าเช่าและค่าสาธารณูปโภค',
        createdAt: '${mDay(1, 4)}T10:00:00Z',
      ),
      TransactionItem(
        id: 'demo_m1_exp2',
        date: mDay(1, 15),
        type: TransactionType.expense,
        amount: 13800,
        categoryId: 'cat_food',
        note: 'รวมค่าใช้จ่ายอาหารและเดินทาง',
        createdAt: '${mDay(1, 15)}T12:00:00Z',
      ),
      TransactionItem(
        id: 'demo_m2_inc',
        date: mDay(2, 1),
        type: TransactionType.income,
        amount: 35000,
        categoryId: 'cat_salary',
        note: 'เงินเดือน',
        createdAt: '${mDay(2, 1)}T09:00:00Z',
      ),
      TransactionItem(
        id: 'demo_m2_exp1',
        date: mDay(2, 10),
        type: TransactionType.expense,
        amount: 22900,
        categoryId: 'cat_shopping',
        note: 'ค่าใช้จ่ายรวม + ซื้อมือถือใหม่',
        createdAt: '${mDay(2, 10)}T14:00:00Z',
      ),
      TransactionItem(
        id: 'demo_m3_inc',
        date: mDay(3, 1),
        type: TransactionType.income,
        amount: 39200,
        categoryId: 'cat_salary',
        note: 'เงินเดือน + งานเสริม',
        createdAt: '${mDay(3, 1)}T09:00:00Z',
      ),
      TransactionItem(
        id: 'demo_m3_exp1',
        date: mDay(3, 12),
        type: TransactionType.expense,
        amount: 18400,
        categoryId: 'cat_home',
        note: 'ค่าใช้จ่ายประจำเดือน',
        createdAt: '${mDay(3, 12)}T11:00:00Z',
      ),
      TransactionItem(
        id: 'demo_m4_inc',
        date: mDay(4, 1),
        type: TransactionType.income,
        amount: 35000,
        categoryId: 'cat_salary',
        note: 'เงินเดือน',
        createdAt: '${mDay(4, 1)}T09:00:00Z',
      ),
      TransactionItem(
        id: 'demo_m4_exp1',
        date: mDay(4, 18),
        type: TransactionType.expense,
        amount: 16200,
        categoryId: 'cat_food',
        note: 'ค่าใช้จ่ายประจำเดือน',
        createdAt: '${mDay(4, 18)}T12:00:00Z',
      ),
      TransactionItem(
        id: 'demo_m5_inc',
        date: mDay(5, 1),
        type: TransactionType.income,
        amount: 36500,
        categoryId: 'cat_salary',
        note: 'เงินเดือน + ดอกเบี้ย',
        createdAt: '${mDay(5, 1)}T09:00:00Z',
      ),
      TransactionItem(
        id: 'demo_m5_exp1',
        date: mDay(5, 20),
        type: TransactionType.expense,
        amount: 19700,
        categoryId: 'cat_transport',
        note: 'ค่าใช้จ่ายประจำเดือน + ทริปต่างจังหวัด',
        createdAt: '${mDay(5, 20)}T15:00:00Z',
      ),
    ];

    list.sort((a, b) {
      final dateCmp = b.date.compareTo(a.date);
      if (dateCmp != 0) return dateCmp;
      return b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  static List<BudgetItem> budgets(DateTime now) {
    final month = Formatters.monthKey(now);
    return [
      // อาหาร: ใช้ ~4,665 / 5,500 ≈ 85% -> เตือนสีเหลือง
      BudgetItem(
        id: 'demo_bdg_food',
        categoryId: 'cat_food',
        monthlyLimit: 5500,
        month: month,
      ),
      // ช้อปปิ้ง: ใช้ 3,540 / 3,000 = 118% -> เตือนสีแดง (เกินงบ)
      BudgetItem(
        id: 'demo_bdg_shopping',
        categoryId: 'cat_shopping',
        monthlyLimit: 3000,
        month: month,
      ),
      // เดินทาง: ใช้ 1,300 / 2,500 = 52% -> ปกติ
      BudgetItem(
        id: 'demo_bdg_transport',
        categoryId: 'cat_transport',
        monthlyLimit: 2500,
        month: month,
      ),
      // ที่อยู่อาศัย: ใช้ 6,500 / 7,000 ≈ 93% -> เตือนสีเหลือง
      BudgetItem(
        id: 'demo_bdg_home',
        categoryId: 'cat_home',
        monthlyLimit: 7000,
        month: month,
      ),
    ];
  }
}
