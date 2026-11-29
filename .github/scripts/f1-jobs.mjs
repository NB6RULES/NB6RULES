// Copies the public columns of the Airtable job tracker into f1-jobs/listings.json.
// The "Applied" column is deliberately never requested.
import { readFileSync, writeFileSync } from "node:fs";

const token = process.env.AIRTABLE_TOKEN;
if (!token) throw new Error("Add the AIRTABLE_TOKEN repository secret first.");

const BASE = "appPtrovKWZ6KTCqT", TABLE = "tblROsoFvDudicgIh", OUT = "f1-jobs/listings.json";
const FIELDS = {
  role: "fldVJqq8qQvAiylwx", team: "fldvI5aK48YRjcOYP", url: "fldCDTphOWG61PWqb", type: "fld3MNR3WKOS3g5OH",
  status: "fldH95Hi3xQTbygxP", closes: "fldKaYw1ocUCjn5So", exact: "fldPok8qxmZzsjhYG", location: "fldiOgENPwtUqUfdQ",
  start: "fld1fbj6Qp9BGCVEv", eligibility: "fldxoL01ov2rkfCct", checked: "fldxDFet1IS0B8N0R", note: "fldUk3habUrDxWh2V",
  series: "fldF6RUtTV88f3vsM", country: "fldZRR912KdruyZvK",
};

const listings = [];
let offset;
do {
  const q = new URLSearchParams({ pageSize: "100", returnFieldsByFieldId: "true" });
  for (const id of Object.values(FIELDS)) q.append("fields[]", id);
  if (offset) q.set("offset", offset);
  const res = await fetch(`https://api.airtable.com/v0/${BASE}/${TABLE}?${q}`, { headers: { Authorization: `Bearer ${token}` } });
  if (!res.ok) throw new Error(`Airtable replied ${res.status}`);
  const page = await res.json();
  for (const r of page.records) {
    const row = {};
    for (const [key, id] of Object.entries(FIELDS)) if (r.fields[id] != null) row[key] = r.fields[id];
    if (row.role) listings.push(row);
  }
  offset = page.offset;
} while (offset);

if (!listings.length) throw new Error("Airtable returned no rows; keeping the previous file.");
listings.sort((a, b) => `${a.team ?? ""}${a.role}`.localeCompare(`${b.team ?? ""}${b.role}`));

let old;
try { old = JSON.parse(readFileSync(OUT, "utf8")).listings; } catch {}
const changed = JSON.stringify(old) !== JSON.stringify(listings);
writeFileSync(OUT, JSON.stringify({ syncedAt: new Date().toISOString(), listings }, null, 1) + "\n");
console.log(`${listings.length} roles, ${changed ? "changed" : "unchanged"}`);
