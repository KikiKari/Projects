#!/usr/bin/env lua
-- abstraction-provenance: {"artifact_sha256": "15a9a0b508eb44b50f5468f79db8b5eb7008ecf766f1d077ade99512d33df244", "source_sha256": "dd2fb3ad5bb22a75afbf2a71e58025215a6cba660525d3fa1c6b4ea12fc311fb", "target_language": "lua"}
-- periodensystem.html — portiert nach lua
-- Quelle: html, Onboarding@main:docs/reference-library/examples/periodensystem.html
-- Erzeugt: 2026-12-25 durch ABSTRACTIONS_MANAGER.py

-- periodensystem.lua
-- Erzeugt das interaktive Periodensystem als HTML-Datei

local function write_html(filename)
    local file = assert(io.open(filename, "w"), "Konnte Datei nicht öffnen")

    local function out(...)
        file:write(...)
    end

    -- Hilfsfunktionen für HTML-Erzeugung
    local function tag(name, attrs, content)
        local attr_str = ""
        for k, v in pairs(attrs) do
            attr_str = attr_str .. " " .. k .. '="' .. v .. '"'
        end
        if content then
            return "<" .. name .. attr_str .. ">" .. content .. "</" .. name .. ">"
        else
            return "<" .. name .. attr_str .. "/>"
        end
    end

    -- Datenstruktur für Elemente
    local elements = {
        {1,'H','Wasserstoff','1,008','nm',1,1},{2,'He','Helium','4,003','eg',1,18},
        {3,'Li','Lithium','6,94','am',2,1},{4,'Be','Beryllium','9,012','em',2,2},
        {5,'B','Bor','10,81','hm',2,13},{6,'C','Kohlenstoff','12,011','nm',2,14},
        {7,'N','Stickstoff','14,007','nm',2,15},{8,'O','Sauerstoff','15,999','nm',2,16},
        {9,'F','Fluor','18,998','h',2,17},{10,'Ne','Neon','20,180','eg',2,18},
        {11,'Na','Natrium','22,990','am',3,1},{12,'Mg','Magnesium','24,305','em',3,2},
        {13,'Al','Aluminium','26,982','ptm',3,13},{14,'Si','Silicium','28,085','hm',3,14},
        {15,'P','Phosphor','30,974','nm',3,15},{16,'S','Schwefel','32,06','nm',3,16},
        {17,'Cl','Chlor','35,45','h',3,17},{18,'Ar','Argon','39,948','eg',3,18},
        {19,'K','Kalium','39,098','am',4,1},{20,'Ca','Calcium','40,078','em',4,2},
        {21,'Sc','Scandium','44,956','tm',4,3},{22,'Ti','Titan','47,867','tm',4,4},
        {23,'V','Vanadium','50,942','tm',4,5},{24,'Cr','Chrom','51,996','tm',4,6},
        {25,'Mn','Mangan','54,938','tm',4,7},{26,'Fe','Eisen','55,845','tm',4,8},
        {27,'Co','Cobalt','58,933','tm',4,9},{28,'Ni','Nickel','58,693','tm',4,10},
        {29,'Cu','Kupfer','63,546','tm',4,11},{30,'Zn','Zink','65,38','tm',4,12},
        {31,'Ga','Gallium','69,723','ptm',4,13},{32,'Ge','Germanium','72,630','hm',4,14},
        {33,'As','Arsen','74,922','hm',4,15},{34,'Se','Selen','78,971','nm',4,16},
        {35,'Br','Brom','79,904','h',4,17},{36,'Kr','Krypton','83,798','eg',4,18},
        {37,'Rb','Rubidium','85,468','am',5,1},{38,'Sr','Strontium','87,62','em',5,2},
        {39,'Y','Yttrium','88,906','tm',5,3},{40,'Zr','Zirconium','91,224','tm',5,4},
        {41,'Nb','Niob','92,906','tm',5,5},{42,'Mo','Molybdän','95,95','tm',5,6},
        {43,'Tc','Technetium','98','tm',5,7},{44,'Ru','Ruthenium','101,07','tm',5,8},
        {45,'Rh','Rhodium','102,906','tm',5,9},{46,'Pd','Palladium','106,42','tm',5,10},
        {47,'Ag','Silber','107,868','tm',5,11},{48,'Cd','Cadmium','112,414','tm',5,12},
        {49,'In','Indium','114,818','ptm',5,13},{50,'Sn','Zinn','118,710','ptm',5,14},
        {51,'Sb','Antimon','121,760','hm',5,15},{52,'Te','Tellur','127,60','hm',5,16},
        {53,'I','Iod','126,904','h',5,17},{54,'Xe','Xenon','131,293','eg',5,18},
        {55,'Cs','Caesium','132,905','am',6,1},{56,'Ba','Barium','137,327','em',6,2},
        {57,'La','Lanthan','138,905','la',8,3},{58,'Ce','Cer','140,116','la',8,4},
        {59,'Pr','Praseodym','140,908','la',8,5},{60,'Nd','Neodym','144,242','la',8,6},
        {61,'Pm','Promethium','145','la',8,7},{62,'Sm','Samarium','150,36','la',8,8},
        {63,'Eu','Europium','151,964','la',8,9},{64,'Gd','Gadolinium','157,25','la',8,10},
        {65,'Tb','Terbium','158,925','la',8,11},{66,'Dy','Dysprosium','162,500','la',8,12},
        {67,'Ho','Holmium','164,930','la',8,13},{68,'Er','Erbium','167,259','la',8,14},
        {69,'Tm','Thulium','168,934','la',8,15},{70,'Yb','Ytterbium','173,045','la',8,16},
        {71,'Lu','Lutetium','174,967','la',8,17},
        {72,'Hf','Hafnium','178,486','tm',6,4},{73,'Ta','Tantal','180,948','tm',6,5},
        {74,'W','Wolfram','183,84','tm',6,6},{75,'Re','Rhenium','186,207','tm',6,7},
        {76,'Os','Osmium','190,23','tm',6,8},{77,'Ir','Iridium','192,217','tm',6,9},
        {78,'Pt','Platin','195,084','tm',6,10},{79,'Au','Gold','196,967','tm',6,11},
        {80,'Hg','Quecksilber','200,592','tm',6,12},{81,'Tl','Thallium','204,38','ptm',6,13},
        {82,'Pb','Blei','207,2','ptm',6,14},{83,'Bi','Bismut','208,980','ptm',6,15},
        {84,'Po','Polonium','209','ptm',6,16},{85,'At','Astat','210','h',6,17},
        {86,'Rn','Radon','222','eg',6,18},
        {87,'Fr','Francium','223','am',7,1},{88,'Ra','Radium','226','em',7,2},
        {89,'Ac','Actinium','227','ac',9,3},{90,'Th','Thorium','232,038','ac',9,4},
        {91,'Pa','Protactinium','231,036','ac',9,5},{92,'U','Uran','238,029','ac',9,6},
        {93,'Np','Neptunium','237','ac',9,7},{94,'Pu','Plutonium','244','ac',9,8},
        {95,'Am','Americium','243','ac',9,9},{96,'Cm','Curium','247','ac',9,10},
        {97,'Bk','Berkelium','247','ac',9,11},{98,'Cf','Californium','251','ac',9,12},
        {99,'Es','Einsteinium','252','ac',9,13},{100,'Fm','Fermium','257','ac',9,14},
        {101,'Md','Mendelevium','258','ac',9,15},{102,'No','Nobelium','259','ac',9,16},
        {103,'Lr','Lawrencium','266','ac',9,17},
        {104,'Rf','Rutherfordium','267','tm',7,4},{105,'Db','Dubnium','268','tm',7,5},
        {106,'Sg','Seaborgium','269','tm',7,6},{107,'Bh','Bohrium','270','tm',7,7},
        {108,'Hs','Hassium','270','tm',7,8},{109,'Mt','Meitnerium','278','tm',7,9},
        {110,'Ds','Darmstadtium','281','tm',7,10},{111,'Rg','Roentgenium','282','tm',7,11},
        {112,'Cn','Copernicium','285','tm',7,12},{113,'Nh','Nihonium','286','ptm',7,13},
        {114,'Fl','Flerovium','289','ptm',7,14},{115,'Mc','Moscovium','289','ptm',7,15},
        {116,'Lv','Livermorium','293','ptm',7,16},{117,'Ts','Tenness','294','h',7,17},
        {118,'Og','Oganesson','294','eg',7,18}
    }

    local cat_names = {
        am='Alkalimetall', em='Erdalkalimetall', tm='Übergangsmetall',
        ptm='Metall (Hauptgr.)', hm='Halbmetall', nm='Nichtmetall',
        h='Halogen', eg='Edelgas', la='Lanthanoid', ac='Actinoid'
    }

    local cat_pl_names = {
        am='Alkalimetalle', em='Erdalkalimetalle', tm='Übergangsmetalle',
        ptm='Metalle (Hauptgr.)', hm='Halbmetalle', nm='Nichtmetalle',
        h='Halogene', eg='Edelgase', la='Lanthanoide', ac='Actinoide'
    }

    -- HTML-Struktur erzeugen
    out("<!DOCTYPE html>\n")
    out("<html lang=\"de\">\n")
    out("<head>\n")
    out("<meta charset=\"UTF-8\">\n")
    out("<meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n")
    out("<title>Interaktives Periodensystem</title>\n")
    out("<style>\n")
    out("* { box-sizing: border-box; margin: 0; padding: 0; }\n")
    out(":root {\n")
    out("  --bg: #fafaf7;\n")
    out("  --surface: #ffffff;\n")
    out("  --border: rgba(0,0,0,0.12);\n")
    out("  --text: #1a1a1a;\n")
    out("  --text-muted: #666;\n")
    out("}\n")
    out("@media (prefers-color-scheme: dark) {\n")
    out("  :root {\n")
    out("    --bg: #1a1a1a;\n")
    out("    --surface: #242424;\n")
    out("    --border: rgba(255,255,255,0.15);\n")
    out("    --text: #f0f0f0;\n")
    out("    --text-muted: #aaa;\n")
    out("  }\n")
    out("}\n")
    out("body {\n")
    out("  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', system-ui, sans-serif;\n")
    out("  background: var(--bg);\n")
    out("  color: var(--text);\n")
    out("  padding: 24px;\n")
    out("  max-width: 1100px;\n")
    out("  margin: 0 auto;\n")
    out("  line-height: 1.5;\n")
    out("}\n")
    out("h1 { font-size: 22px; font-weight: 500; margin-bottom: 4px; }\n")
    out(".subtitle { color: var(--text-muted); font-size: 14px; margin-bottom: 20px; }\n")
    out(".detail {\n")
    out("  background: var(--surface);\n")
    out("  border: 1px solid var(--border);\n")
    out("  border-radius: 12px;\n")
    out("  padding: 16px 20px;\n")
    out("  min-height: 110px;\n")
    out("  display: flex;\n")
    out("  align-items: center;\n")
    out("  gap: 20px;\n")
    out("  margin-bottom: 16px;\n")
    out("}\n")
    out(".detail-empty {\n")
    out("  color: var(--text-muted);\n")
    out("  font-size: 14px;\n")
    out("  text-align: center;\n")
    out("  width: 100%;\n")
    out("}\n")
    out(".symbol-box {\n")
    out("  font-size: 40px;\n")
    out("  font-weight: 500;\n")
    out("  line-height: 1;\n")
    out("  width: 80px;\n")
    out("  height: 80px;\n")
    out("  display: flex;\n")
    out("  align-items: center;\n")
    out("  justify-content: center;\n")
    out("  border-radius: 8px;\n")
    out("  flex-shrink: 0;\n")
    out("}\n")
    out(".info-name { font-size: 20px; font-weight: 500; margin-bottom: 8px; }\n")
    out(".info-meta {\n")
    out("  font-size: 13px;\n")
    out("  color: var(--text-muted);\n")
    out("  display: grid;\n")
    out("  grid-template-columns: repeat(2, minmax(0, 1fr));\n")
    out("  gap: 4px 24px;\n")
    out("}\n")
    out(".info-meta b { font-weight: 500; color: var(--text); margin-left: 6px; }\n")
    out(".grid {\n")
    out("  display: grid;\n")
    out("  grid-template-columns: repeat(18, minmax(0, 1fr));\n")
    out("  gap: 3px;\n")
    out("}\n")
    out(".fgrid { margin-top: 8px; }\n")
    out(".cell {\n")
    out("  aspect-ratio: 1;\n")
    out("  border-radius: 4px;\n")
    out("  padding: 3px;\n")
    out("  display: flex;\n")
    out("  flex-direction: column;\n")
    out("  align-items: center;\n")
    out("  justify-content: center;\n")
    out("  cursor: pointer;\n")
    out("  font-family: inherit;\n")
    out("  line-height: 1;\n")
    out("  transition: transform 0.12s ease;\n")
    out("  border: 0;\n")
    out("  position: relative;\n")
    out("  overflow: hidden;\n")
    out("}\n")
    out(".cell:hover { transform: scale(1.18); z-index: 5; box-shadow: 0 2px 8px rgba(0,0,0,0.15); }\n")
    out(".cell:focus-visible { outline: 2px solid var(--text); outline-offset: 1px; }\n")
    out(".cell.active { outline: 2px solid var(--text); outline-offset: 1px; z-index: 4; }\n")
    out(".cell .num { font-size: 9px; opacity: 0.75; align-self: flex-start; line-height: 1; padding-left: 2px; }\n")
    out(".cell .sym { font-size: 14px; font-weight: 500; margin-top: 2px; }\n")
    out(".cell-marker {\n")
    out("  cursor: default;\n")
    out("  font-size: 9px;\n")
    out("  font-weight: 500;\n")
    out("  border: 1px dashed currentColor;\n")
    out("  background: transparent !important;\n")
    out("}\n")
    out(".cell-marker:hover { transform: none; box-shadow: none; }\n")
    out(".cat-am { background: #FCEBEB; color: #501313; }\n")
    out(".cat-em { background: #FAEEDA; color: #412402; }\n")
    out(".cat-tm { background: #E6F1FB; color: #042C53; }\n")
    out(".cat-ptm { background: #F1EFE8; color: #2C2C2A; }\n")
    out(".cat-hm { background: #E1F5EE; color: #04342C; }\n")
    out(".cat-nm { background: #EAF3DE; color: #173404; }\n")
    out(".cat-h { background: #EEEDFE; color: #26215C; }\n")
    out(".cat-eg { background: #FBEAF0; color: #4B1528; }\n")
    out(".cat-la { background: #FAECE7; color: #4A1B0C; }\n")
    out(".cat-ac { background: #F5C4B3; color: #4A1B0C; }\n")
    out("@media (prefers-color-scheme: dark) {\n")
    out("  .cat-am { background: #791F1F; color: #F7C1C1; }\n")
    out("  .cat-em { background: #633806; color: #FAC775; }\n")
    out("  .cat-tm { background: #0C447C; color: #B5D4F4; }\n")
    out("  .cat-ptm { background: #444441; color: #D3D1C7; }\n")
    out("  .cat-hm { background: #085041; color: #9FE1CB; }\n")
    out("  .cat-nm { background: #27500A; color: #C0DD97; }\n")
    out("  .cat-h { background: #3C3489; color: #CECBF6; }\n")
    out("  .cat-eg { background: #72243E; color: #F4C0D1; }\n")
    out("  .cat-la { background: #712B13; color: #F5C4B3; }\n")
    out("  .cat-ac { background: #993C1D; color: #F5C4B3; }\n")
    out("}\n")
    out(".legend {\n")
    out("  display: grid;\n")
    out("  grid-template-columns: repeat(auto-fit, minmax(160px, 1fr));\n")
    out("  gap: 8px 16px;\n")
    out("  margin-top: 24px;\n")
    out("  font-size: 12px;\n")
    out("  color: var(--text-muted);\n")
    out("}\n")
    out(".legend-item { display: flex; align-items: center; gap: 8px; }\n")
    out(".legend-swatch { width: 14px; height: 14px; border-radius: 3px; flex-shrink: 0; }\n")
    out("</style>\n")
    out("</head>\n")
    out("<body>\n")
    out("<h1>Periodensystem der Elemente</h1>\n")
    out("<p class=\"subtitle\">Klicke auf ein Element, um Details zu sehen.</p>\n")
    out("<div class=\"detail\" id=\"detail\"><div class=\"detail-empty\">Klicke auf ein Element, um Details zu sehen</div></div>\n")
    out("<div class=\"grid\" id=\"main\"></div>\n")
    out("<div class=\"grid fgrid\" id=\"fblock\"></div>\n")
    out("<div class=\"legend\" id=\"legend\"></div>\n")
    out("<script>\n")
    out("const E = [\n")
    for _, el in ipairs(elements) do
        out(string.format("  [%d,'%s','%s','%s','%s',%d,%d],\n", el[1], el[2], el[3], el[4], el[5], el[6], el[7]))
    end
    out("];\n")
    out("const CAT = {\n")
    out("  am:'Alkalimetall', em:'Erdalkalimetall', tm:'Übergangsmetall',\n")
    out("  ptm:'Metall (Hauptgr.)', hm:'Halbmetall', nm:'Nichtmetall',\n")
    out("  h:'Halogen', eg:'Edelgas', la:'Lanthanoid', ac:'Actinoid'\n")
    out("};\n")
    out("const CATPL = {\n")
    out("  am:'Alkalimetalle', em:'Erdalkalimetalle', tm:'Übergangsmetalle',\n")
    out("  ptm:'Metalle (Hauptgr.)', hm:'Halbmetalle', nm:'Nichtmetalle',\n")
    out("  h:'Halogene', eg:'Edelgase', la:'Lanthanoide', ac:'Actinoide'\n")
    out("};\n")
    out("function showDetail(el) {\n")
    out("  const [z, sym, name, mass, cat, row, col] = el;\n")
    out("  const period = row >= 8 ? (row === 8 ? 6 : 7) : row;\n")
    out("  const group = row >= 8 ? 'f-Block' : col;\n")
    out("  document.getElementById('detail').innerHTML = `\n")
    out("    <div class=\"symbol-box cat-\" + cat + \">\" + sym + \"</div>\n")
    out("    <div style=\"flex:1;min-width:0\">\n")
    out("      <div class=\"info-name\">\" + name + \"</div>\n")
    out("      <div class=\"info-meta\">\n")
    out("        <span>Ordnungszahl:<b>\" + z + \"</b></span>\n")
    out("        <span>Atommasse:<b>\" + mass + \" u</b></span>\n")
    out("        <span>Periode:<b>\" + period + \"</b></span>\n")
    out("        <span>Gruppe:<b>\" + group + \"</b></span>\n")
    out("        <span style=\"grid-column:1/-1\">Kategorie:<b>\" + CAT[cat] + \"</b></span>\n")
    out("      </div>\n")
    out("    </div>`;\n")
    out("  document.querySelectorAll('.cell.active').forEach(c => c.classList.remove('active'));\n")
    out("  const cell = document.querySelector(`[data-z=\"\" + z + \"\"]`);\n")
    out("  if (cell) cell.classList.add('active');\n")
    out("}\n")
    out("function makeCell(el) {\n")
    out("  const [z, sym, name, mass, cat, row, col] = el;\n")
    out("  const c = document.createElement('button');\n")
    out("  c.className = `cell cat-\" + cat + \"`;\n")
    out("  c.style.gridColumn = col;\n")
    out("  c.style.gridRow = row >= 8 ? row - 7 : row;\n")
    out("  c.dataset.z = z;\n")
    out("  c.title = `\" + name + \" (\" + sym + \")`;\n")
    out("  c.innerHTML = `<span class=\"num\">\" + z + \"</span><span class=\"sym\">\" + sym + \"</span>`;\n")
    out("  c.onclick = () => showDetail(el);\n")
    out("  return c;\n")
    out("}\n")
    out("const main = document.getElementById('main');\n")
    out("const fblock = document.getElementById('fblock');\n")
    out("[[6, 'la', '57-71'], [7, 'ac', '89-103']].forEach(([r, cat, txt]) => {\n")
    out("  const m = document.createElement('div');\n")
    out("  m.className = `cell cell-marker cat-\" + cat + \"`;\n")
    out("  m.style.gridColumn = 3;\n")
    out("  m.style.gridRow = r;\n")
    out("  m.textContent = txt;\n")
    out("  main.appendChild(m);\n")
    out("});\n")
    out("E.forEach(el => {\n")
    out("  const c = makeCell(el);\n")
    out("  if (el[5] >= 8) fblock.appendChild(c);\n")
    out("  else main.appendChild(c);\n")
    out("});\n")
    out("const legend = document.getElementById('legend');\n")
    out("Object.entries(CATPL).forEach(([k, v]) => {\n")
    out("  const item = document.createElement('div');\n")
    out("  item.className = 'legend-item';\n")
    out("  item.innerHTML = `<span class=\"legend-swatch cat-\" + k + \"\"></span><span>\" + v + \"</span>`;\n")
    out("  legend.appendChild(item);\n")
    out("});\n")
    out("</script>\n")
    out("</body>\n")
    out("</html>\n")

    file:close()
end

-- Hauptprogramm: Dateiname aus Kommandozeilenparameter entnehmen
local filename = "periodensystem.html"
if arg and arg[1] then
    filename = arg[1]
end

write_html(filename)
