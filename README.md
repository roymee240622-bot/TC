# บันทึกรายรับ-รายจ่าย

Flutter source อยู่ใน `lib/`, `web/` และ `pubspec.yaml`; ไฟล์เว็บไซต์ที่เผยแพร่สำหรับ GitHub Pages อยู่ที่ root ของ repository

สร้างและอัปเดตเว็บจาก repository root บน Windows:

```powershell
flutter pub get
flutter test
flutter build web --base-href "/TC/"
.\scripts\publish_web_build.ps1
```

สำหรับ Vercel ที่ให้บริการจากโดเมนราก กฎใน `vercel.json` จะ rewrite คำขอ assets ใต้ `/TC/` ไปยังไฟล์ที่ root ของ build เพื่อให้ใช้ base href เดียวกับ GitHub Pages ได้ โดยไม่เปลี่ยนการตั้งค่า GitHub Pages

งบประมาณที่บันทึกในเดือนหนึ่งจะใช้ต่อเนื่องในเดือนและปีถัดไป การแก้ไขจะเริ่มมีผลตั้งแต่เดือนที่เลือก โดยไม่เปลี่ยนงบย้อนหลัง ระบบคำนวณค่าที่ใช้จากรายการงบรายเดือนเดิม จึงไม่ต้องเปลี่ยน schema ใน Google Sheets

หน้าตั้งค่าซ่อนการเชื่อมต่อ Google Sheets ไว้ แต่การเชื่อมต่อที่บันทึกไว้ยังใช้งานตามปกติ
