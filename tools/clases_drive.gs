// Script de Google Apps Script: lista los vídeos de la carpeta "Clases app" de tu Drive.
// Los deja visibles "para cualquiera con el enlace" y SIN descarga/copia/impresión.
const TOKEN = 'PON_AQUI_UNA_CLAVE_LARGA';   // inventa una (letras y números, 20+ caracteres)
const CARPETA = 'Clases app';

function doGet(e) {
  if (!e || !e.parameter || e.parameter.t !== TOKEN) return salida({ error: 'token' });
  const it = DriveApp.getFoldersByName(CARPETA);
  if (!it.hasNext()) return salida({ error: 'carpeta' });
  const files = it.next().getFiles(), res = [];
  while (files.hasNext()) {
    const f = files.next();
    if (f.getMimeType().indexOf('video/') !== 0) continue;
    const id = f.getId();
    if (f.getSharingAccess() !== DriveApp.Access.ANYONE_WITH_LINK) f.setSharing(DriveApp.Access.ANYONE_WITH_LINK, DriveApp.Permission.VIEW);
    if (!Drive.Files.get(id, { fields: 'copyRequiresWriterPermission' }).copyRequiresWriterPermission)
      Drive.Files.update({ copyRequiresWriterPermission: true }, id);
    res.push({ id: id, name: f.getName(), date: fecha(f) });
  }
  return salida({ videos: res });
}
function fecha(f) {
  const m = f.getName().match(/(20\d\d)[-_.]?(0[1-9]|1[0-2])[-_.]?(0[1-9]|[12]\d|3[01])/);
  if (m) return m[1] + '-' + m[2] + '-' + m[3];
  return Utilities.formatDate(f.getDateCreated(), 'Europe/Madrid', 'yyyy-MM-dd');
}
function salida(o) { return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON); }
