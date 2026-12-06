/// Where each section's text starts a new วรรค (paragraph) or อนุมาตรา (item).
/// law.uphasia.com sends every section as one line, so the app puts the breaks back.
/// Sources: law.uphasia.com's own paragraph data (only where it matches the live text
/// exactly); for the sections it lacks, a new paragraph wherever the text cites
/// "วรรคหนึ่ง"/"วรรคสอง" (ม.7, 9, 224, 224/1), and the standard layout of ม.4, 224, 1299,
/// 1603, 1604. Every phrase below was checked to occur in the live text.
/// Each entry: the break ("\n\n" = new paragraph, "\n" = new item) followed by the
/// opening words of the part that starts there.
library;

const Map<String, List<String>> kParagraphBreaks = {
  '15': ['\n\nทารกในครรภ์มารดาก็สามารถ'],
  '175': ['\n(๑) ผู้แทนโดยชอบธรรมหรือ', '\n(๒) บุคคลซึ่งศาลสั่งให้เ', '\n(๓) บุคคลผู้แสดงเจตนาเพร', '\n(๔) บุคคลวิกลจริตผู้กระท', '\n\nถ้าบุคคลผู้ทำนิติกรรมอัน'],
  '61': ['\n\nระยะเวลาตามวรรคหนึ่งให้ล', '\n(๑) นับแต่วันที่การรบหรื', '\n(๒) นับแต่วันที่ยานพาหนะ', '\n(๓) นับแต่วันที่เหตุอันต'],
  '28': ['\n\nบุคคลซึ่งศาลได้สั่งให้เป', '\n\nคำสั่งของศาลตามมาตรานี้'],
  '1603': ['\n\nทายาทที่มีสิทธิตามกฎหมาย', '\n\nทายาทที่มีสิทธิตามพินัยกรรม'],
  '1604': ['\n\nเพื่อประโยชน์แห่งมาตรานี้'],
  '9': ['\n\nลายพิมพ์นิ้วมือ', '\n\nความในวรรคสอง'],
  '7': ['\n\nอัตราตามวรรคหนึ่ง'],
  '224/1': ['\n\nข้อตกลงใดขัดกับความในวรรคหนึ่ง'],
  '653': ['\n\nในการกู้ยืมเงินมีหลักฐาน'],
  '655': ['\n\nส่วนประเพณีการค้าขายที่ค'],
  '148': ['\n\nดอกผลธรรมดา หมายความว่า', '\n\nดอกผลนิตินัย หมายความว่า'],
  '144': ['\n\nเจ้าของทรัพย์ย่อมมีกรรมส'],
  '145': ['\n\nไม้ล้มลุกหรือธัญชาติอันจ'],
  '147': ['\n\nอุปกรณ์ที่แยกออกจากทรัพย', '\n\nอุปกรณ์ย่อมตกติดไปกับทรั'],
  '1299': ['\n\nถ้ามีผู้ได้มาซึ่งอสังหาริมทรัพย์'],
  '4': ['\n\nเมื่อไม่มีบทกฎหมายที่จะยกมาปรับคดีได้'],
  '224': ['\n\nห้ามมิให้คิดดอกเบี้ยซ้อนดอกเบี้ย', '\n\nการพิสูจน์ค่าเสียหายอย่างอื่น'],
};

/// [text] with its paragraph and item breaks restored. Unknown sections, or a
/// phrase that is no longer in the text, leave that part unchanged.
String layoutStatute(String section, String text) {
  var out = text;
  var from = 0;
  for (final entry in kParagraphBreaks[section] ?? const <String>[]) {
    final sep = entry.startsWith('\n\n') ? '\n\n' : '\n';
    final phrase = entry.substring(sep.length);
    final i = out.indexOf(phrase, from);
    if (i < 0) continue;
    final head = out.substring(0, i).trimRight();
    out = '$head$sep${out.substring(i)}';
    from = head.length + sep.length + phrase.length;
  }
  return out;
}
