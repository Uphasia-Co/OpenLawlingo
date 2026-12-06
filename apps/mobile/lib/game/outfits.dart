/// ลอว์ลิง the monkey's wardrobe, bought with bananas (the in-game currency).
library;

class Outfit {
  final String id;
  final String name;
  final int price; // bananas; 0 = owned from the start
  final String line; // what ลอว์ลิง says wearing it
  const Outfit(this.id, this.name, this.price, this.line);
}

const kOutfits = [
  Outfit('none', 'ชุดลิงธรรมชาติ', 0, 'พร้อมท่องมาตราแล้ว!'),
  Outfit('student', 'ชุดนักศึกษานิติ', 20, 'ชุดนักศึกษาพร้อม เข้าห้องสอบได้เลย'),
  Outfit('lanna', 'ชุดล้านนา', 30, 'ม่อฮ่อมกับผ้าขาวม้า สไตล์เชียงใหม่'),
  Outfit('lanna_purple', 'ชุดล้านนาสีม่วง', 40, 'ม่อฮ่อมสีม่วงกับผ้าขาวม้าลายม่วง สไตล์เชียงใหม่'),
  Outfit('suit', 'สูทว่าความ', 50, 'วันนี้ว่าความให้มาตราไหนดี?'),
  Outfit('robe', 'เสื้อครุยนักกฎหมาย', 80, 'สวมครุยแล้ว อีกนิดเดียวก็เนติบัณฑิต'),
];

Outfit outfitById(String id) => kOutfits.firstWhere((o) => o.id == id, orElse: () => kOutfits.first);
