"""
K-06: förutsättningar. Geometri och laster från plan 1 hämtas från K-05 (../K-05), så att handlingarna
använder samma underlag.

Enheter: mm, N, MPa i FE-modellen; kN, m, kPa i tabeller.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
K05 = os.path.join(os.path.dirname(HERE), "K-05")
sys.path.insert(0, K05)

import json  # noqa: E402

G05 = json.load(open(os.path.join(K05, "bild", "geometri.json"), encoding="utf-8"))

# ------------------------------------------------------------------ nivåer och mått
H_VAGG = 2100.0          # fri höjd från bottenplattans överkant till mellanbjälklagets underkant (rörens längd)
T_VAGG = 350.0           # Kub 350-150: cellplast 100 + betong 150 + cellplast 100
T_KARNA = 150.0          # betongkärnan, i väggens mitt
T_EPS_V = 100.0          # cellplast EPS 120 på var sida om kärnan
KI = 30.0                # mellanbjälklagets kant ligger 30 mm innanför väggens ytterliv (K-05)
H_MB = 150.0             # mellanbjälklagets tjocklek (K-05)
B_BALK = 450.0           # kantbalkens bredd, från L-elementets rygg (100 mm från väggens ytterliv) till 550
T_FOT = 100.0            # cellplast under kantbalk och plintar (L-elementets fot)
L_BEN = 100.0            # L-elementets rygg nedtill: L-elementets ytterkant i väggens ytterliv, betongen 100 mm innanför,
                         # så att väggens yttre cellplast står på ryggen och kärnan på kantbalkens yttersta 150 mm
FAS = 50.0               # bottenplattans rygg är avfasad i ovankant (45°), 50 mm bred upptill; betongen fyller fasen
B_L = 600.0              # L-elementets bredd: L-element S300, höjd 400, 600 × 1200 (t.ex. Finja), fot 100 mm S300
OMLOTT = B_L - L_BEN - B_BALK    # plattans övre cellplastskikt går 50 mm in över L-elementets fot (fästs med plastspik)
L_ELEMENT = "L-element S300, höjd 400, 600 × 1200 (t.ex. Finja)"
H_PLATTA = 100.0         # bottenplattans tjocklek i fält (Plattor.pdf)
# bottenplattans utförande: L-element höjd 400, 300 mm cellplast under plattan och 300 mm hög kantbalk (400 med foten)
UTFORANDEN = {
    "L400": dict(H=400.0, t_eps=300.0, h_balk=300.0),
}
UTF = next(iter(UTFORANDEN))

# ------------------------------------------------------------------ jord och fyllning
GAMMA_JORD = 18.0        # kN/m³, dränerande friktionsmaterial (krossat berg, grus)
FI_JORD = 40.0           # friktionsvinkel för dränerande kross [°]
K0 = 1 - math.sin(math.radians(FI_JORD))                                   # vilojordtryck
KA = (1 - math.sin(math.radians(FI_JORD))) / (1 + math.sin(math.radians(FI_JORD)))   # aktivt jordtryck
Q_MARK = 2.5             # kN/m², nyttig last på marken intill väggen (gångyta, trädgård), inga fordon närmare än 2 m
# Packning intill väggen (Ingold 1979): kvarstående horisontaltryck σ = √(2 P γ / π), P = vibroplattans linjelast
# (tyngd och centrifugalkraft per meter bredd). Gäller inom 1 m från väggen; längre ut får fyllningen packas tyngre.
VIBROPLATTA = dict(massa=100.0, F=15.0, b=0.5)     # kg, kN, m: lätt vibroplatta
P_PLATTA = (VIBROPLATTA["massa"] * 9.81e-3 + VIBROPLATTA["F"]) / VIBROPLATTA["b"]     # kN/m
SIG_KOMP = math.sqrt(2 * P_PLATTA * GAMMA_JORD / math.pi)                          # kPa
LAGER_FYLL = 0.2         # m, största lagertjocklek inom 1 m från väggen
# bakom V3 och V20: plattan på mark på plan 1 (K-05) i L-element 500 (AR-02): 350 mm cellplast under plattan
# (EPS_MARK_GRAD, i de fria hörnen EPS_MARK_STARK)
H_L_MARK = 500.0
EPS_MARK = H_L_MARK - H_MB
# ytterväggarna på plan 1: syllen 95 mm från väggens ytterliv (K-05: centrum 17,5 mm innanför plattans kant)
B_SYLL = 95.0
H_FYLL_MARK = (H_VAGG - EPS_MARK) / 1000            # m, fyllning och makadam upp till cellplastens underkant
G_MARK = 25 * 0.15 + 0.5 + 0.3 * EPS_MARK / 1000    # kN/m², betong, golv och cellplast
Q_MARK_PLATTA = 2.0 + 0.7                           # kN/m², nyttig last och lätta väggar
# byggskedet bakom V3 och V20, när plattan på mark gjuts: cellplasten (permanent) och färsk betong med arbetslast
# (SS-EN 1991-1-6 4.11.1), som nyttig last
G_BYGG = 0.3 * EPS_MARK / 1000
Q_BYGG = 25 * 0.15 + 1.5

# fyllnadshöjd (m) vid väggens ände a och b (a < b i väggens riktning, mitt i väggens centrumlinje)
# ändvillkor: "h" hörn eller T-anslutning (armeringen förs runt), "f" fri ände (öppning)
FYLL = {
    "V1": dict(h=(1.8, 1.8), ande=("h", "h")),
    "V2": dict(h=(2.0, 2.0), ande=("h", "h")),
    "V3": dict(h=(H_FYLL_MARK, H_FYLL_MARK), ande=("h", "h"), platta=True),
    "V7": dict(h=(2.0, 2.0), ande=("h", "h")),
    "V9": dict(h=(0.0, 0.8), ande=("f", "h")),
    "V14": dict(h=(0.8, 1.8), ande=("h", "h")),
    "V16": dict(h=(2.0, 2.0), ande=("h", "h")),
    "V18": dict(h=(2.0, 2.0), ande=("f", "h")),
    "V20": dict(h=(H_FYLL_MARK, H_FYLL_MARK), ande=("h", "h"), platta=True),
    "V21": dict(h=(2.0, 2.0), ande=("h", "h")),
    # Fasaden med öppningarna: under fönstren (bröstning 0,90 och 1,50 m) är väggen hel mellan hörnen vid V18 och
    # V17. Fyllningen 0,80 m (modellen) ligger mot den delen. Pelarna V10–V13 går upp till bjälklaget.
    "V10–V13": dict(h=(0.80, 0.80), ande=("h", "h"), fasad=dict(linje="V10", mellan=("V18", "V17"),
                                                                 omfattar=("V10", "V11", "V12", "V13"))),
}
BROSTNING = (0.80, 1.40)  # m, betongkärnans underkant i öppningarna över bottenplattan (modellen); smygen och
                          # bröstningen isoleras med 100 mm cellplast, färdig bröstning 0,90 och 1,50 m

# ------------------------------------------------------------------ källarväggarna: Sundolitt Kub 350-150 (U17)
KUB = dict(namn="Sundolitt Kub 350-150 (U17)", tg="SINTEF TG 2216", element=(1200.0, 600.0), halvt=300.0,
           eps="EPS 120 (EN 13163)")
# Betong enligt Sundolitt: B30 (NS-EN 206), största stenstorlek 16 mm, grovt ballast minskat 25 %, sättmått
# 180–200 mm. Räknas som C30/37.
FCK_V = 30.0
CEMENT = "N"             # cementklass enligt SS-EN 1992-1-1 3.1.2 (s = 0,25); R-cement (s = 0,20) går fortare
KRYP_V = 2.0             # slutligt kryptal för kärnan, belastad efter 28 dygn (SS-EN 1992-1-1 figur 3.1, inomhus/fuktig)
SVINN_V = 0.30e-3        # slutlig krympning: uttorkning RH 80 %, h0 = 150 mm, och autogen (SS-EN 1992-1-1 3.1.4)
# Armering B500B. Täckande betongskikt till de vågräta järnen, som ligger ytterst i elementens hållare.
C_IN, C_UT = 25.0, 30.0  # mot insidan (XC1) och mot utsidan, mot cellplast och jord (XC2), 50 år
ARM_H = dict(d=10, s=600, s_topp=300)     # 2 Ø10 per skift, ett vid var yta; s300 i de två översta skiften (TG 2216)
ARM_V = [(10, 300), (10, 200), (10, 150), (12, 150)]   # lodräta järn på insidan: TG 2216 anger Ø10 s300
STARTJARN = dict(d=10, s=300, ned=500, upp=1200)       # på utsidan, i kantbalken och upp i väggen (TG 2216)
# startjärnets fot längs kantbalken, på byglarna (järnens mitt 41 mm över balkens underkant), så att STARTJARN["ned"]
# ligger i balken med den lodräta delen
START_FOT = 10 * math.ceil((STARTJARN["ned"] - (UTFORANDEN[UTF]["h_balk"] - 41)) / 10)
ARM_INRE = (10, 300)     # innerväggarna, gjutna i full höjd före bjälklaget: lodräta järn i kärnans mitt, upp under
                         # bjälklagets överkantsnät, skarvade med startjärnen
SKARV = 500.0            # skarvlängd, och vinkeljärn 750 mm åt var håll i hörn (TG 2216)
VINKEL = dict(ned=650.0, in_=500.0)     # vinkeljärn till bjälklaget: ned i väggen och in under överkantsnätet (R-06)
OPPNING = dict(n=2, d=12, forankring=600)               # runt öppningar (TG 2216)
# Väggens egentyngd: kärna, cellplast och gips 13 mm. Fasadsten ovan mark på ytterväggarna (AR-01): granit 40 mm,
# fästmassa och armeringsbruk, från 50 mm under mark till mellanbjälklagets överkant.
G_KUB = 25 * T_KARNA / 1000 + 0.2 * 2 * T_EPS_V / 1000 + 0.11          # kN/m²
G_STEN = 1.3                                                             # kN/m²
H_GJUT1 = H_VAGG         # gjutning 2: alla väggar, också innerväggarna, i full höjd till bjälklagets underkant, med
                         # vinkeljärnen och innerväggarnas lodräta järn uppstickande; bjälklaget gjuts på dem i
                         # gjutning 3 (granskningen 2026-12-05; tidigare gjöts det översta halva skiftet med bjälklaget)

# ------------------------------------------------------------------ cellplast (EPS-Sverige, WSP 10221233)
# karakteristisk tryckhållfasthet f_ck och E-modul E_k (kPa) enligt tabell 1.2.2a
EPS = {
    "S100": dict(fck=90.0, Ek=3000.0, kryp2=30.0),     # kryp2: långtidslast vid 2 % deformation (tillverkare)
    "S150": dict(fck=135.0, Ek=4500.0, kryp2=45.0),
    "S200": dict(fck=180.0, Ek=6000.0, kryp2=60.0),
    "S300": dict(fck=280.0, Ek=9000.0, kryp2=90.0),
}
# Cellplast under källarens bottenplatta, två skikt. Det undre (T_FOT, lika tjockt som L-elementens fot) ligger helt
# i hela ytan innanför L-elementens fot, under plattan, innerväggarnas balkar och plintarna, så att inget kapas ur
# det: EPS_UNDRE, och EPS_STARK bara i EPS_ZON, hörnet där innerväggarnas balkar under V4–V6 och V15 möts (två
# skivor 600 × 1200). Det övre skiktet, bara under plattan, är EPS_OVRE. Kantbalken står på L-elementens fot,
# EPS_STARK.
# Plattan på mark på plan 1: EPS_MARK_GRAD i hela tjockleken, och EPS_MARK_STARK i EPS_MARK_ZON, de två fria hörnen
# under hörnstolparna (#117); dess L-element är också EPS_MARK_STARK. Zonerna är rektanglar (x0, y0, x1, y1) i
# K-05:s koordinater, EPS_ZON_SIDA från hörnet: balkarnas yttre hörn i källaren, väggarnas ytterliv (L-elementens
# ytterkant) på plan 1.
EPS_OVRE, EPS_UNDRE, EPS_STARK = "S100", "S200", "S300"
EPS_MARK_GRAD, EPS_MARK_STARK = "S100", "S200"
EPS_ZON_SIDA = 1200.0
_xb, _yb = G05["vagg"][14][1] + B_BALK / 2, G05["vagg"][3][1] - B_BALK / 2          # V15 och V4: balkarnas hörn
EPS_ZON = [(_xb - EPS_ZON_SIDA, _yb, _xb, _yb + EPS_ZON_SIDA)]
_mx, _my = [p[0] for p in G05["mark"]], [p[1] for p in G05["mark"]]
_x0, _x1, _y1 = min(_mx) - KI, max(x for x, y in G05["mark"] if y == max(_my)) + KI, max(_my) + KI
EPS_MARK_ZON = [(_x0, _y1 - EPS_ZON_SIDA, _x0 + EPS_ZON_SIDA, _y1), (_x1 - EPS_ZON_SIDA, _y1 - EPS_ZON_SIDA, _x1, _y1)]
EPS_GAMMA_M = 1.3        # med tillverkningskontroll
EPS_KR = {"P": (0.40, 0.45), "M": (0.50, 0.55), "S": (0.60, 0.65)}   # k_r för f_k < 200 resp. ≥ 200 kPa
EPS_KS = 0.40            # styvhet i bruksgränstillstånd för långtidslast (P, L)
