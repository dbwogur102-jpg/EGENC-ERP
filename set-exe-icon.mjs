import * as ResEdit from "resedit";
import * as PE from "pe-library";
import fs from "fs";
const exePath = process.argv[2], icoPath = process.argv[3];
const exe = PE.NtExecutable.from(fs.readFileSync(exePath), { ignoreCert: true });
const res = PE.NtExecutableResource.from(exe);
const ico = ResEdit.Data.IconFile.from(fs.readFileSync(icoPath));
const groups = ResEdit.Resource.IconGroupEntry.fromEntries(res.entries);
const gid = groups.length ? groups[0].id : 1, lang = groups.length ? groups[0].lang : 1033;
ResEdit.Resource.IconGroupEntry.replaceIconsForResource(res.entries, gid, lang, ico.icons.map(i => i.data));
const vis = ResEdit.Resource.VersionInfo.fromEntries(res.entries);
for (const vi of vis) {
  const langs = vi.getAllLanguagesForStringValues();
  for (const l of langs) vi.setStringValues(l, { FileDescription: "EG ERP", ProductName: "EG ERP", CompanyName: "EG ENC", LegalCopyright: "EG ENC", InternalName: "EG ERP", OriginalFilename: "EG ERP.exe" });
  vi.setFileVersion(1, 0, 0, 0); vi.setProductVersion(1, 0, 0, 0);
  vi.outputToResourceEntries(res.entries);
}
res.outputResource(exe);
fs.writeFileSync(exePath, Buffer.from(exe.generate()));
console.log("icon set", groups.length, vis.length);
