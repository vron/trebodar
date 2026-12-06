#let p = json("projekt.json")
#set document(title: p.objekt, author: p.upprattad)
#set page(
  paper: "a4",
  margin: (x: 18mm, top: 20mm, bottom: 16mm),
  header: context [
    #set text(8pt)
    #grid(columns: (1fr, auto), p.namn, [#p.dokument rev #p.revision · Sida #counter(page).display() av #counter(page).final().first()])
    #v(-2pt)
    #line(length: 100%, stroke: 0.4pt)
  ],
)
#set text(font: "Carlito", size: 9.5pt, lang: "sv")
#set par(justify: false, leading: 0.55em, spacing: 0.75em)
#show math.equation: it => {
  show ",": math.class("normal", ",")
  it
}
#set heading(numbering: "1.1", supplement: [avsnitt])
#show heading.where(level: 1): it => {
  v(5pt)
  block(below: 5pt, text(size: 11pt, weight: "bold")[#counter(heading).display() #h(4pt) #it.body])
}
#show heading.where(level: 2): it => block(above: 8pt, below: 4pt, text(size: 9.8pt, weight: "bold")[#counter(heading).display() #h(3pt) #it.body])
#show figure.caption: set text(size: 8pt)
#set table(stroke: (x, y) => (top: if y == 0 { 0.6pt } else { 0.3pt + luma(170) }, bottom: 0.6pt), inset: (x: 4pt, y: 2.4pt))
#show table.cell.where(y: 0): set text(weight: "bold")
#let D = json("data.json")
#let tab(..args) = text(size: 8.6pt, table(..args))
#let liten(..args) = text(size: 7.9pt, table(..args))
#let M = D.mat
#let A = D.arm
#let BY = D.bygg
#let U = D.utf
#let P3 = D.platta.at(U.namn)

#table(
  columns: (auto, 1fr, auto, auto),
  stroke: 0.4pt,
  inset: 4pt,
  [*Projekt*], p.namn, [*Dokument*], [#p.dokument, rev #p.revision],
  [*Objekt*], p.objekt, [*Datum*], p.datum,
  [*Innehåll*], [Källarväggar av Sundolitt Kub 350-150 mot jord, byggskedet och bottenplatta på cellplast], [*Upprättad*], p.upprattad,
)

= Inledning

Handlingen redovisar källarens väggar och bottenplattan. Väggarna gjuts i Sundolitt Kub 350-150. Kub är element av cellplast EPS 120, 100 mm på var sida, som är kvarsittande form för en armerad betongkärna, 150 mm. Kärnan räknas som en vanlig betongvägg med samma tvärsnitt. Ytterväggarna mot jord hålls i botten av bottenplattan och i toppen av mellanbjälklaget, som gjuts på väggarna när de har gjutits i full höjd.
// Kub 350-150 heter U17 hos Sundolitt; godkännandet är SINTEF Teknisk Godkjenning TG 2216.

Handlingen redovisar också byggskedet innan mellanbjälklaget har gjutits:
- hur V3 och V20 bär fyllningen innan bjälklaget finns;
- vilken hållfasthet betongen behöver när det fylls mot väggarna, och hur många dygn den då ska härda.
// Ordningen väggar, fyllning och bjälklag står i TP-01.

Bottenplattan är 100 mm på #U.t_eps mm cellplast med kantbalkar i L-element (höjd #U.H), balkar under innerväggarna och plintar under rören. Bottenplattan, väggarna, rören och mellanbjälklaget (K-05) räknas i en gemensam FE-modell, så att skillnaden i sättning mellan rör och väggar ingår.

Regler: SS-EN 1990, SS-EN 1991-1-1, SS-EN 1991-1-6, SS-EN 1992-1-1, SS-EN 1992-1-2 och SS-EN 1997-1 med EKS 12, samt TG 2216 och Sundolitts monteringsanvisning för Kub (2022). Säkerhetsklass 2 ($gamma_d$ = 0,91), livslängd 50 år, geoteknisk kategori 1.

*Resultat.*
#tab(
  columns: (44mm, 1fr),
  align: (left, left),
  table.header([Del], [Resultat]),
  [Väggar mot jord, färdigt läge], [Lodräta järn på insidan #A.txt i #D.armlist.tat och #D.armlist.gles_txt (TG 2216) i #D.armlist.gles. Böjning högst #D.vmax.utn (#D.vmax.namn), tvärkraft #D.vmax.utnV, fogen mot bottenplattan #D.fog.utnb],
  [Fasaden med öppningarna], [Pelarna #D.fasad.utn, bröstningen med 2 Ø12 under öppningarna],
  [Vertikal last], [Ytterväggar #D.vert.yutn (#D.vert.ynamn, med jordtrycket), innerväggar #D.vert.iutn],
  [LD4_2 i hörnet V2/V20], [#D.horn.utn],
  [Byggskedet], [V3 bär fyllningen vågrätt mellan hörnen med #BY.hor3 i båda ytorna ($lambda$ = #BY.lam3). Fyll mot väggarna när betongen har nått $f_"ck" (t)$ ≥ #BY.regel MPa: #BY.d10N dygn vid 10 °C (#BY.d10R med snabbhärdande cement), se @hardning],
  [Bottenplatta #U.namn, cellplast], [#M.eps_stark under kantbalken och i hörnet under innerväggarnas balkar #P3.eps_b.utn. #M.eps_undre i det undre skiktet, under innerväggarnas balkar och plintarna #P3.eps_u.utn. #M.eps_ovre i det övre skiktet under plattan #P3.eps_f.utn],
  [Bottenplatta #U.namn, betong], [Kantbalk 450 × #U.h_balk med #P3.kant.uk_txt i underkant och #P3.kant.ok_txt i överkant (#P3.kant.utnM). Platta Ø6 s150 i båda lagren (#P3.falt.utn). Plintar #D.plint_bredd mm, genomstansning högst #P3.plint.max],
  [Mellanbjälklaget (K-05) med sättningar], [Överkant #P3.topp.ok och underkant #P3.topp.uk av K-05:s armering. K-05:s modell ger #P3.topp.ok5 och #P3.topp.uk5],
  [Plattan på mark (plan 1), #M.eps_mark mm cellplast], [#M.eps_mark_grad #P3.mark.f.utn. #M.eps_mark_stark i de två fria hörnen #P3.mark.s.utn],
  [Glidning av huset på grunden], [#D.glid.utn],
)

Det som styr väggarna är packningen intill dem, inte vilojordtrycket. Sundolitts armering för väggar som hålls i topp och botten (Ø10 s300) räcker för jordtrycket men inte för packningstrycket från en vanlig lätt vibroplatta, så de lodräta järnen läggs tätare. Bottenplattan #U.namn räcker, med #M.eps_undre i det undre skiktet, #M.eps_ovre i det övre under plattan och #M.eps_stark bara i L-elementen och i hörnet där innerväggarnas balkar möts.

= Förutsättningar

#figure(placement: auto,
  image("../fig_kallare.svg", width: 90%),
  caption: [Källaren med väggarna, rören och fyllningens höjd mot väggarna (m). Bakom V3 och V20 läggs fyllningen innan mellanbjälklaget gjuts.],
) <fig-kallare>

- *Grund:* sprängt berg som avjämnas med makadam. Grunden dräneras runt huset, och det finns inget vattentryck mot väggar eller platta. Berget och den dränerade makadamen är inte tjälfarliga.
- *Fyllning:* höjden över bottenplattans överkant enligt @fig-kallare[figur].
// Fri höjd M.H mm från bottenplattans överkant till mellanbjälklagets underkant (rörens längd): tre hela Kub-skift à
// 600 mm och ett halvt, 300 mm; bjälklaget 150 mm. Fyllningen är 2,0 m mot de slutna fasaderna utom mot V1 (D.v1 m);
// mot V18 avsatsen utanför sovrummet (D.v18 m); mot V14 från 1,8 till 0,8 m och mot V9 från 0,8 m till noll vid
// öppningen; mot fasaden med öppningarna D.fasad.h m (husets modell). Bakom V3 och V20 ligger plattan på mark på plan 1
// (K-05) på M.eps_mark mm cellplast; där går fyllningen till M.hfm m och plattan är ytlast, M.gmark kN/m² permanent och
// M.qmark kN/m² nyttig.
- *Jordtryck:* vilojordtryck, eftersom väggarna hålls i topp och botten. $K_0 = 1 - sin phi'$ = #M.K0 med $phi'$ = #M.fi° för dränerande krossmaterial, $gamma$ = #M.gamma kN/m³. Last på marken intill väggarna är #M.q kN/m² (gångyta).
// Inga fordon närmare väggarna än 2 m.
- *Packning* (@jordtryck): fyllningen inom 1 m från väggen läggs i lager om högst #M.lager m och packas med en lätt vibroplatta, högst #M.vp_m kg, centrifugalkraft högst #M.vp_F kN och bredd minst #M.vp_b m. Det ger ett kvarstående horisontaltryck på #M.komp kPa. Längre ut än 1 m får fyllningen packas tyngre.
// Källaren är uppvärmd och har golvvärme i bottenplattan. Laster från plan 1 och mellanbjälklaget enligt K-05: samma
// punktlaster, väggar, kombinationer och mönster för nyttig last; laster över en vägg går in i kärnan och sprids 60° mot
// horisontalplanet ned till bottenplattan; nyttig last i källaren 2,0 + 0,7 kN/m².
- *Kombinationer:* jordtrycket och packningstrycket är permanent last, 6.10a med $0,91 dot 1,35$ och 6.10b med $0,91 dot 1,2$. Last på marken är nyttig last. Kärnans krympning är en påtvingad deformation med faktorn 1,0.

#tab(
  columns: (auto, 1fr, auto, auto),
  align: (left, left, right, right),
  table.header([Material], [], [$f_"ck"$ (MPa)], [$gamma_M$]),
  [Betong i väggarna], [Sundolitts recept, räknas som C30/37. Största stenstorlek 16 mm, grov ballast minskad 25 %, sättmått 180–200 mm.], [#M.fck], [1,5],
  [Betong i plattorna], [C30/37, samma betong som väggarna i alla gjutningar. Plattorna räknas som C25/30, på säkra sidan.], [25], [1,5],
  [Armering], [B500B. I väggarna täckande skikt #M.c_in mm mot insidan och #M.c_ut mm mot utsidan till de vågräta järnen], [500], [1,15],
)
Kärnans $E_"cm"$ = #M.Ecm MPa. Kryptalet är #M.kryp och den slutliga krympningen #M.svinn mm/m (SS-EN 1992-1-1 3.1.4 med RH 80 % och $h_0$ = 150 mm; kärnan är inkapslad i cellplast).

#block(breakable: false, tab(
  columns: (auto, auto, auto, auto, auto, auto),
  align: (left, right, right, right, right, right),
  table.header([Cellplast], [$f_"ck"$ (kPa)], [$E_k$ (kPa)], [$f_d$ permanent], [$f_d$ med snö/nyttig], [Långtid 2 %]),
  [S100], [90], [3 000], [28], [35], [30],
  [S200], [180], [6 000], [55], [69], [60],
  [S300], [280], [9 000], [97], [118], [90],
))
// Sundolitts recept B30 (NS-EN 206). Cellplasten: f_d = k_r f_ck/gamma_m med gamma_m = 1,3 och k_r efter lastens
// varaktighet (EPS-Sverige, WSP 10221233); långtidslast vid 2 % deformation enligt tillverkaren; styvhet E_k för
// korttidslast och 0,4 E_k för långtidslast (avsnitt 5.2).

= Källarväggar

== Väggsystemet

Kub 350-150 består av element som staplas i förband och armeras innan kärnan gjuts. Väggen är #M.H mm hög och gjuts i full höjd, ytterväggarna och innerväggarna, med vinkeljärnen till bjälklaget uppstickande. Mellanbjälklaget gjuts sedan på väggarna.
// Elementen är 1 200 × 600 mm (halva element 300 mm); plastbindare håller ihop cellplasten och har fästen för
// armeringen och för gipsskivorna på insidan. Sundolitt tillåter högst 2,4 m per gjutning.

TG 2216 godkänner Kub för väggar mot jord. Ett av de redovisade fallen är vår vägg: den hålls i toppen av ett gjutet bjälklag och i botten av golvet, med fyllning upp till 2,3 m. TG 2216 anger armeringen för det fallet, men den räknar inte med packning intill väggen. Väggarna dimensioneras därför här enligt SS-EN 1992-1-1, och armeringen är minst den som TG 2216 anger:

#tab(
  columns: (auto, 1fr, 1fr),
  align: (left, left, left),
  table.header([Del], [Armering], [Kommentar]),
  [Vågräta järn], [2 Ø10 per skift, ett vid var yta, s600. I de två översta skiften s300], [TG 2216. I V3 s300 i hela höjden (@v3)],
  [Lodräta järn], [På insidan, från bottenplattan upp till bjälklagets överkantsnät: #A.txt i #D.armlist.tat\; #D.armlist.gles_txt i #D.armlist.gles], [TG 2216 anger Ø10 s300; tätare där packningstrycket kräver det (@barformaga, @fasad)],
  [Startjärn], [#A.start på utsidan, #M.start_ned mm ned i kantbalken (bockade) och 1 200 mm upp i väggen], [TG 2216],
  [Vinkeljärn till bjälklaget], [Ø10 med samma avstånd som de lodräta järnen, 650 mm ned i väggen och 500 mm in i bjälklaget under överkantsnätet; gjuts in med väggen], [TG 2216 anger Ø10 s300; pos 14 på R-06],
  [Hörn och anslutningar], [Vinkeljärn Ø10, 750 mm åt var håll, i anslutningarna 900 mm längs den genomgående väggen, vid båda ytorna; skarvar minst #M.skarv mm], [TG 2216 figur 5–7; R-05 detalj C och D],
  [Öppningar], [2 Ø12 längs sidorna och under bröstningen, förankrade 600 mm förbi öppningen. Öppningarna går upp till bjälklaget, som har fri kant över dem (K-05)], [TG 2216],
  [Innerväggar], [Vågräta järn som ovan, startjärn #A.start och lodräta järn #D.inre.arm i kärnans mitt, de lodräta från bottenplattan upp under bjälklagets överkantsnät], [Inget jordtryck; gjuts med ytterväggarna (@vert)],
)

== Jordtryck och packning <jordtryck>

När fyllningen packas intill en vägg som inte kan röra sig, blir ett horisontaltryck kvar i jorden. Det är större än vilojordtrycket nära markytan. Trycket blir $sigma_"komp" = sqrt(2 P gamma slash pi)$, där $P$ är packningsredskapets linjelast, alltså tyngd och centrifugalkraft per meter bredd. För vibroplattan i avsnitt 2 är $P$ = #M.P kN/m, vilket ger $sigma_"komp"$ = #M.komp kPa. Trycket gäller från djupet där $gamma z slash K_a$ når $sigma_"komp"$ ($K_a$ = #M.KA) ned till djupet där vilojordtrycket blir större, alltså i hela fyllningshöjden här.
// Packningstrycket efter Ingold, Géotechnique 1979.

#figure(placement: auto,
  image("../fig_jordtryck.svg", width: 92%),
  caption: [Vägg med 2,0 m fyllning. Vänster: horisontaltrycket. Höger: moment i den lodräta strimlan och bärförmågan med Sundolitts Ø10 s300 och med #A.txt.],
) <fig-jordtryck>

Med 2,0 m fyllning ger vilojordtrycket ensamt #M.M_K0 kNm/m i väggen, och med packningstrycket #M.M_komp kNm/m. Packar man inte inom 1 m från väggen räcker alltså Ø10 s300. Armeringen här tillåter normal packning med lätt vibroplatta, eftersom fyllningen intill väggen annars sätter sig.

== Bärförmåga i färdigt läge <barformaga>

Väggen räknas som en lodrät strimla, fritt upplagd mellan fogen mot bottenplattan och mellanbjälklagets mittplan, $L$ = #M.Ls m. Hörnen och de vinkelräta väggarna hjälper till, men det räknas inte. Ytterväggarna på plan 1 står #M.e mm utanför kärnans mitt.
// M.e_ut mm utanför kärnans yta (K-05). Deras last ger ett moment i väggens topp, som avtar linjärt till noll vid
// bottenplattan; hela momentet läggs på väggen och inget på bjälklaget (på säker sida); det ger drag i insidan, liksom
// jordtrycket.
- *Böjning:* lodräta järn på insidan, $d$ = #A.dv mm. #A.txt ger $M_"Rd"$ = #A.MRd kNm/m (Ø10 s300: #A.MRd300 kNm/m). Största moment är #D.vmax.M kNm/m i #D.vmax.namn, #D.vmax.y m över bottenplattan.
// Varav D.vmax.Mt kNm/m i toppen från lasterna över väggen; D.vmax.utn av bärförmågan (Ø10 s300: D.vmax.utn300).
- *Tvärkraft:* högst #D.vmax.utnV av $V_"Rd,c"$. Ingen tvärkraftsarmering behövs.
// Minimiarmeringen enligt 9.3.1.1 är uppfylld i båda riktningarna. Slankheten lambda = D.vert.lam; för väggarna med
// fyllning är normalkraften liten och gränsen enligt 5.8.3.1 minst D.vert.lam_lim, så andra ordningens effekter är
// försumbara.

#liten(
  columns: (auto, auto, auto, auto, auto, auto, auto, auto, auto, auto),
  align: (left, right, left, right, right, right, right, right, right, left),
  table.header([Vägg], [$L$ (m)], [Fyllning (m)], [$M_"Ed"$ jord + topp], [$M_"Ed"$], [$M_"Rd"$], [Böjning], [$V_"Ed"$ / $V_"Rd,c"$], [$R_"topp"$ / $R_"botten"$], [Minsta]),
  ..D.vagg_fyllda.map(r => ([#r.namn], [#r.L], [#r.fyll], [#r.Mj + #r.Mt], [#r.M], [#r.MRd], [#r.utnM], [#r.V / #r.VRd], [#r.Rt / #r.Rb], [#r.min])).flatten(),
)
#text(size: 8pt)[Moment i kNm/m och krafter i kN/m, dimensionerande. Största fyllning längs väggen.]
// Minsta: den glesaste lodräta armering som räcker för väggen. Övriga väggar (D.vagg_ovriga) har ingen fyllning.

== Fasaden med öppningarna <fasad>

Mot fasaden med öppningarna (#D.fasad.namn) är fyllningen #D.fasad.h m. Betongen i öppningarnas underkant ligger #D.fasad.bro m över bottenplattan. Pelarna mellan öppningarna går upp till bjälklaget. De bär jordtrycket från sin egen bredd och halva öppningarna intill, lodrätt mellan plattorna:

#tab(
  columns: (auto, auto, auto, auto, auto, auto),
  align: (left, right, right, right, left, right),
  table.header([Pelare], [Bredd (m)], [Lastbredd / bredd], [$M_"Ed"$ (kNm/m)], [Lodräta järn], [Böjning]),
  ..D.fasad.pel.map(r => ([#r.namn], [#r.b], [#r.faktor], [#r.M], [#r.arm], [#r.utn])).flatten(),
)
// Smygen och bröstningen har Sundolitts smyglist, 100 mm. Varje pelare får den glesaste lodräta armering som räcker;
// högst D.fasad.utn (D.fasad.utnnamn). Bröstningen spänner vågrätt mellan pelarna, högst D.fasad.oppn m; med
// D.fasad.p kPa ger det D.fasad.Mb kNm/m mot D.fasad.MRdb kNm/m med de vågräta järnen och 2 Ø12 under öppningen.

== Vertikal last och lasterna över väggarna <vert>

Lasten i väggens topp är det största av K-05:s värde över 1 m (med det som står direkt på väggen) och väggens last per meter i den samverkande modellen (@botten). Största värde är #D.vert.Nmax kN/m (#D.vert.Nnamn).
- *Ytterväggar:* normalkraften med egentyngd och oavsiktlig excentricitet $l_0 slash 400$, tillsammans med momentet i @barformaga, eller i väggar utan fyllning momentet från lasterna över väggen. Högst #D.vert.yutn (#D.vert.ynamn: $M_"Ed"$ = #D.vert.yM mot $M_"Rd"$ = #D.vert.yMRd kNm/m med normalkraft). Normalkraften ökar momentkapaciteten, så kontrollen i @barformaga utan normalkraft ligger på säker sida.
// Andra ordningens moment (nominell krökning, 5.8.8) ingår där slankheten överskrider gränsen: D.vert.M2.
- *Innerväggar:* de gjuts i full höjd med ytterväggarna, och deras lodräta järn går upp i bjälklaget, så att de håller emot när plattan vrider sig över dem. Med vridfjädrar längs innerväggarnas upplagslinjer i K-05:s modell (en övre gräns för väggens moment) blir toppmomentet högst #D.inre.Mt kNm/m (#D.inre.Mtn). Nära hörnen mot V4–V6 vill plattan lyfta från väggarna med högst #D.inre.Nt kN/m (#D.inre.Ntn), mot #D.inre.NRdt kN/m för de lodräta järnen. Väggen klarar normalkraften med toppmomentet med högst #D.vert.iutn (#D.vert.inamn). Plattans moment ändras högst #D.inre.dm kNm/m och rörlasterna högst #D.inre.dror kN, så K-05:s fritt upplagda modell gäller.
// Vridfjädern k = 4EI/h = D.inre.k kNm/m per radian och meter (kärnan osprucken, C30/37 korttid, fast fot), samma
// kombinationer som K-05. Lyftet D.inre.Nt kN/m med D.inre.Mtt kNm/m mot D.inre.MRdt kNm/m; järnen D.inre.arm i kärnans
// mitt. Väggen med största normalkraft, toppmoment, l0/400 och andra ordningens moment (5.8.8): D.vert.iM kNm/m varav
// D.vert.iM2 av andra ordningen, mot D.vert.iMRd kNm/m. Plattans moment D.inre.lager D.inre.fran → D.inre.till kNm/m
// under nätets D.inre.MRdnat. Väggens fot för ner högst halva toppmomentet i balken under väggen.
// Lasterna över väggarna: ytterväggarna på plan 1 står M.e_ut mm utanför kärnans yta, mindre än halva bjälklagets
// tjocklek, så lasten går med en tryckstrimla direkt in i kärnan; konsolmomentet till kärnans yta högst D.kant.M kNm/m
// (D.kant.q kN/m) mot D.kant.MRd kNm/m för överkantsnätet.
- *LD4_2* (K-05, #D.horn.F kN dimensionerande) står i hörnet V2/V20, #D.horn.ax och #D.horn.ay mm utanför kärnornas ytor. Bjälklaget ($d$ = #D.horn.d mm) räknas längs kärnornas ytor, $u$ = #D.horn.u mm:
  - tryckstrimlan: $V_"Ed"$ / $V_"Rd,max"$ = #D.horn.F / #D.horn.VRdmax kN (#D.horn.utn_max);
  - tvärkraft med $beta = a_v slash 2d$ = #D.horn.beta (6.2.2(6)): #D.horn.utn_c av $V_"Rd,c"$ = #D.horn.VRdc kN;
  - dragband i överkant: $F a_v slash z$ = #D.horn.T kN mot #D.horn.TRd kN för nätet (#D.horn.utn_T).

  Zon Ö1 i K-05 ger dessutom tilläggsjärn i överkant över hörnet.

== Anslutningar och fogar <ansl>

- *Topp:* väggarna gjuts i full höjd, och mellanbjälklaget gjuts sedan på dem. Bjälklaget vilar på hela kärnan (TG 2216 kräver minst 100 mm). Den yttre cellplasten i det översta skiftet kapas i bjälklagets underkant, och bjälklaget går ut till 30 mm från väggens ytterliv, med 30 mm kantisolering utanför (husets modell). Vinkeljärnen gjuts in i väggen och förankrar den i bjälklaget. Största reaktion i toppen är #D.vmax.Rt kN/m; med vinkeljärnen genom fogen och en uppruggad yta (6.2.5) är fogens utnyttjande #D.fog.utntopp.
- *Botten:* kärnan gjuts direkt på kantbalkens uppruggade överkant, och startjärnen går genom fogen. Bottenplattan är golvet som håller väggens fot, och kärnan står i kontakt med den, som TG 2216 kräver när fyllningen är högre än 1 m. Största reaktion i botten är #D.vmax.Rb kN/m. Fogen har bärförmågan #D.fog.vrb MPa. Det ger högst #D.fog.utnb.
// 6.2.5: uppruggad yta, startjärnen, väggens egentyngd.
// Hörn och anslutningar: vågräta järn med vinkeljärn enligt TG 2216 figur 5–7 (R-05 detalj C och D).
- *Innerväggar:* som ytterväggarna gjuts de i full höjd. De lodräta järnen #D.inre.arm i kärnans mitt går upp under bjälklagets överkantsnät, så att väggen och bjälklaget hänger ihop.

// Utförande av väggarna (utanför handlingen; R-05):
// - Elementen staplas i förband med armeringen i bindarnas hållare och riktas och stagas enligt Sundolitts anvisning:
//   stag vid alla hörn och öppningar och annars cirka var 2 m, skruv minst 140 mm i bindarna; kapade element och kanter
//   vid öppningar förstärks med plywood eller läkt.
// - Gjutning med pump med reducerat tryck, betongen stiger högst 1 m per timme; börja i ett hörn och gå runt i varv;
//   högst 2,4 m per gjutning, ingen vibrator i väggarna (stöt för hand); sättmåttet kontrolleras; inte under −5 °C.
//   Väggarnas överkant ruggas och rengörs före bjälklaget. Bjälklagets form och stämp står för sig själva och hänger
//   inte i Kub-elementen; bara bjälklaget vibreras.
// - Insida: gips 13 mm (typ A) på all cellplast, också i smygar, skruvad i bindarna; enligt TG 2216 REI 30; kärnan
//   REI 90 (SS-EN 1992-1-2 tabell 5.4: 150 ≥ 140 mm, axelavstånd 30 ≥ 25 mm); gipset får inte vara genombrutet;
//   eldosor enligt TG 2216; ingen ångspärr (halva isoleringen utanför kärnan).
// - Utsida under mark: grundmursskiva med knopparna mot väggen och avslutningslist; dränledning i jämnt fall mot
//   brunnen utan bakfall (VS-03), högsta punkt minst 200 mm under golvets överkant och under plattans cellplast, 1:200
//   där det går, längs källaren minst 1:400 (befintligt utgående rör, AR-02), minst 20 mm över rörets inmätta höjd;
//   dränerande material och fiberduk; marken faller från huset minst 1:50 över 3 m.
// - Utsida ovan mark: fasadsten enligt AR-01 över all cellplast, som TG 2216 kräver.

= Byggskedet <bygg>

// Ordningsföljd (TP-01, R-05, R-06): bottenplattan med startjärnen och uppruggad yta under väggarna; Kub-elementen med
// armering, vinkeljärn i hörnen och stag; väggarna i full höjd (M.H mm), också innerväggarna, med vinkeljärnen och
// innerväggarnas lodräta järn uppstickande; fyllning bakom V3 och V20 till M.hfm m, överst makadam, när betongen nått
// BY.regel MPa, lager högst M.lager m packade med lätt vibroplatta inom 1 m från väggen, sedan M.eps_mark mm cellplast
// för plattan på mark (M.eps_mark_grad, M.eps_mark_stark i de två fria hörnen); rören, bjälklagets form och armering och
// bjälklaget; fyllning mot övriga väggar när bjälklaget nått BY.regel MPa (stämpen får stå kvar); formen rivs enligt
// R-06. Sundolitt rekommenderar minst fyra veckors härdning och torkning innan det fylls mot väggarna (ett allmänt
// råd, som också gäller torkning före puts); TG 2216 kräver att väggar och bjälklag är gjutna och har härdat
// tillräckligt; här räknas hur mycket som räcker.

== V3 och V20 innan bjälklaget finns <v3>

Fyllningen bakom V3 och V20 bär plattan på mark på plan 1, som är en del av mellanbjälklaget. Den måste därför ligga på plats innan bjälklaget gjuts. Väggarna har då fri överkant, #M.H mm över bottenplattan. Som fri konsol skulle V3 behöva inspänning i foten, cirka 32 kNm/m, men bottenplattan och kantbalken kan inte ta den. Väggarna räknas i stället med brottlinjeteori: de bär åt två håll, är inspända i hörnen med vinkeljärnen och ledat upplagda i botten. Lasten är fyllningen till #M.hfm m med packningstryck. På fyllningen ligger dessutom cellplasten, #M.gbygg kN/m² permanent, och färsk betong med arbetslast när plattan på mark gjuts, #M.qbygg kN/m² (SS-EN 1991-1-6), som nyttig last.
- *V3* ($L$ = 4,40 m): med Sundolitts vågräta järn (Ø10 s600) blir $lambda$ = #BY.lam3_std. Med #BY.hor3 i båda ytorna i hela höjden ($m_h$ = #BY.mh3 kNm/m i fält och #BY.mhn3 kNm/m vid hörnen, $m_v$ = #BY.mv3 kNm/m) blir $lambda$ = #BY.lam3, och vid återfyllningen (#BY.regel MPa) #BY.lam3_r.
- *V20* ($L$ = 1,66 m) klarar sig med Sundolitts armering, $lambda$ = #BY.lam20.
- *Hörnen:* vinkeljärnen Ø10 (750 + 750) i V3:s hörn får spänningen $f_"yd" slash lambda$ = #BY.sig MPa. Med sämre vidhäftning ($eta_1$ = 0,7) och alla järn skarvade i samma snitt ($alpha_6$ = 1,5) behövs förankringslängden #BY.lb mm mot #BY.l0 mm.
- *Tvärkraft:* #BY.V3 kN/m mot $V_"Rd,c"$ = #BY.VRd3 kN/m.

== Hållfasthet vid återfyllning <hardning>

Det fylls mot en vägg först när betongen har nått $f_"ck" (t)$ ≥ #BY.regel MPa, #BY.andel av $f_"ck"$ (provkuber ungefär 20 % högre). Det styrs av vinkeljärnen i V3:s hörn, som håller V3 innan bjälklaget finns och kräver #BY.fckA MPa (@v3). Övriga väggar fylls när bjälklaget har nått samma hållfasthet; där räcker #BY.fckB MPa. Hur många dygn det tar beror på dygnets medeltemperatur och cementet:

#block(breakable: false, tab(
  columns: (auto, auto, auto, auto, auto),
  align: (left, right, right, right, right),
  table.header([Dygnsmedeltemperatur], [Fyll mot väggen, klass N], [Fyll, klass R], [Frostfri, klass N], [Frostfri, klass R]),
  ..BY.dygn.map(r => ([#r.T °C], [#r.N dygn], [#r.R dygn], [#r.fN], [#r.fR])).flatten(),
))
Dygn efter gjutningen, minst 3. Frostfri: betongen ska skyddas mot frost tills den har nått 5 MPa. Kärnan är isolerad av cellplasten, så luftens temperatur ligger på säker sida. Hållfastheten följs med temperaturgivare i väggen och bjälklaget eller med provkuber som härdar bredvid väggen. Med cement i klass N vid 10 °C fylls alltså V3 och V20 tidigast #BY.d10N dygn efter gjutningen av väggarna och övriga väggar #BY.d10N dygn efter bjälklaget.
// Hållfastheten efter t dygn (SS-EN 1992-1-1 3.1.2): f_cm(t) = beta_cc(t) f_cm, beta_cc(t) = exp(s(1 − sqrt(28/t))),
// f_ck(t) = f_cm(t) − 8 MPa, f_ctm(t) = beta_cc(t) f_ctm. Mognadsåldern (B.10) t_T = Σ exp(−(4000/(273 + T) − 13,65)) Δt.
// Kravet nås vid mognadsåldern BY.teqN dygn med klass N (s = 0,25) och BY.teqR dygn med klass R (s = 0,20);
// f_cm(t) ≥ BY.fcm MPa. V3 och V20: lambda och tvärkraft räcker efter tre dygn, vinkeljärnens förankring i hörnen styr.
// Övriga väggar (mest belastad BY.vaggB): böjning, tvärkraft och fogen räcker efter tre dygn; skarven mellan
// vinkeljärnen och de lodräta järnen (BY.sigB MPa) kräver BY.fckB MPa, räknat på säker sida med bjälklagets ålder också
// för väggarna, som är äldre. Bjälklagets ovansida täcks med isolermattor när det är kallt. Vid 20 °C är tiderna
// BY.d20N dygn och vid 5 °C BY.d5N dygn. Är betongleverantörens cement i klass R gäller den kolumnen.

#figure(placement: auto,
  image("../fig_hardning.svg", width: 88%),
  caption: [$f_"ck" (t)$ för C30/37 mot dygn efter gjutning vid konstant medeltemperatur, med cement i klass N (heldragen) och R (streckad). Kravet för återfyllning och gränsen innan betongen får frysa.],
) <fig-hardning>

= Bottenplatta <botten>

== Uppbyggnad

- *Underlag:* makadam på sprängt berg, avjämnat och packat.
- *Under plattan:* cellplast #U.t_eps mm i två skikt: #U.t_fot mm #M.eps_undre i hela källaren och #U.ovre mm #M.eps_ovre under plattan mellan balkarna och plintarna, med åldringsbeständig plastfolie mellan skikten mot radon. I hörnet där balkarna under V4–V6 och V15 möts är det undre skiktet #M.eps_stark.
- *Längs ytterkanten:* #U.element med ytterkanten i väggens ytterliv. Kantbalken, 450 × #U.h_balk mm, står på elementets fot och väggens kärna på kantbalkens yttersta 150 mm.
- *Under innerväggarna* V4–V6, V15 och V19: balkar 450 mm breda med samma höjd.
- *Under rören:* kvadratiska plintar, sida #D.plint_bredd mm, valda så att rören och väggarna sätter sig ungefär lika mycket. Röret står på en ingjuten fotplåt.
- *Platta:* 100 mm C30/37 med Ø6 s150 i över- och underkant.

Utförandet står på R-04 (sektionerna A–C och detalj D) och R-05 (sektion A och detalj C–D).
// Det undre skiktet (lika tjockt som L-elementens fot) ligger helt i hela källaren, också under balkarna och plintarna,
// så att inget skärs ur det; S300 i hörnet inom M.zon × M.zon m, två skivor 600 × 1 200 (figuren med bottenplattan). Plastfolien ligger i
// ett plan över hela ytan, U.folie mm under överkant: mellan det undre skiktet och de övre (Plattor.pdf), under balkarna
// och plintarna och ut över L-elementens fot, med minst 200 mm tejpade överlapp (R-04). Bottenplattan är U.H mm hög.
// L-elementet: ryggen U.l_ben mm, avfasad 45° i ovankant, U.fas mm bred upptill; betongen börjar innanför ryggen och
// fyller fasen; väggens yttre cellplast står på ryggen och fasen; foten U.t_fot mm S300 går U.omlott mm förbi
// kantbalken, och plattans övre cellplast läggs in över den och fästs med plastspik. Modellen räknar med kantbalkens
// bredd 450 mm på S300 och plattans cellplast innanför. Under innerväggarna ligger balkarna på det undre skiktet.
// Plintarna: trycket på cellplasten under dem blir ungefär lika stort som under väggarna. Fotplåt 200 × 200 × 15 S355
// med fyra svetsbultar Ø13, L = 75 mm, ingjutna i plintens överkant; vid P7 två rör på en gemensam fotplåt
// 280 × 200 × 15 (K-05); röret bär bara tryck, och bultarna håller det på plats. Golvvärmeslangarna fästs i
// underkantsnätet. Detaljsektionen vid kantbalken och den lokala armeringen står på R-04 och R-05.

== Beräkningsmodell

- *Bottenplattan:* plattelement med verklig tjocklek. Plattan står på en bädd $k = E slash t$, med $E_k$ eller $0,4 E_k$ och tjocklek och kvalitet per element.
// Plattelementen är DKT; 100 mm i fält och U.h_balk mm i balkar och plintar. Under balkar och plintar det undre
// skiktet, under plattan de två skikten i serie. Trycket mot cellplasten är elementets bädd gånger sättningen och
// kontrolleras per kvalitet.
- *Mellanbjälklaget:* K-05:s nät och laster. Plattan på mark (plan 1) ligger på #M.eps_mark mm #M.eps_mark_grad, och #M.eps_mark_stark inom #M.zon m från de två fria hörnen.
- *Väggarna:* kärnan som fjäder $E t slash h$ med $t$ = 150 mm längs K-05:s upplagslinjer i kärnans mitt.
- *Rören:* fjädrar $E A slash L$ mellan plåtarna i de två plattorna.
- *Styvheter, två omgångar:*
  - kort, för kortvariga laster som snö och nyttig last: $E_k$ för cellplasten och $E_"cm"$ för betongen;
  - lång, för permanent och kvasipermanent last med krypning: $0,4 E_k$ för cellplasten, $E_"cm" slash (1 + 2,8)$ för plattorna, $E_"cm" slash (1 + #M.kryp)$ = #M.Ev_l MPa för kärnan, och kärnans krympning, #M.sv_mm mm över väggens höjd.
- *Laster:* lastfall och kombinationer som i K-05. Resultaten är det ogynnsammaste av omgångarna.
// Väggarnas egentyngd M.gkub kN/m² (kärna, cellplast och gips); på ytterväggarna fasadsten M.gsten kN/m² från 50 mm
// under mark till bjälklagets överkant (AR-01); bottenplattans egentyngd ingår.

== Cellplast och sättningar <cellplast>

#figure(placement: auto,
  image("../fig_tryck.svg", width: 100%),
  caption: [Största tryck mot cellplasten i brottgränstillstånd (omhyllande av omgångarna) och sättning av bottenplattan för kvasipermanent last, långtid. Tunna linjer: balkar och plintar.],
) <fig-tryck>

#block(breakable: false, tab(
  columns: (1fr, auto, auto),
  align: (left, right, right),
  table.header([Tryck (kPa)], [Värde], [Gräns]),
  [#M.eps_stark under kantbalken och i hörnet under innerväggarnas balkar, brottgräns (medel inom $r$ = 150 mm vid toppen)], [#P3.eps_b.uls (#P3.eps_b.medel)], [#P3.eps_b.fdM],
  [#M.eps_stark, bara permanent last], [#P3.eps_b.perm], [#P3.eps_b.fdP],
  [#M.eps_stark, kvasipermanent långtid], [#P3.eps_b.qp], [#P3.eps_b.kryp],
  [#M.eps_undre under innerväggarnas balkar och plintarna, brottgräns], [#P3.eps_u.uls], [#P3.eps_u.fdM],
  [#M.eps_undre, bara permanent last], [#P3.eps_u.perm], [#P3.eps_u.fdP],
  [#M.eps_undre, kvasipermanent långtid], [#P3.eps_u.qp], [#P3.eps_u.kryp],
  [#M.eps_ovre, det övre skiktet under plattan, brottgräns], [#P3.eps_f.uls], [#P3.eps_f.fdM],
  [#M.eps_ovre, det övre skiktet under plattan, kvasipermanent långtid], [#P3.eps_f.qp], [#P3.eps_f.kryp],
  [Sättning av bottenplattan, långtid (mm)], [#P3.w.min–#P3.w.max], [],
))
Väggarna sätter sig långtid #P3.w.vagg mm och rören #P3.w.ror mm, alltså väggarna cirka #P3.w.skillnad mm mer; effekten ingår i @samverkan. *Plattan på mark* på plan 1 (K-05, #M.eps_mark mm cellplast) ligger på #M.eps_mark_grad och, under hörnstolparna LA9 och LA10, på #M.eps_mark_stark inom #M.zon m från de två fria hörnen; trycket är högst #P3.mark.s.u_uls i hörnen och #P3.mark.f.u_uls utanför dem (långtid #P3.mark.s.u_qp och #P3.mark.f.u_qp). #if not P3.mark.ok [*Cellplasten räcker inte.*]
// Betongväggarna med fasadsten väger cirka 8–11 kN/m; kärnan står på kantbalkens yttersta 150 mm, så trycket under
// kantbalken blir störst vid dess ytterkant och vid de yttre hörnen (hörnstolparna på plan 1 och LD4_2); M.eps_undre
// räcker inte där, så kantbalken står på L-elementens fot, M.eps_stark. Under innerväggarnas balkar är trycket störst i
// hörnet där V4–V6 möter V15 (M.eps_stark inom M.zon × M.zon m). Under plattan bär de två skikten i serie. Kärnans
// krympning ensam ger högst P3.svinn kNm/m i mellanbjälklaget. Plattan på mark: största tryck P3.mark.s.uls kPa ytterst
// i hörnet, en lokal topp; medel inom r = 150 mm P3.mark.s.medel mot f_d P3.mark.s.fdM kPa; långtid P3.mark.s.qp mot
// P3.mark.s.kryp kPa; utanför hörnen P3.mark.f.medel mot P3.mark.f.fdM kPa och långtid P3.mark.f.qp mot
// P3.mark.f.kryp kPa; tjockleken bestäms av värmeisoleringen. Plattan på marks fria kanter: L-elementen
// (M.eps_mark_stark, höjd M.l_mark) med ytterkanten i väggens ytterliv; ryggen urtagen i plattans tjocklek utom de
// yttersta 30 mm (kantisoleringen), så att ytterväggarnas syll står på betongen (AR-02, R-06).

== Platta, balkar och plintar

#figure(placement: auto,
  image("../fig_bottenplatta.svg", width: 88%),
  caption: [Bottenplattan: kantbalkar och balkar under innerväggarna, plintar under rören med sida i mm, L-elementens ytterkant (streckad) och diagonaljärn vid inåtgående hörn.],
) <fig-platta>

- *Platta 100 mm:* utanför balkar och plintar högst #P3.falt.utn av Ø6 s150.
- *Kantbalkar:* #P3.kant.uk_txt i underkant och #P3.kant.ok_txt i överkant, böjning #P3.kant.utnM, tvärkraft #P3.kant.utnV, utan tvärkraftsarmering.
- *Balkar under innerväggarna:* samma armering, böjning #P3.inre.utnM, tvärkraft #P3.inre.utnV.
- *Plintar:* Ø8 s150 i underkant; genomstansning högst #P3.plint.max och böjning högst #P3.plint.boj.
- *Hörn:* 2 Ø10, L = 1,2 m, i överkant diagonalt vid plattans inåtgående hörn.
- *Sprickor:* plattan behöver inga fogar, men golvbeläggning och tätskikt ska tåla krympsprickor.
// Plattan: moment minst d = P3.falt.d mm från balkar och plintar P3.falt.mu kNm/m i underkant och P3.falt.mo i
// överkant (M_Rd P3.falt.MRu / P3.falt.MRo); toppen vid den tjocka delens kant (P3.falt.topp kNm/m, inåtgående hörn) är en
// singularitet i FE-lösningen som avtar inom några centimeter; nätet går in i balkarna. Kantbalkarna: balkmoment
// (plattans moment integrerat över 450 mm) högst P3.kant.Ms kNm i underkant och P3.kant.Mh i överkant, M_Rd P3.kant.MRd
// / P3.kant.MRo kNm; tvärkraft P3.kant.V kN; U-byglar Ø6 s600 håller längsjärnen (balken är en förtjockning av en platta
// på bädd, minimiarmering för byglar behövs inte, 6.2.1(4)); startjärnen bockas in i kantbalken med foten M.start_fot mm,
// på byglarna, så att M.start_ned mm ligger i balken; under innerväggarna läggs foten längs balken. Plintarna: lastytan
// är fotplåtens effektiva yta P3.plint.beff × P3.plint.beff mm (SS-EN 1993-1-8 6.2.5, f_jd = 2 f_cd); genomstansning
// med hela rörlasten utan avdrag för cellplastens tryck innanför snittet, i plinten enligt 6.4.4 (snitt 0,5d–2d inom
// plinten, d = P3.plint.d mm) högst P3.plint.stans och i den tunna plattan 2d från plintens kant (d = P3.plint.dt mm)
// högst P3.plint.ute; böjning med jämnt tryck under plinten och konsol från lastytans kant. Krympningen hålls av
// cellplasten bara med friktion.

#block(breakable: false, liten(
  columns: (auto, auto, auto, auto, auto, auto, auto),
  align: (left, right, right, right, right, right, right),
  table.header([Rör], [Plint (mm)], [$N_"Ed"$ (kN)], [Tryck $N slash b^2$ (kPa)], [Stansning i plinten], [i plattan], [Böjning]),
  ..D.plintar.map(r => ([#r.namn], [#r.b], [#r.N], [#r.p], [#r.stans], [#r.ute], [#r.boj])).flatten(),
))

== Mellanbjälklaget och rören i samverkan <samverkan>

Med väggarna och rören som fjädrar på en bottenplatta som sätter sig blir K-05:s stödmoment vid väggändarna mindre, eftersom de är toppar från stela upplagslinjer. Lasterna fördelas också om något mellan rör och väggar.
- *Böjning:* moment utjämnat över 250 mm mot K-05:s armering med tilläggsjärn ger #P3.topp.ok i överkant och #P3.topp.uk i underkant. Samma mått med K-05:s egen omhyllning ger #P3.topp.ok5 och #P3.topp.uk5. K-05:s armering räcker alltså även med sättningar och kärnans krympning.
- *Rörlaster:* de blir högst #D.ror.max_kvot större än i K-05 (#D.ror.namn), för de lätt belastade rören #D.ror.okade (kN, samverkan / K-05). Med lasten här blir genomstansningen i K-05 som mest #D.ror.utn (#D.ror.utn_namn) och med armeringen 10 mm för lågt #if D.ror.ok [#D.ror.lag] else [#text(fill: rgb("#b5463a"), weight: "bold")[#D.ror.lag]] (#D.ror.lag_namn).
// K-05:s krav: 5 % marginal och under 100 % med armeringen 10 mm för lågt. Uppfyllt med lasterna här: D.ror.ok; vid
// P4 är det inte uppfyllt, tilläggsjärnen i överkant vid röret ska ökas (#118).
- *Väggarna:* lasten fördelas om mellan väggarna. Väggar som får mer last än med K-05:s stela upplagslinjer: #D.vagglast.storre. Kontrollen i @vert använder det största av de två.

== Glidning

Fasaden med öppningarna har bara #D.fasad.h m fyllning, så jordtrycket på huset är ojämnt och vill skjuta huset i sidled på grunden. Friktionen under bottenplattan håller emot. Karakteristiskt blir det netto #D.glid.Fy kN nedåt och #D.glid.Fx kN åt höger i @fig-kallare[figur]. Dimensionerande är det #D.glid.Fd kN mot friktionen $mu G$ = #D.glid.my × #D.glid.G = #D.glid.Rd kN i det svagaste skiktet (plastfolien mellan cellplastskikten), alltså #D.glid.utn. Räknas också packningstrycket blir det #D.glid.Fdk kN, #D.glid.utnk.
// Kraften förs genom mellanbjälklaget och bottenplattan som skivor; TG 2216 kräver att jordtrycket tas med i husets
// stabilitet när väggarna hålls av bjälklaget. Tjäle: grundläggning på dränerad makadam på berg och uppvärmd källare,
// ingen markisolering behövs, inte heller vid fasaden med öppningarna. Fukt: dränering och fuktskydd (R-05); den
// åldringsbeständiga plastfolien under plattan ligger kvar som i Plattor.pdf och minskar också risken för radon.

// Utförande och kontroll (utanför handlingen; R-04, R-05, TP-01): spräng och avjämna berget och lägg makadam; lägg
// dränledningen runt huset innan cellplasten läggs. L-element (höjd U.H) med fot av S300 och ytterkanten i väggarnas
// ytterliv; det undre skiktet U.t_fot mm M.eps_undre i hela ytan innanför foten, utan urtag; i hörnet där balkarna under
// V4–V6 och V15 möts två skivor M.eps_stark (R-04); plastfolie över hela ytan ovanpå det undre skiktet och ut över
// L-elementens fot, minst 200 mm tejpade överlapp; det övre skiktet U.ovre mm M.eps_ovre under plattan, U.omlott mm in
// över foten, med urtag för balkarna och plintarna. Armera: nät Ø6 s150 i båda lagren, kantbalkar och balkar med
// U-byglar Ø6 s600, plintar Ø8 s150 i underkant, diagonaljärn och startjärn A.start; fotplåtarna fixeras i läge och
// höjd; golvvärmeslangarna läggs. Bottenplattan med balkar och plintar i en gjutning, fotplåtarna kant i kant med
// plintarnas överkant, ytan ruggas under väggarna. Väggarna och bjälklaget byggs och gjuts i ordning (TP-01), och det
// fylls mot väggarna först vid BY.regel MPa. Kontroll före gjutning: armeringens läge och täckskikt, plintarnas läge och
// storlek, startjärnen; före väggarnas gjutning de lodräta järnen, V3:s vågräta järn (BY.hor3), vinkeljärnen och
// stagningen; under gjutningen sättmått och stighastighet; före återfyllning betongens hållfasthet och vibroplattans vikt.

#v(6pt)
#counter(heading).update(0)
#set heading(numbering: "A.1")
#show heading.where(level: 1): it => {
  v(5pt)
  block(below: 5pt, text(size: 11pt, weight: "bold")[Bilaga #counter(heading).display() #h(4pt) #it.body])
}

= Kontroll av beräkningarna

Brottlinjeberäkningen ger de kända lösningarna: en fritt upplagd kvadratisk platta med lika moment ger $lambda q L^2 slash m$ = #D.valid.l1 (exakt 24), en rektangel 2 : 1 #D.valid.l2 (Johansen #D.valid.l2x) och en vågrät strimla inspänd i båda ändar #D.valid.l3 gånger den exakta lösningen. Strimlan ger för jämnt tryck 10 kPa $q L^2 slash 8$ = #D.valid.Ms kNm/m, och hållfasthetstillväxten ger $f_"ck" (7)$ = #D.valid.f7 MPa för cement i klass N. Sättningen under balkarna blir för hand #D.valid.w_hand mm och i FE-modellen högst #D.valid.w_fe mm. I den samverkande modellen är summan av lasten lika med reaktionen från cellplasten (#D.jamvikt.map(r => [#r.namn #r.last = #r.R kN]).join(", ")).#if D.nat != none [ Ett tätare nät (#D.nat.ne2 mot #D.nat.ne1 element i bottenplattan) ändrar största cellplasttryck från #D.nat.p1 till #D.nat.p2 kPa och rörlasterna högst #D.nat.dr %.] Mellanbjälklagets nät, laster och lastmönster hämtas direkt från K-05:s program, så nätet är detsamma nod för nod.
// beta_cc(7) = D.valid.b7; mognadsfaktorn vid 10 °C D.valid.m10 (ett dygn vid 10 °C motsvarar D.valid.m10 dygn vid
// 20 °C). Sättningen w = sigma t/E = D.valid.sig kPa × 100 mm / D.valid.Ed kPa. Nätet: grundnät 140 mm i stället för
// 200 mm; sättningen D.nat.w1 → D.nat.w2 mm.
