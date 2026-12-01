// Google Apps Script: paste into Extensions > Apps Script of a Google Sheet
const SHEET = 'Phones', FOLDER = 'OmMobilePhotos';
function sh() {
  const s = SpreadsheetApp.getActiveSpreadsheet();
  let t = s.getSheetByName(SHEET);
  if (!t) { t = s.insertSheet(SHEET); t.appendRow(['id','model','status','buy','sell','profit','buyer','buyer phone','photo link','data']); }
  return t;
}
function doGet() {
  const v = sh().getDataRange().getValues().slice(1);
  return ContentService.createTextOutput('[' + v.map(r => r[9]).filter(String).join(',') + ']').setMimeType(ContentService.MimeType.JSON);
}
function doPost(e) {
  const d = JSON.parse(e.postData.contents), p = d.phone, t = sh();
  let link = '';
  if (d.photo) {
    const f = DriveApp.getFoldersByName(FOLDER);
    const dir = f.hasNext() ? f.next() : DriveApp.createFolder(FOLDER);
    link = dir.createFile(Utilities.newBlob(Utilities.base64Decode(d.photo), 'image/jpeg', p.id + '.jpg')).getUrl();
  }
  const last = t.getLastRow();
  const ids = last > 1 ? t.getRange(2, 1, last - 1, 1).getValues().map(r => String(r[0])) : [];
  const i = ids.indexOf(String(p.id));
  const row = i < 0 ? last + 1 : i + 2;
  const old = i < 0 ? '' : t.getRange(row, 9).getValue();
  t.getRange(row, 1, 1, 10).setValues([[p.id, p.model, p.status, p.buy || 0, p.sell || 0, p.profit || 0, p.buyer || '', p.buyerPhone || '', link || old, JSON.stringify(p)]]);
  return ContentService.createTextOutput('ok');
}
