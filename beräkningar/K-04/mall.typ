#let r = json("resultat.json")
#let p = r.projekt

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
#set heading(numbering: "1.1", supplement: [avsnitt])
#show heading.where(level: 1): it => {
  v(4pt)
  block(below: 5pt, text(size: 11pt, weight: "bold")[#counter(heading).display() #h(4pt) #it.body])
}
#show heading.where(level: 2): it => block(above: 8pt, below: 4pt, text(size: 10pt, weight: "bold")[#counter(heading).display() #h(3pt) #it.body])
#set table(stroke: (x, y) => (top: if y == 0 { 0.6pt } else { 0.3pt + luma(170) }, bottom: 0.6pt), inset: (x: 4pt, y: 2.4pt))
#show table.cell.where(y: 0): set text(weight: "bold")
#show table: it => pad(top: 3pt, bottom: 3pt, it)
#show figure.caption: set text(size: 8.5pt)
#set figure(gap: 4pt)
#let liten(body) = text(size: 8.5pt, body)
#let rod = rgb("#b5463a")
#let eta(u, ok) = if ok { u } else { text(fill: rod, weight: "bold", u) }

#table(
  columns: (auto, 1fr, auto, auto),
  stroke: 0.4pt,
  inset: 4pt,
  [*Projekt*], p.namn, [*Dokument*], [#p.dokument, rev #p.revision],
  [*Objekt*], p.objekt, [*Datum*], p.datum,
  [*Innehåll*], [Konstruktionsberäkning, balkmodell av trästommen], [*Upprättad*], p.upprattad,
  ..if p.granskad != "" { ([], [], [*Granskad*], p.granskad) },
)

= Syfte och resultat

Handlingen visar hur lasterna går genom trästommen ovanför bjälklaget, från taket och väggarna ned till bjälklaget. Hela stommen räknas i en balkmodell (FEM): reglar, syllar, hammarband, överstycken, stolpar, takbalkar, takstolar, nock- och dalbalkar och stålband. De horisontella lasterna tas av infällda stålband i kryss i väggarna och i en del av takfallens fält och av skivorna där de räknas som skjuvskivor. Varje grupp av likadana delar kontrolleras i alla lastkombinationer, och tabellen visar det högsta utnyttjandet i gruppen. Nock- och dalbalkarna kontrolleras i K-01, takets anslutningar (hak, säten, takstolarnas spikplåtar) i K-03 och bjälklaget i K-05.
// Skjuvskivorna (avsnitt Skivverkan): utegipsen, OSB:n direkt på reglarna i de bärande innerväggarna och i gaveln 1SV och
// råsponten i takfallen. Antalet kombinationer: r.last.antal_komb.

#table(
  columns: (1.6fr, 1.25fr, auto, 1.3fr),
  align: (left, left, right, left),
  [Grupp], [Styrande kontroll], [Utnyttjande], [Del, kombination],
  ..r.sammanf.map(s => ([#s.grupp], [#s.kontroll], [#eta(s.eta, s.ok)], liten[#s.del, #s.komb])).flatten(),
  [Takbalkarnas nedböjning], [$w_"fin" <= L slash 300$], [#eta(r.bruks.tak.eta, r.bruks.tak.ok)], liten[#r.bruks.tak.del],
  [Väggarnas överkant i vind], [$u <= H slash 300$], [#eta(r.bruks.drift.eta, r.bruks.drift.ok)], liten[#r.bruks.drift.del, #r.bruks.drift.komb],
  ..r.forankring.sammanf.map(s => ([#s.grupp], [#s.kontroll], [#eta(s.eta, s.ok)], liten[#s.del])).flatten(),
  ..r.forband.sammanf.map(s => ([#s.grupp], [#s.kontroll], [#eta(s.eta, s.ok)], liten[#s.del])).flatten(),
)

#if r.alla_ok [Alla delar och stålbanden klarar lasterna.] else [*Rött: delar som inte klarar lasterna* med stommen som den är i modellen.#if r.sektioner.len() > 0 [ Snitt genom dem finns i @snitt.]]

= Bärverket och balkmodellen <modell>

#figure(image("fig_modell.svg", width: 100%), caption: [Balkmodellen: #r.modell.element balkelement mellan #r.modell.noder knutpunkter, #r.modell.band_vagg stålband i väggarna och #r.modell.band_tak i takfallen (blå), upplagen på bjälklaget (svarta).])

*Modellen.* Balkmodellen är det bärande systemet ritat på systemlinjer. Delar som ligger an mot varandra längs en sträcka, sida vid sida eller ovanpå varandra, får den största delens systemlinje och verkar tillsammans utan samverkan. Delar förbinds där deras systemlinjer möts: knutpunkten ligger på den viktigaste delen som går igenom den, och en del som slutar där förlängs längs sin axel till knutpunkten och har en led (fria böjrotationer). Varje del är rak mellan sina yttersta knutpunkter. Nock- och dalbalkarna är limträ med stålplåtarna i full samverkan där plåtarna finns, stålbanden dragstänger som bara tar drag. Syllarna och stolparnas fötter står fast på bjälklaget; reaktionerna är lasterna till bjälklaget och förankringen.

*Takstolarna och gavlarna.* Takstolarnas ståndare och spikreglar ingår inte, så takstolen bär som en triangel av diagonaler och underram. Vinden mot gaveln vill böja ut gavelns överkant och takstolens överram. Gavelns och takets skivor håller dem raka och för kraften till gavelns hörn och till takstolens fot och topp, som mest #r.gavel.max kN i en knutpunkt (#r.gavel.gavel). Modellen förutsätter det.

#table(
  columns: (1.6fr, 1.4fr, auto),
  align: (left, left, left),
  [Grupp], [Tvärsnitt (mm)], [Material],
  ..r.modell.grupper.map(g => ([#g.namn], [#g.dim], [#g.mat])).flatten(),
)

*Förutsättningar.* Läkt och skivor hindrar knäckning i väggens plan. Fristående stolpar av flera reglar är ihopskruvade och verkar som ett tvärsnitt. Klimatklass 1, säkerhetsklass 2 ($gamma_d$ = #r.kombination.gamma_d).

= Laster

Lasterna läggs på stommens ytor och förs till de bärande delarna.
// Taket i rutor om 100 × 100 mm till den närmaste takbalken, takstolens ytterbalk eller nock- och dalbalken, väggarna till den
// närmaste delen i väggen, och den nedre delen av dörrar och glaspartier direkt till bjälklaget.

- *Egentyngd* G: delarna med #r.last.rho kg/m³, taket #r.last.g_tak kN/m² takyta, ytterväggarna #r.last.vagg_ytter och innerväggarna #r.last.vagg_inner kN/m² vägg.
- *Snö* (F-01, $s_k$ = #r.last.sk kN/m²): S1 med $mu$ = #r.last.mu_dal på takfallen mot dalarna och #r.last.mu_takfot mot takfoten.
- *Vind* (F-01, $q_p$ = #r.last.qp kN/m², $h$ = #r.last.h m): formfaktorerna efter SS-EN 1991-1-4, väggarna för hela huset (7.2.2) och taken för varje huskropp som sadeltak (7.2.5). Med vinden vinkelrätt mot nockarna (x) är taken ett tak med flera skepp (7.2.7, figur 7.10 c): zonerna F, G och J bara på den första kroppen i vindens väg, och formfaktorn gånger 0,6 på läfallen bakom den första kroppen och på lovartsfallen bakom den andra, där kropparna står bakom varandra. Sadeltakets formfaktorer används också bakom dalarna (större vågrät kraft än det tråggformade takets). Vinden verkar på ytterväggarna och taken, inte på innerväggarna.

*Kombinationer.* #r.last.antal_komb i brottgränstillståndet: 6.10a och 6.10b med $gamma_d$, snö och vind som huvudlast med den andra som samverkande ($psi_0$ = #r.kombination.psi0_sno respektive #r.kombination.psi0_vind) och vind med gynnsam egentyngd (lyft, förankring); #r.last.antal_bruks i bruksgränstillståndet. $k_"mod"$ = #r.kmod.G (egentyngd), #r.kmod.S (med snö) och #r.kmod.W (med vind).

= Lastvägar

== Vertikala laster till bjälklaget

Stolparna och takstolarna, bjälklaget under dem och plintarna är dimensionerade med handräkningarna i K-03 och K-05. Här jämförs de med balkmodellens krafter. #if r.kvot_over.len() == 0 [Balkmodellen ger högst #r.kvot_max av K-05:s last i stolparna (kolumnen _Kvot_), så handräkningarna ligger på säker sida och deras laster används.] else [Balkmodellen ger mer än K-05:s last i #r.kvot_over.join(", ", last: " och ") (rött); K-05 räknas om med dem.] Väggar som står under nock- och dalbalkarna bär en del av balkarnas last, som handräkningarna lägger på stolparna och takstolarna. För takstolarna räknar K-03 dragbandet och fotens förband för det största av handräkningen och balkmodellen. Kolumnen _Max_ är det största $N_"Ed"$ i alla kombinationer, också med vind som huvudlast.
// Kolumnerna: karakteristiska G och S1 i balkmodellen, dimensionerande N_Ed med snö som huvudlast mot K-05:s last, och det
// största N_Ed i alla kombinationer (Max; med vind som huvudlast får stolparna i stålbandens fält bandens vertikala kraft).
// Rött: stolpar där balkmodellen ger mer än K-05 (beräkningen stoppar då) och takstolar där den ger mer än K-03.

#grid(columns: (1.35fr, 1fr), gutter: 10pt,
  table(
    columns: (auto, auto, auto, auto, auto, auto, auto),
    align: (left, right, right, right, right, right, right),
    [Stolpe], [G], [S1], [$N_"Ed"$], [K-05], [Kvot], [Max],
    ..r.stolpar.map(s => ([#s.namn], [#s.G], [#s.S], [#s.Ned], [#s.K05], [#if s.over { text(fill: rod, weight: "bold", s.kvot) } else { s.kvot }], [#if s.over_max { text(fill: rod, weight: "bold", s.Nmax) } else { s.Nmax }])).flatten(),
  ),
  [
    #table(
      columns: (auto, auto, auto, auto, auto),
      align: (left, right, right, right, right),
      table.header([Takstol], [$N_"d"$], [K-03], [$H_"d"$], [K-03]),
      ..r.takstolar.map(t => ([#t.namn], [#if t.N_over { text(fill: rod, weight: "bold", t.N) } else { t.N }], [#t.N03], [#if t.H_over { text(fill: rod, weight: "bold", t.H) } else { t.H }], [#t.H03])).flatten(),
    )
    #liten[Takstolarna: tryckkraften i diagonalen och dragkraften i underramen (kN, snö som huvudlast) i balkmodellen och i K-03, där takstolen ensam bär nockbalkens stöd och takremsan till fötterna; K-03 räknar dragbandet och fotens förband för det största av de två. Krafterna i stolparna i kN.]
  ],
)

== Horisontella laster till bjälklaget

#figure(image("fig_plan.svg", width: 100%), caption: [Väggarna i plan: väggfälten med stålband i kryss (tjocka linjer längs väggen), banden i takfallen (tunna) och nock- och dalbalkarna.])

Väggarnas andel av vindlasten (karakteristisk, summan av upplagens horisontella reaktioner per vägg):

#grid(columns: (1fr, 1fr), gutter: 8pt,
  ..r.riktningar.map(v => table(
    columns: (auto, auto, auto),
    align: (left, right, right),
    [Vind #v.riktning, #v.tot kN], [kN], [Andel],
    ..v.vaggar.map(w => ([#w.vagg], [#w.kN], [#w.andel])).flatten(),
  )),
)

= Skivverkan <skivor>

Skivorna räknas som skjuvskivor i balkmodellen: varje regelfack eller fack mellan takbalkar som skivan täcker är en skiva med hörnen i facket knutpunkter, med styvhet för skjuvvinkeln och en bärförmåga, elastisk–idealplastisk (skivan tar som mest bärförmågan, sedan tar banden och de andra skivorna resten). Antal skivor: #r.skivor.antal.utegips utegips, #r.skivor.antal.osb OSB och #r.skivor.antal.raspont råspont.

- *Utegipsen* på ytterväggarnas utsida, i facken utan öppning: skruv c/c #r.skivor.ug.s mm längs kanterna, $F_k$ = #r.skivor.ug.F_k N per skruv, styvhet #r.skivor.ug.K N/mm per meter vägg.
- *OSB direkt på reglarna* (#r.skivor.osb.produkt, spik c/c #r.skivor.osb.s mm längs kanterna och #r.skivor.osb.s_mitt mm längs mellanreglarna): i de bärande innerväggarna på båda sidor och på insidan av gaveln 1SV, som har reglar 45×145 och OSB:n och gipsen direkt på reglarna utan installationsskikt. OSB:n går i gavelns hörn fram till långsidans stomme, på hörnstolpens inre regel. $F_k$ = #r.skivor.osb.F_k N per spik (SS-EN 1995-1-1 8.2.2), $K_"ser"$ = #r.skivor.osb.K_ser N/mm, styvhet #r.skivor.osb.K N/mm per meter vägg. De andra ytterväggarnas invändiga skivor sitter på installationsskiktet och räknas inte.
- Facken bildar segment mellan öppningarna; ett segment kortare än $h slash 4$ räknas inte och ett kortare än $h slash 2$ har faktorn $c = l slash (h slash 2)$ (9.2.4.2). I 1SV, med utegips utanför och OSB innanför, räknas #r.skivor.andel av den svagare sidans bärförmåga (utegipsen; förbanden har olika förskjutningsmodul, 9.2.4.2 (5)).

== Råsponten i takfallen

*Utförande.* Råspont 20×95 på ströläkt 34×45, ströläkten fäst i varje takbalk. Råsponten ligger på ströläkten längs takbalkarna (på hårdboarden) och spikas i den, så att kraften går från brädan via spikparet till ströläkten och takbalken.
// #r.raspont.produkt: spikparet i brädans täckande bredd w = 85 mm med avståndet a = 45 mm (20 mm från kanterna, minst
// 7d för spik som belastas mot kanten, SS-EN 1995-1-1 8.3.1.2 tabell 8.2). Brädorna skarvas på ströläkt, med skarvarna
// förskjutna.

*Modell.* Brädorna går vinkelrätt mot takbalkarna, så skivverkan uppstår bara genom att varje bräda vrids mot takbalkarna och spikparet tar ett moment. Not och spont och friktionen mellan brädorna räknas inte, och inte heller fasthållningen från takplåten.
// Stela brädor (Brignola, Pampanin och Podestà 2009, NZSEE Bulletin 42(3), ekv. 3, och NZSEE:s riktlinjer). Spiken
// d 2,8 i brädan 20 mot ströläkten 34: F_v,Rk 541 N (8.6, utan linverkan), K_ser 654 och K_u 436 N/mm (tabell 7.1).
// Spikparets vridstyvhet k_r = K_u a²/2 = 441 Nm/rad och bärförmåga M_R = F a. Ett fack b × L mellan takbalkarna har
// L/w spikpar: skjuvstyvheten G t = k_r/(b w) = 8,7 N/mm och bärförmågan q = F a/(b w) = 0,48 kN/m karakteristiskt
// (0,33 kN/m dimensionerande med vind) vid b = 600 mm. Takbalkarnas noder vid upplaget (hammarbandet, dalbalken eller
// takstolens fot) och i nocken är fackets hörn; facken över takfönstren ingår inte. Värdena: r.raspont.
// Lim mellan brädorna och ströläkten räknas inte: platslimmade förband har inga dimensioneringsvärden och kan inte
// kontrolleras, och banden tar lasten ändå.

*Slutsats.* Råsponten är mycket vekare än stålbanden och tar nästan ingenting av vindlasten, som mest #r.raspont.V_max kN i ett takfall. Den ingår i balkmodellen, men stålbanden bestämmer lastfördelningen. Takfallens skjuvstyvhet $G t$ i planet (N/mm): banden (kryssen i fälten, en diagonal verksam, $E A (b h)^2 slash L^3$ per fält utan förskjutning i bandens ändar, som i balkmodellen; med spikarnas förskjutning blir banden vekare) mot råsponten och mot FEMA 356, som anger 0,35 kN/mm för enkel rak brädbeklädnad ur prov (med friktion och spikarnas fasthållning):

#table(
  columns: (auto, auto, auto, auto, auto, auto, auto),
  align: (left, right, right, right, right, right, right),
  [Takfall], [Fack], [Banden], [Råsponten], [Andel], [FEMA 356], [Andel],
  ..r.raspont.tak.map(t => ([#t.takfall], [#t.fack], [#t.Gt_band], [#t.Gt_rasp], [#t.kvot], [#t.Gt_fema], [#t.kvot_fema])).flatten(),
)

Känsligheten är prövad: utan råsponten och med FEMA 356:s större styvhet ändras väggarnas reaktioner högst #r.raspont.dR kN och utnyttjandena högst #r.raspont.deta #if r.raspont.deta == "1" [procentenhet] else [procentenheter], så råspontens styvhet påverkar inte lastfördelningen.
// Känslighetstabellen per vägg (utan råsponten, räknad, FEMA 356 med bärförmågan som ovan): r.raspont.vaggar.

= Kontroller

Virket (SS-EN 1995-1-1): normalkraft och böjning (6.17–6.20, med knäckning 6.23–6.24, $k_m$ = #r.kontroll.k_m), tvärkraft och vridning (6.13–6.15, $k_"cr"$ = #r.kontroll.k_cr) i varje balkelement med krafterna längs elementet, och tryck vinkelrätt fibrerna där reglar och stolpar står på syllar ($k_"c,90"$ = #r.kontroll.k_c90) och under hammarband (1,5). Varje rad är gruppens högsta utnyttjande.

#table(
  columns: (1.3fr, 1.2fr, auto, 1.3fr),
  align: (left, left, right, left),
  [Grupp], [Kontroll], [Utn.], [Del],
  ..r.detalj.filter(d => d.kontroll != "Spik i bandets ände").map(d => ([#d.grupp], [#d.kontroll], [#eta(d.eta, d.ok)], liten[#d.del])).flatten(),
)
// Krafterna i den styrande kombinationen per rad (N_c, M_y, M_z, V, kombination): r.detalj.

#if r.sektioner.len() > 0 [
== Delarna som inte klarar lasterna <snitt>

Snitt genom stommen där delar inte klarar lasterna, sedda från väggens utsida, med delarna ur modellen och krafterna i balkmodellen i den styrande kombinationen.

#for s in r.sektioner [
  #figure(image(s.fil, width: 100%), caption: [#s.text])
]
]

= Stålband <band>

Stålband #r.band.b × #r.band.t mm S350GD+Z275, infällda och spikade med #r.band.spik i varje del de korsar: dragkraftskapacitet $N_"t,Rd"$ = #r.band.NtRd kN (nettotvärsnittet vid hålen ⌀#r.band.d0, SS-EN 1993-1-3). Spiken i bandets ände (SS-EN 1995-1-1 8.2.3, tunn stålplåt): $F_"v,Rk"$ = #r.band.FvRk kN per spik.

#table(
  columns: (1.5fr, auto, auto, auto, 1fr),
  align: (left, right, right, right, left),
  [Band], [$N_"Ed"$ (kN)], [$F_"v,Rd"$ (kN)], [Spik per ände], [Del],
  ..r.band.rader.map(b => ([#b.grupp], [#b.N], [#b.FvRd], [#b.n], liten[#b.del])).flatten(),
)
// Så många spik får inte plats i en rad på 45 mm vid regelns och syllens ände: #153.

= Förankring i bjälklaget <forankring>

Vinden vill lyfta och skjuta stommen, mest där stålbanden slutar. Balkmodellen håller varje syllnod och stolpfot fast i bjälklaget, och reaktionerna där är krafterna som förankringen ska ta: som mest #r.forankring.lyft kN lyft (#r.forankring.lyft_del) och #r.forankring.hor kN i sidled (#r.forankring.hor_del). Stolparna under nock- och dalbalkarna förankras också för K-03:s lyft, som mest #r.forankring.lyft03 kN (#r.forankring.lyft03_del).

#figure(image("fig_forankring_princip.svg", width: 100%), caption: [Förankringen vid väggens fot, princip.]) <fig-princip>

*Lastvägen* (@fig-princip[figur]). Regeln är skruvad i syllen, och syllen hålls ned av betongbultar genom den, minst en per syllbit och högst 1 200 mm isär. Mellan bultarna bär syllen lyftet i böjning. Där det inte räcker sitter vinkelbeslag på regeln med en bult genom syllen ned i plattan, och där inte ens två vinkelbeslag räcker ett förankringsbeslag. Stolpar som står direkt på plattan har beslagen på plattan. Ytterväggarnas syll är 45×120, så att bulten kan sitta #r.forankring.c_syll mm från plattans kant.
// Syllisoleringen (tätande, kapillärbrytande list) räknas inte i höjden eller bärförmågan. Bultarna högst 300 mm från
// syllens ändar och 1 200 mm isär (#88). Ytterväggarna står 30 mm utanför plattans kant (också vid plattan på marks fria
// kanter, där L-elementens rygg är kantisoleringen); syllen 45×120 går 25 mm in under installationsskiktet och bulten
// sitter lodrätt i den inre remsan (i gavlarna med reglar 45×145 längre in). Når ett beslags hål inte betongen med minst
// 35 mm till kanten borras bulten snett inåt, 45° eller 60° från lodlinjen, med snedbricka (r.forankring.sneda_beslag
// av beslagens bultar). Syllen räknas fritt upplagd mellan två bultar och som konsol utanför den yttersta. Beslagen
// sitter på regelns eller stolpens fria sidor längs väggen (i hörnen på den vinkelräta väggens regel), fullt
// utskruvade i regeln och syllen; förankringsbeslaget på regelgruppens insida. Beslagen för upplagets lyft direkt till
// sina bultar, syllen bär lyftet vid de andra upplagen; en syllbit utan egna bultar hålls av beslagen på den, och på
// säker sida tar varje sådant beslag hela bitens lyft. Kravet räknas för varje upplag i alla kombinationer: beslag vid
// de upplag som lyfter mest, ett, två eller två med två bultar vardera, tills syllarna, bultarna och skruvarna räcker.

*Bärförmågor* (dimensionerande, vind, $k_"mod"$ #r.kmod.W):

#table(
  columns: (1.15fr, 1.6fr),
  align: (left, left),
  [Fästdon], [Bärförmåga],
  [Regeln i syllen, #r.forankring.skruv snett], [#r.forankring.Rskruv kN drag],
  [Betongbult M#r.forankring.d genom syllen, bricka #r.forankring.bricka], [#r.forankring.NRd kN drag och #r.forankring.VRd kN skjuvning (krav på produkten, IN-01); brickans tryck mot syllen #r.forankring.Rbricka kN; i sidled mot syllen #r.forankring.Fvd kN],
  ..r.forankring.betong.map(b => ([Betongen kring #lower(b.namn.first())#b.namn.slice(1), #b.c mm från kanten], [#b.N kN drag, #b.V kN skjuvning mot kanten])).flatten(),
  [Vinkelbeslag #r.forankring.beslag], [#r.forankring.R1 kN lyft och #r.forankring.R23 kN i sidled per beslag; ett beslag med en bult #r.forankring.Rkat.at(0) kN, två #r.forankring.Rkat.at(1) kN, två med två bultar vardera #r.forankring.Rkat.at(2) kN],
  [Förankringsbeslag #r.forankring.halldon_namn], [#r.forankring.Rhd kN],
)
// Betongbultens krav gäller sprucken betong C25/30 med kantavstånd högst r.forankring.cmin mm. Brickans tryck
// f_c,90,d A_ef (SS-EN 1995-1-1 6.1.5, 30 mm längs fibrerna på var sida); en sned bult bär lodrätt bärförmågan gånger
// cos(lutningen). Betongen enligt SS-EN 1992-4, sprucken C25/30 utan tilläggsarmering, gamma_Mc 1,5: konbrott i drag
// N_Rd,c (7.2.1.4) och kantbrott i skjuvning V_Rd,c (7.2.2.5) vid det minsta kantavståndet i modellen, längs kanten det
// dubbla; syllarnas bultar med samverkan (N/N_Rd,c)^1,5 + (V/V_Rd,c)^1,5 ≤ 1, beslagens bultar och ankarna högst N_Rd,c.
// Bulten i syllen i sidled: 8.2.3, bulten fast i betongen som en tjock plåt, syllen 45 mm, f_h,k r.forankring.fhk MPa.
// Syllen flatt: M_Rd = f_m,d k_h b h²/6 med h = 45 mm. Regelns skruv: f_ax,k 11 MPa och 40 mm gänga i syllen.
// Vinkelbeslaget ETA-06/0106, två beslag R_1,k r.forankring.R1k och R_2/3,k r.forankring.R23k kN med skruv CSA5,0×40
// (inte spik), gamma_M 1,35; bulten får beslagets kraft gånger r.forankring.band för beslagets bändning.
// Förankringsbeslaget ETA-23/0813: R_1,k r.forankring.hd_tra kN i träet med full spikning (20 LBA Ø4,0×60) och
// r.forankring.hd_stal kN i stålet; ankaret M16 (EPO-FIX PLUS) r.forankring.hd_hef mm i plattan, där betongens konbrott
// bär r.forankring.hd_betong kN långt från en kant; databladets betongvärde förutsätter 132 mm i minst 200 mm betong och
// används inte. Kemankarets vidhäftning ska bära minst lika mycket.

*Resultat.* Modellen har #r.forankring.n_beslag beslag vid #r.forankring.n_upplag_beslag upplag (@fig-forankring[figur]).

#table(
  columns: (1.4fr, 1.3fr, auto, 1fr),
  align: (left, left, right, left),
  [Del], [Kontroll], [Utnyttjande], [Var],
  ..r.forankring.sammanf.map(s => ([#s.grupp.replace("Förankring: ", "")], [#s.kontroll], [#eta(s.eta, s.ok)], liten[#s.del])).flatten(),
)

#if not r.forankring.ok [*Rött:* #(r.forankring.bitar.filter(b => not b.ok).map(b => "syllen " + b.syll + " (" + b.fel + ")") + r.forankring.beslag_rader.filter(b => not b.ok).map(b => "upplaget " + b.del + " vid " + b.u + " mm (" + (if b.eta == "saknas" { "beslag saknas" } else { b.eta }) + ")")).join(", "). Förstärkningarna tas upp i \#146–\#148 och förankringsbeslagens kantavstånd i \#141. ]Bultarna och beslagen per syllbit och upplag står i @bilaga-forankring.

#figure(image("fig_forankring.svg", width: 100%), caption: [Förankringen i plan: betongbultarna genom syllarna och modellens beslag.]) <fig-forankring>

= Förband i knutpunkterna <forband>

Balkmodellen har delarna ledat sammanfogade. Varje slag av knutpunkt har ett förband som ska föra över den största kraften i alla kombinationer:

#let sl = r.forband.sidled_max
#text(size: 8pt)[#table(
  columns: (1.15fr, auto, 1.35fr, 1.25fr, 1.15fr, auto),
  align: (left, right, left, left, left, right),
  [Knutpunkt], [Antal], [Förband], [Bärförmåga (vind)], [Största kraft], [Utn.],
  ..r.forband.rader.map(k => ([#k.knut], [#k.antal], [#k.forband#if k.mer != "–" [ \ #text(fill: luma(90))[#k.mer]]], [#k.bar], [#k.kraft], [#eta(k.eta, k.ok)])).flatten(),
  [Nock- och dalbalk böjd i sidled], [#r.forband.sidled.len()], [limträet med plåtarna (K-01)], [med K-01:s utnyttjande lodrätt], [$M_z$ #sl.Mz kNm, $V_y$ #sl.Vy kN (#sl.del)], [#eta(sl.eta, sl.ok)],
)]

Förbanden per knutpunkt står på R-02.
// Takbalken vid takfoten: lyft, kraft längs och tvärs takbalken (längs väggen, r.forband.e mm över hammarbandet) med
// samverkan F1/R1 + F2/R2 + F4/R4 ≤ 1 (r.forband.beslag). Vid nock- och dalbalkarna tar stålbandet över balken draget
// mellan takbalkarna på var sida (utan takbalk mitt emot spikas bandet i limträets sida), trycket går i anliggning och
// skruven snett in i balken tar lyftet (K-03). Där ett av takfallens band slutar på en takbalk nära takfoten drar
// bandet takbalkens överkant längs väggen, 2–7 kN: isolerstoppet (45 mm på hammarbandet i varje fack) på den sida
// takbalken dras mot skruvas ned i hammarbandet med r.forband.stopp_skruv; med n par dragkraften (F/n)/(2 cos 45°) i
// sidled och vältningen F (h/2)/a i ändparet, a = 400 mm. Regelns topp prövas för delens ändkraft med väggskivornas
// hörnkraft; skikten i en sammansatt stolpe tillsammans. Takbalkarnas krafter längs nock- och dalbalkarna böjer
// balkarna i sidled, vilket K-01 inte räknar: limträets böjning max(η_K-01 + 0,7 η_sidled, 0,7 η_K-01 + η_sidled)
// (6.1.6), skjuvningen sqrt(η_K-01² + η_sidled²) och plåtarnas normalspänning som summa (r.forband.sidled). Listorna
// per takbalk och regel (fler spik, två skruvar, fyra skruv, vinkelbeslag, isolerstoppen) står på R-02. Regeln på
// innerväggen 1A:s hammarband mot takbalken 1SO-T07 (forband_h02 i indata, R-02) för takfallets kraft i x, ca 11 kN.

= Bruksgränstillståndet

Takbalkarna: $w_"fin"$ = #r.bruks.tak.wfin mm ($w_G$ #r.bruks.tak.wG mm med krypning och $w_S$ #r.bruks.tak.wS mm) över spannet #r.bruks.tak.L mm, #r.bruks.tak.del: #eta(r.bruks.tak.eta, r.bruks.tak.ok) av $L slash 300$. Väggarnas överkant i karakteristisk vind: #r.bruks.drift.u mm vid höjden #r.bruks.drift.H mm (#r.bruks.drift.del, #r.bruks.drift.komb): #eta(r.bruks.drift.eta, r.bruks.drift.ok) av $H slash 300$.

// Förutsättningar (utanför handlingen): stålbanden spikas i varje del de korsar och i ändarna (@band); skivorna som
// räknas som skjuvskivor fästs som i @skivor (utegipsen, OSB:n i de bärande innerväggarna och i gaveln 1SV fram till
// hörnstolparna, råsponten med två spikar per bräda och ströläkt, ströläkten fäst i varje takbalk); övriga skivor
// monteras som vanligt och stagar reglarna och takbalkarna i den veka riktningen; gavelns och takets skivor håller
// gavelns överkant och takstolens överram i sidled; takstolarnas ståndare fästs när taket är lagt, utan att
// diagonalerna vilar på dem. Delar i rött förstärks eller ändras i modellen och K-04 räknas om.

#pagebreak(weak: true)
#counter(heading).update(0)
#set heading(numbering: "A.1", supplement: [bilaga])
#show heading.where(level: 1): it => {
  v(4pt)
  block(below: 5pt, text(size: 11pt, weight: "bold")[Bilaga #counter(heading).display() #h(4pt) #it.body])
}

= Förankringen per syllbit och upplag <bilaga-forankring>

*Syllbitarna.* Böjningen och bultarnas drag av lyftet som syllen bär (vid upplagen utan beslag), horisontalkraften per bult och betongen kring bultarna:

#table(
  columns: (auto, auto, auto, auto, auto, auto, auto, auto, auto, auto, auto),
  align: (left, left, right, right, right, right, right, right, right, right, right),
  [Vägg], [Syll], [Längd (mm)], [Bultar], [Böjning], [Bultens drag], [$H$ (kN)], [per bult (kN)], [Skjuvning], [Betongen], [Beslag],
  ..r.forankring.bitar.map(b => ([#b.vagg], [#b.syll], [#b.langd], [#b.bultar], [#eta(b.M, b.okM)], [#eta(b.N, b.okN)], [#b.H], [#b.V], [#eta(b.uH, b.okH)], [#eta(b.uB, b.okB)], [#b.beslag])).flatten(),
)

#liten[Bultarnas drag är andel av #r.forankring.Nbricka kN (betongbulten eller brickan, lodrätt för de sneda). Största drag i en bult #r.forankring.N_max kN, största skjuvning #r.forankring.V_max kN.]

*Beslagen.* $u$ från väggens början (K-05:s system, väggens origo); kravet är beslagen som upplaget behöver, och utnyttjandet är lyftet (och för stolparna sidkraften) mot modellens beslag:

#text(size: 8pt)[#table(
  columns: (auto, auto, auto, auto, auto, auto, auto, auto),
  align: (left, right, right, right, left, left, right, left),
  [Upplag], [$u$ (mm)], [Lyft (kN)], [$H$ (kN)], [I modellen], [Krav], [Utnyttjande], [Kombination],
  ..r.forankring.beslag_rader.map(b => ([#b.del], [#b.u], [#b.lyft], [#b.H], [#b.modell], [#b.krav], [#eta(b.eta, b.ok)], [#b.komb])).flatten(),
)]

#liten[Förankringsbeslagen på ytterväggarnas reglar har ankaret 35 mm från plattans kant, där betongens konbrott begränsar dem; de som inte räcker och kantavståndet tas upp i \#141.]
