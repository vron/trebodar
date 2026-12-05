"""R-02, konstruktionsritningen av trästommen (#91): ur modellens bärverk (`./mod barverk`, samma utdrag som K-04:s
balkmodell), så att bladen, ID:na, kapplistorna och måtten följer stommen när den ändras.

Bladen i byggordning: först en översikt i 3D med varje element märkt med sitt blad, och förteckningen över bladen;
sedan väggarna, en per blad (ytterväggarna huskropp för huskropp, sedan de bärande innerväggarna), stolparna,
takstolarna, takfallen (takbalkarna och stålbanden) och nock- och dalbalkarna (stålet på R-01), och sist ett blad
som samlar stommens förband i en tabell, med K-03:s figurer av takbalkens upplag och yttertakets randzoner.

Förbanden skrivs av ur beräkningarnas resultat (K-03: yttertakets infästning med randzonerna, takbalkarnas upplag
och takstolarnas spikplåtar; K-04: stålbandens spik och reglarnas skruv), så att de följer beräkningarna.

Varje element ritas i sin egen vy: väggar, takstolar, stolpar och balkar i elevation (väggarna sedda utifrån,
innerväggarna från sidan w < 0), takfallen vinkelrätt mot takytan. Delarna är märkta med sitt ID (utan elementets
kod); längderna står bara i kapplistan på bladet (ID, tvärsnitt och material, längd, vinkelkap). Måtten är lägen som
på bygget: kedjemått från elementets vänstra ände till varje stående del (regel, stolpe, takbalk) med totalmått, och
i höjd till de liggande delarna och öppningarna.
"""
from __future__ import annotations

import json
import math
import re
from collections.abc import Sequence
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import numpy as np
from shapely.geometry import MultiPoint, Polygon
from shapely.ops import unary_union

from .karna import ROT
from .planritning import Blad, Vy, blad, svm

SERIE = "R-02"
TITEL = "Trästomme"
INSIDA_DJUP = 40.0             # stålband längre in än så från väggens utsida sitter i stommens insida
FYLL = {"C24": "mark", "GL30c": "limtra", "Stålband": "stal", "Spikplåt": "stal", "S235": "stal", "S355": "stal"}
KROPPAR = ("1", "2", "3")
INNERVAGGAR = ("1A", "1B", "1C", "1D", "2A", "2B", "2C")
RYTA = (25.0, 20.0, 300.0, 150.0)          # ritytan för elevationen: x, y, bredd, höjd (pappersmm)
SKALOR = (20.0, 25.0, 50.0, 100.0)
NIVA = 60.0                                # höjdmåttens nivåer närmare än så slås ihop [mm]
KAPP_B = 74.0                              # kolumnens bredd


@dataclass(frozen=True)
class Del:
    namn: str
    grupp: str
    element: str
    typ: str
    material: str
    R: np.ndarray
    t: np.ndarray
    bb: tuple[float, ...]
    kontur: tuple[tuple[float, float], ...] | None

    @property
    def matt(self) -> tuple[float, float, float]:
        return (self.bb[3] - self.bb[0], self.bb[4] - self.bb[1], self.bb[5] - self.bb[2])

    @property
    def langd(self) -> float:
        return max(self.matt)

    def horn(self) -> np.ndarray:
        """Hörnen i världen (N × 3)."""
        z0, z1 = self.bb[2], self.bb[5]
        if self.kontur:
            lok = [(x, y, z) for x, y in self.kontur for z in (z0, z1)]
        else:
            lok = [(x, y, z) for x in (self.bb[0], self.bb[3]) for y in (self.bb[1], self.bb[4]) for z in (z0, z1)]
        return np.asarray(lok) @ self.R.T + self.t

    def profil(self) -> list[tuple[float, float, float]] | None:
        """Konturen i världen i dess mittplan, om konturen är delens profil (inte dess tvärsnitt längs längden)."""
        if not self.kontur or self.matt[2] >= max(self.matt[:2]):
            return None
        zm = (self.bb[2] + self.bb[5]) / 2
        return [tuple(np.asarray((x, y, zm)) @ self.R.T + self.t) for x, y in self.kontur]

    @property
    def tvarsnitt(self) -> str:
        a, b = sorted(self.matt)[:2]
        return f"{svm(round(a))}×{svm(round(b))}"

    @property
    def vinkel(self) -> str:
        """Vinkelkapen: profilens kanter som inte är parallella med eller vinkelräta mot delens längd."""
        if not self.kontur or self.matt[2] >= max(self.matt[:2]):
            return ""
        lx = 0 if self.matt[0] >= self.matt[1] else 1
        v = set()
        for (x0, y0), (x1, y1) in zip(self.kontur, [*self.kontur[1:], self.kontur[0]]):
            d = (x1 - x0, y1 - y0)
            if math.hypot(*d) < 20.0:
                continue
            a = abs(math.degrees(math.atan2(d[1 - lx], d[lx]))) % 180.0
            a = min(a, 180.0 - a)
            if 1.0 < a < 89.0:
                v.add(round(90.0 - a))
        return ", ".join(f"{x}°" for x in sorted(v))


def delar(utdrag: dict) -> list[Del]:
    return [Del(p["namn"], p["grupp"], p["element"], p["typ"], p["material"], np.asarray(p["R"], float),
                np.asarray(p["t"], float), tuple(p["bb"]), tuple(map(tuple, p["kontur"])) if p.get("kontur") else None)
            for p in utdrag["delar"]]


@dataclass
class Element:
    kod: str
    titel: str                  # bladets rubrik
    slag: str                   # vägg, stolpe, takstol, takfall, balk
    delar: list[Del]
    origo: np.ndarray           # vyns origo (världen)
    eu: np.ndarray              # vyns axlar i världen: u åt höger, v uppåt, n mot betraktaren
    ev: np.ndarray
    oppningar: list[tuple[float, float, float, float]]
    nr: str = ""
    bultar: list[float] | None = None          # betongbultarnas lägen längs väggen (u), väggarna
    tak: dict | None = None                    # takfallets yta ur utdraget (regionerna), takfallen
    beslag: list[tuple[str, float, float, float]] | None = None    # förankringens beslag: (slag, u, z, normalen i u)

    def uv(self, p: np.ndarray) -> np.ndarray:
        q = np.atleast_2d(p) - self.origo
        return np.column_stack([q @ self.eu, q @ self.ev])


def _kort(d: Del, kod: str) -> str:
    return d.namn[len(kod) + 1:] if d.namn.startswith(kod + "-") else d.namn


def _yta(e: Element, d: Del) -> Polygon:
    """Delens yta i vyn: profilen om den ligger i vyns plan, annars det konvexa höljet."""
    n = np.cross(e.eu, e.ev)
    prof = d.profil()
    if prof is not None and abs(float(d.R[:, 2] @ n)) > 0.99:
        p = Polygon(e.uv(np.asarray(prof)))
        if p.is_valid and p.area > 1.0:
            return p
    return MultiPoint([tuple(q) for q in e.uv(d.horn())]).convex_hull


def element(utdrag: dict, alla: list[Del]) -> list[Element]:
    """Elementen i byggordning."""
    vaggar = {v["kod"]: v for v in utdrag["vaggar"]}
    ut: list[Element] = []

    def plan_av(dl: list[Del]) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
        """Vyns origo och axlar för ett element som inte är en vägg: det lodräta planet där delarna har störst
        utbredning (u åt växande x eller y)."""
        P = np.vstack([d.horn() for d in dl])
        xy = P[:, :2] - P[:, :2].mean(axis=0)
        _, _, vt = np.linalg.svd(xy, full_matrices=False)
        u = np.array([*vt[0], 0.0])
        if u[0] < -1e-6 or (abs(u[0]) < 1e-6 and u[1] < 0):
            u = -u
        o = np.array([*P[:, :2].min(axis=0), 0.0]) if abs(u[0]) > 0.7 else np.array([P[:, 0].mean(), P[:, 1].min(), 0.0])
        return o, u, np.array([0.0, 0.0, 1.0])

    def vagg(kod: str, grupper: tuple[str, ...], titel: str, slag: str) -> None:
        dl = [d for d in alla if d.element == kod and d.grupp in grupper]
        if not dl:
            return
        v = vaggar[kod]
        u = np.array([*v["u"], 0.0])
        w = np.array([*v["w"], 0.0])
        o = np.array([*v["origo"], 0.0])
        # sett utifrån (ytterväggarna: w inåt) eller från sidan w < 0: u åt höger om w är synriktningen
        if np.cross(w, np.array([0.0, 0.0, 1.0])) @ u < 0:
            u, o = -u, o + np.array([*v["u"], 0.0]) * v["langd"]
        opp = [(a, b, c, d_) for a, b, c, d_ in v.get("oppningar", [])]
        if (u @ np.array([*v["u"], 0.0])) < 0:
            opp = [(v["langd"] - b, v["langd"] - a, c, d_) for a, b, c, d_ in opp]
        bult = [float((np.array([b["x"], b["y"], 0.0]) - o) @ u) for b in utdrag.get("bultar", {}).get("lagen", [])
                if b["vagg"] == kod]
        ut.append(Element(kod, titel, slag, dl, o, u, np.array([0.0, 0.0, 1.0]), opp, bultar=sorted(bult)))

    for k in KROPPAR:
        for s in ("NO", "SO", "SV", "NV"):
            kod = f"{k}{s}"
            if kod in vaggar:
                vagg(kod, ("yttervagg", "band_vagg"), f"Yttervägg {kod}", "vägg")
    for kod in INNERVAGGAR:
        vagg(kod, ("innervagg", "band_vagg"), f"Bärande innervägg {kod}", "vägg")
    for kod in sorted({d.element for d in alla if d.grupp == "stolpe"}):
        dl = [d for d in alla if d.element == kod and d.grupp == "stolpe"]
        o, u, v_ = plan_av(dl)
        ut.append(Element(kod, f"Stolpe {kod}", "stolpe", dl, o, u, v_, []))
    for kod in [k for k in (*[f"{a}{b}" for a in KROPPAR for b in ("NO", "SV")], "2C")
                if any(d.element == k and d.grupp == "takstol" for d in alla)]:
        dl = [d for d in alla if d.element == kod and d.grupp == "takstol"]
        if kod in vaggar:
            v = vaggar[kod]
            u = np.array([*v["u"], 0.0])
            o = np.array([*v["origo"], 0.0])
            w = np.array([*v["w"], 0.0])
            if np.cross(w, np.array([0.0, 0.0, 1.0])) @ u < 0:
                u, o = -u, o + np.array([*v["u"], 0.0]) * v["langd"]
        else:
            o, u, _ = plan_av(dl)
        ut.append(Element(kod, f"Takstol {kod}", "takstol", dl, o, u, np.array([0.0, 0.0, 1.0]), []))
    for t in utdrag["takytor"]:
        kod = t["kod"]
        dl = [d for d in alla if d.element == kod and d.grupp in ("takbalk", "band_tak")]
        if not dl:
            continue
        a = math.radians(t["lutning"])
        r = t["riktning"]                       # takfallet stiger mot nocken i x-riktningen r
        ev = np.array([r * math.cos(a), 0.0, math.sin(a)])
        eu = np.array([0.0, -r, 0.0]) if r > 0 else np.array([0.0, 1.0, 0.0])
        eu = eu if np.cross(eu, ev) @ np.array([-r * math.sin(a), 0.0, math.cos(a)]) > 0 else -eu
        ut.append(Element(kod, f"Takfall {kod}: takbalkar och stålband", "takfall", dl, np.zeros(3), eu, ev, [], tak=t))
    for kod in sorted({d.element for d in alla if d.grupp == "balk"}):
        dl = [d for d in alla if d.element == kod and d.grupp == "balk"]
        o, u, v_ = plan_av(dl)
        ut.append(Element(kod, f"{'Nockbalk' if kod.startswith('NB') else 'Dalbalk'} {kod}", "balk", dl, o, u, v_, []))
    for e in ut:                                # förankringens beslag vid väggarnas och stolparnas fot (K-04)
        if e.slag in ("vägg", "stolpe"):
            e.beslag = sorted((b["slag"], float((np.array([b["x"], b["y"], b["z"]]) - e.origo) @ e.eu), float(b["z"]),
                               float(np.array([*b["normal"], 0.0]) @ e.eu))
                              for b in utdrag.get("beslag", []) if b["element"] == e.kod)
    for i, e in enumerate(ut, start=2):
        e.nr = f"{SERIE}.{i}"
    return ut


def _staende(e: Element, d: Del, yta: Polygon) -> bool:
    """De delar vars lägen måtts längs elementet: reglar, stolpar och takbalkar (höga och smala i vyn)."""
    x0, y0, x1, y1 = yta.bounds
    return (y1 - y0) > 3.0 * (x1 - x0) and d.material not in ("Stålband", "Spikplåt")


def _kapplista(e: Element) -> list[list[str]]:
    rader = []
    for d in sorted(e.delar, key=lambda d: d.namn):
        typ = f"{d.tvarsnitt} {d.material}" if d.material not in ("Spikplåt",) else f"Spikplåt {d.tvarsnitt}"
        rader.append([_kort(d, e.kod), typ, svm(round(d.langd)), d.vinkel])
    return rader


def _pa_insidan(e: Element, d: Del) -> bool:
    """Ett stålband infällt i väggens insida (sett utifrån bakom stommen): mer än INSIDA_DJUP bakom väggens utsida."""
    n = np.cross(e.eu, e.ev)
    return e.slag == "vägg" and d.material == "Stålband" and float(np.mean((d.horn() - e.origo) @ n)) < -INSIDA_DJUP


def las_forband(ber: Path) -> dict[str, dict]:
    """Förbanden ur beräkningarnas resultat (K-03 och K-04), som bladen skriver av."""
    ut = {}
    for nr in ("K-03", "K-04"):
        fil = ber / nr / "resultat.json"
        if not fil.exists():
            raise SystemExit(f"{fil} saknas: räkna {nr} först (./bygg {nr})")
        ut[nr] = json.loads(fil.read_text(encoding="utf-8"))
    return ut


def _randzoner(e: Element) -> tuple[list[Polygon], list[Polygon]]:
    """Takfallets randzoner i vyn: från gavelkanterna och de fria takfötterna, där ströläkten skruvas tätare (K-03),
    med bredden mätt längs takytan; och takytans kontur (till gavelkanterna, takfoten, nocken och dalen)."""
    t = e.tak
    if t is None:
        return [], []
    rand = float(FORBAND["K-03"]["yt"]["rand_mm"])
    a, r = math.radians(t["lutning"]), t["riktning"]

    def uv(x: float, y: float) -> tuple[float, float]:
        q = e.uv(np.array([x, y, t["z_ref"] + r * (x - t["x_ref"]) * math.tan(a)]))[0]
        return float(q[0]), float(q[1])

    y_min, y_max = min(g[0] for g in t["regioner"]), max(g[1] for g in t["regioner"])
    ytor, tak = [], []
    for y0, y1, x_nedre, x_nock in t["regioner"]:
        def rekt(ya: float, yb: float, xa: float, xb: float) -> Polygon:
            return Polygon([uv(xa, ya), uv(xa, yb), uv(xb, yb), uv(xb, ya)])
        tak.append(rekt(y0, y1, x_nedre, x_nock))
        if y0 < y_min + rand:
            ytor.append(rekt(y0, min(y1, y_min + rand), x_nedre, x_nock))
        if y1 > y_max - rand:
            ytor.append(rekt(max(y0, y_max - rand), y1, x_nedre, x_nock))
        if abs(x_nedre - t["x_takfot"]) < 1.0:              # fri takfot (inte en dal)
            ytor.append(rekt(y0, y1, x_nedre, x_nedre + r * rand * math.cos(a)))
    def ytorna(g: Any) -> list[Polygon]:
        return [q for q in getattr(g, "geoms", [g]) if q.area > 1.0]
    return ytorna(unary_union(ytor)), ytorna(unary_union(tak))


def _forbandstext(e: Element) -> list[str]:
    """Bladets anvisningar om förbanden, ur K-03:s och K-04:s resultat."""
    k3, k4 = FORBAND["K-03"], FORBAND["K-04"]
    band = {b["grupp"]: b for b in k4["band"]["rader"]}
    har_band = any(d.material == "Stålband" for d in e.delar)

    def bandtext(grupp: str) -> list[str]:
        b = band.get(grupp)
        if not (har_band and b):
            return []
        return [f"Stålbanden {k4['band']['b']}×{k4['band']['t']}: {k4['band']['spik'].lower()} i varje del bandet korsar "
                f"och {b['n']} spik i varje ände (K-04)."]

    def stopptext(e: Element) -> list[str]:
        namn = {d.namn for d in e.delar}
        rader = [k for k in k4["forband"].get("stopp_lista", []) if k["del"] in namn]
        if not rader:
            return []
        return [f"Där stålbandet slutar vid takfoten: isolerstoppet på den sida takbalken dras mot skruvas ned i "
                f"hammarbandet, {k4['forband']['stopp_skruv']}: "
                + ", ".join(f"{k['del']} {k['sida']} sidan {k['par']} par" for k in rader) + " (K-04)."]

    if e.slag == "vägg":
        return [SYLLISOLERING,
                f"Reglarnas fot: {k4['forankring']['skruv']} snett genom regeln ned i syllen (K-04).",
                *bandtext("Stålband i väggarna")]
    if e.slag == "takfall":
        y, tb, fb = k3["yt"], k3["tb"], k3["fb"]
        return [f"Ströläkten {y['lakt']} skruvas i varje takbalk och takstol med {y['skruv']}: c/c {y['cc_rand']} i "
                f"randzonerna (röda fält, {y['rand']} m från gavelkanter och fria takfötter, längs takytan) och c/c "
                f"{y['cc_ovrigt']} i övrigt (K-03).",
                f"Råsponten: {y['spik_n']} spik per bräda ({y['spik']}) i varje läkt på takbalk eller takstol; i de två "
                f"mellanläkten per fack {y['spik_mellan']}, som inte går igenom hårdboarden.",
                f"Takbalkarna vilar med hak på upplagsregeln {fb['regel']} längs nock- och dalbalken (delarna UR). "
                f"Regeln skruvas med {tb['n_skruv']} skruv {fb['regel_skruv']} per takbalk, och varje takbalksände "
                f"förankras med en skruv {fb['lyft_skruv']} snett in i balken (K-03).",
                *bandtext("Stålband i takfallen"),
                *stopptext(e)]
    if e.slag == "takstol":
        fb = k3["fb"]
        rad = next((r for r in k3["st"] if r["namn"] == K03_TAKSTOL.get(e.kod, e.kod)), None)
        if rad is None:
            return []
        return [f"Prefabricerad med {fb['plat']}: {rad['platfot']} på båda sidor i fötterna och "
                f"{rad['plattopp']} i toppen på sidan utan toppkloss (K-03).",
                *([f"Toppkloss {fb['kloss']} på ena sidan om toppen, fäst med {rad['nk']} skruv {fb['kloss_skruv']}."]
                  if rad["kloss"] != "0" else []),
                f"Foten har minst {rad['lfot']} mm upplag på hammarbandet."
                + (" Ytterbalkarna (X) skruvas i diagonalerna c/c 600 (K-03)." if any(d.typ == "X" for d in e.delar)
                   else "")]
    if e.slag == "balk":
        tb, fb = k3["tb"], k3["fb"]
        return [f"Upplagsregel {fb['regel']} längs balkens båda sidor, ovanför underplåten: {tb['n_skruv']} skruv "
                f"{fb['regel_skruv']} per takbalk genom regeln in i limträet. Varje takbalksände förankras med en skruv "
                f"{fb['lyft_skruv']} snett in i balken (K-03)."]
    return []


def _elementblad(e: Element) -> Blad:
    ytor = {d.namn: _yta(e, d) for d in e.delar}
    alla_ytor = [g for g in ytor.values() if not g.is_empty]
    u0, v0, u1, v1 = MultiPoint([p for g in alla_ytor for p in (g.exterior.coords if hasattr(g, "exterior")
                                                                   else g.coords)]).bounds
    bredd, hojd = u1 - u0, v1 - v0
    rx, ry, rb, rh = RYTA
    skala = next((s for s in SKALOR if bredd / s <= rb - 20.0 and hojd / s <= rh - 30.0), SKALOR[-1])
    x = rx + 20.0 + (rb - 20.0 - bredd / skala) / 2
    y = ry + 12.0
    v = Vy(0.0, 0.0, 420.0, 297.0, skala, u0 - x * skala, v1 + y * skala)
    zoner, takyta = _randzoner(e)
    with v.lager("zon"):                                # under delarna: takytans kontur och randzonerna
        for g in zoner:
            v.polygon(list(g.exterior.coords)[:-1], "zon", "zon_kant")
        for g in takyta:
            v.polygon(list(g.exterior.coords)[:-1], None, "fin")
    with v.lager("delar"):
        for d in sorted(e.delar, key=lambda d: (d.material in ("Stålband", "Spikplåt"), d.namn)):
            g = ytor[d.namn]
            if g.is_empty or not hasattr(g, "exterior"):
                continue
            if _pa_insidan(e, d):                         # bakom stommen: streckad
                v.polygon(list(g.exterior.coords)[:-1], None, "dold")
            else:
                v.polygon(list(g.exterior.coords)[:-1], FYLL.get(d.material, "mark"), "tunn")
    with v.lager("oppningar"):
        for a, b, c, d_ in e.oppningar:
            v.polygon([(a, c), (b, c), (b, d_), (a, d_)], None, "dold")
    if e.bultar:
        with v.lager("bultar"):
            for b in e.bultar:
                v.linje([(b, -60.0), (b, 70.0)], "grov")
                v.cirkel(b, 22.0, 0.6, fyll="svart", stil=None)
    if e.beslag:
        with v.lager("beslag"):
            for slag, ub, zb, nu in e.beslag:
                h, d_, b_ = BESLAG[slag]
                if abs(nu) > 0.5:                       # på en sida längs vyn: L-formen i profil
                    v.linje([(ub, zb + h), (ub, zb), (ub + nu * d_, zb)], "grov")
                else:                                   # på insidan: plåten framifrån
                    v.polygon([(ub - b_ / 2, zb), (ub + b_ / 2, zb), (ub + b_ / 2, zb + h), (ub - b_ / 2, zb + h)],
                              None, "grov")
    with v.lager("id"):
        for d in e.delar:
            g = ytor[d.namn]
            if g.is_empty or d.material == "Spikplåt":
                continue
            c = g.representative_point()
            gx0, gy0, gx1, gy1 = g.bounds
            hog = (gy1 - gy0) > (gx1 - gx0)
            v.text(c.x, c.y, _kort(d, e.kod), a="cm", sz=4.6, rot=90 if hog else 0, col="ink")
    with v.lager("matt"):
        # de stående delarnas vänstra kanter; delar som ligger an mot den förra (dubbla reglar) måtts inte för sig
        st = sorted((ytor[d.namn].bounds[0], ytor[d.namn].bounds[2]) for d in e.delar
                    if _staende(e, d, ytor[d.namn]))
        xs, hoger = [round(u0)], u0
        for a, b in st:
            if a > hoger + 5.0 and a - xs[-1] > 5:
                xs.append(round(a))
            hoger = max(hoger, b)
        if round(u1) - xs[-1] > 5:
            xs.append(round(u1))
        y_linje = v0 - 8.0 * skala
        if len(xs) > 2:
            v.mattx(xs, y_linje, [v0] * len(xs), sz=5.6)
        v.mattx([xs[0], xs[-1]], y_linje - 7.0 * skala, [v0, v0], sz=6.4)
        rad = 14.0
        if e.oppningar:
            ox = sorted({round(u0), round(u1), *(round(q) for a, b, _, _ in e.oppningar for q in (a, b))})
            v.mattx(ox, y_linje - rad * skala, [v0] * len(ox), sz=5.6)
            rad += 7.0
        if e.bultar:                                    # betongbultarna genom syllen, från samma ände
            bx = [round(u0), *(round(b) for b in e.bultar), round(u1)]
            v.mattx(bx, y_linje - rad * skala, [v0] * len(bx), sz=5.6)
            v.text(u0 - 3.0 * skala, y_linje - rad * skala, "bultar", a="rm", sz=5.6, i=True)
        # i höjd: de liggande delarnas underkant och öppningarnas kanter
        zs = {round(v0), round(v1)}
        for d in e.delar:
            g = ytor[d.namn]
            gx0, gy0, gx1, gy1 = g.bounds
            if (gx1 - gx0) > 3.0 * (gy1 - gy0) and d.material not in ("Stålband", "Spikplåt"):
                zs |= {round(gy0), round(gy1)}
        for _, _, c, d_ in e.oppningar:
            zs |= {round(c), round(d_)}
        ys: list[int] = []
        for a in sorted(zs):                            # nivåer närmare än NIVA slås ihop (dubbla hammarband)
            if not ys or a - ys[-1] >= NIVA:
                ys.append(a)
        if round(v1) - ys[-1] > 5:
            ys[-1] = round(v1)
        if len(ys) > 2 and e.slag != "takfall":
            v.matty(ys, u1 + 10.0 * skala, [u1] * len(ys), sz=5.6)
    kapp = _kapplista(e)
    block: list[dict] = []
    y_kapp = y + hojd / skala + 27.0 + 7.0 * (bool(e.oppningar) + bool(e.bultar))
    rader = max(1, int((282.0 - y_kapp - 8.0) / 3.0))
    for i in range(0, len(kapp), rader):
        block.append(dict(x=rx + (i // rader) * (KAPP_B + 4.0), y=y_kapp, w=KAPP_B, innehall=[
            dict(typ="rubrik", text="Kapplista" if i == 0 else "Kapplista, forts."),
            dict(typ="tabell", kolumner=["ID", "Typ", "Längd", "Snedkap"], bredd=(0.7, 1.5, 0.6, 0.6),
                 just=["l", "l", "r", "r"], sz=5.8, rader=kapp[i:i + rader])]))
    vy_text = {"vägg": "sedd utifrån" if e.kod[0] in KROPPAR and len(e.kod) == 3 else "sedd från sidan w < 0",
               "takstol": "sedd utifrån", "stolpe": "i stolpens plan", "balk": "från sidan",
               "takfall": "vinkelrätt mot takytan, takfoten nedåt"}[e.slag]
    kol: list[dict] = [
        dict(typ="rubrik", text="Anvisningar"),
        dict(typ="lista", sz=7.0, rader=[
            f"{e.titel}, {vy_text}.",
            "Delarna är märkta med sitt ID (utan elementets kod). Längderna står bara i kapplistan; snedkap: kapens "
            "vinklar mot ett rätvinkligt kap.",
            "Måtten är lägen: kedjemått från elementets vänstra ände till varje stående dels vänstra kant, med "
            "totalmått; i höjd till de liggande delarnas kanter och öppningarna.",
            "Mått i mm. Ritningen ritas ur modellens stomme (./mod stomme ritning), samma underlag som K-04.",
            *(["Stålet i nock- och dalbalkarna (plåtar, distansreglar): se R-01."] if e.slag == "balk" else []),
            *(["Den tunna linjen är takytans kant: gavelkanterna, takfoten, nocken och dalen."] if takyta else []),
            *_forbandstext(e),
            *(["Streckade stålband sitter infällda i stommens insida (under ångbromsen), de andra i utsidan."]
              if any(_pa_insidan(e, d) for d in e.delar) else []),
            *([f"Förankringen: {len(e.bultar)} betongbultar M{BULT[0]:g} genom syllen, {BULT[1]:g} mm ned i "
               "mellanbjälklaget (#88; lägena längs syllen i måttkedjan \"bultar\", i plan på AR-03.4). Borras efter "
               "gjutningen, fria från rören i plattan."] if e.bultar else []),
            *([BRED_SYLL] if e.slag == "vägg" and any(d.typ == "S" and max(d.matt[1:]) > 100.0 and
                                                       any(r.typ == "R" and max(r.matt[1:]) < 100.0 for r in e.delar)
                                                       for d in e.delar) else []),
            *([_beslagstext(e.beslag)] if e.beslag else []),
        ]),
    ]
    if zoner:
        y = FORBAND["K-03"]["yt"]
        kol += [dict(typ="rubrik", text="Teckenförklaring"),
                dict(typ="symboler", rader=[dict(form="yta", fyll="zon", stil="zon_kant",
                                                 text=f"Randzon: ströläktens skruv c/c {y['cc_rand']}")])]
    return blad(e.nr, ["Trästomme", e.titel], f"1:{skala:g}", "Modellen, K-03, K-04", kol, [v], block)


# ------------------------------------------------------------------ översikten


def _iso(P: np.ndarray) -> np.ndarray:
    c, s = math.cos(math.radians(30.0)), math.sin(math.radians(30.0))
    return np.column_stack([(P[:, 0] - P[:, 1]) * c, (P[:, 0] + P[:, 1]) * s + P[:, 2]])


def _oversikt(elementen: list[Element], alla: list[Del], sist: list[list[str]]) -> Blad:
    proj = {d.namn: _iso(d.horn()) for d in alla}
    P = np.vstack(list(proj.values()))
    x0, y0 = P.min(axis=0)
    x1, y1 = P.max(axis=0)
    rb, rh = 290.0, 185.0
    skala = max((x1 - x0) / rb, (y1 - y0) / rh)
    skala = next(s for s in (50.0, 75.0, 100.0, 125.0, 150.0) if s >= skala)
    v = Vy(0.0, 0.0, 420.0, 297.0, skala, x0 - (25.0 + (rb - (x1 - x0) / skala) / 2) * skala, y1 + 18.0 * skala)
    with v.lager("delar"):
        for d in sorted(alla, key=lambda d: float((d.horn()[:, 0] + d.horn()[:, 1] - 2.0 * d.horn()[:, 2]).mean()),
                        reverse=True):
            h = MultiPoint([tuple(q) for q in proj[d.namn]]).convex_hull
            if hasattr(h, "exterior"):
                v.polygon(list(h.exterior.coords)[:-1], FYLL.get(d.material, "mark"), "fin")
    with v.lager("etiketter"):
        for e in elementen:
            Q = np.vstack([proj[d.namn] for d in e.delar])
            c = Q.mean(axis=0)
            v.text(c[0], c[1], f"{e.kod} · {e.nr}", a="cm", sz=6.2, b=True, bg=True)
    # planöversikten: väggarna i plan med kod och blad (K-05:s x åt höger, y uppåt)
    vaggarna = [e for e in elementen if e.slag == "vägg"]
    Pp = np.vstack([d.horn()[:, :2] for e in vaggarna for d in e.delar])
    px0, py0 = Pp.min(axis=0)
    px1, py1 = Pp.max(axis=0)
    ps = 250.0
    vp = Vy(0.0, 0.0, 420.0, 297.0, ps, px0 - (232.0 + (88.0 - (px1 - px0) / ps) / 2) * ps, py1 + 214.0 * ps)
    with vp.lager("plan"):
        for e in vaggarna:
            for d in e.delar:
                if d.material in ("Stålband", "Spikplåt"):
                    continue
                h = MultiPoint([tuple(q) for q in d.horn()[:, :2]]).convex_hull
                if hasattr(h, "exterior"):
                    vp.polygon(list(h.exterior.coords)[:-1], "mark", "fin")
        for e in vaggarna:
            Q = np.vstack([d.horn()[:, :2] for d in e.delar])
            c = (Q.min(axis=0) + Q.max(axis=0)) / 2
            vp.text(c[0], c[1], f"{e.kod} · {e.nr.split('.')[1]}", a="cm", sz=4.8, b=True, bg=True)
        vp.text(px0, py0 - 4.0 * ps, "Väggarna i plan, 1:250 (blad R-02.n)", a="lt", sz=6.0, i=True)
    forteckning = [[f"{SERIE}.1", "Översikt och förteckning"], *([e.nr, e.titel] for e in elementen), *sist]
    halv = (len(forteckning) + 1) // 2
    block = [dict(x=25.0 + i * 100.0, y=214.0, w=96.0, innehall=[
        dict(typ="rubrik", text="Bladen i byggordning" if i == 0 else "Bladen, forts."),
        dict(typ="tabell", kolumner=["Blad", "Innehåll"], bredd=(0.5, 2.2), just=["l", "l"], sz=5.8,
             rader=forteckning[i * halv:(i + 1) * halv])]) for i in range(2)]
    kol: list[dict] = [
        dict(typ="rubrik", text="Anvisningar"),
        dict(typ="lista", sz=7.0, rader=[
            "Trästommen ovanför mellanbjälklaget i 3D: väggarna, stolparna, takstolarna, takbalkarna, stålbanden och "
            "nock- och dalbalkarna. Varje element är märkt med sin kod och sitt blad.",
            "Bladen följer byggordningen: väggarna (ytterväggarna huskropp för huskropp, sedan de bärande "
            "innerväggarna), stolparna, takstolarna, takfallen och nock- och dalbalkarna. Sista bladet samlar "
            "stommens förband.",
            "Stommens förankring i mellanbjälklaget: betongbultar genom syllarna, vinkelbeslag och förankringsbeslag "
            "vid reglarnas och stolparnas fot (K-04, AR-03.4).",
            "Ritningen ritas ur modellens stomme (./mod stomme ritning), samma underlag som K-04.",
        ]),
    ]
    return blad(f"{SERIE}.1", ["Trästomme", "Översikt i 3D och förteckning"], "–", "Modellen", kol, [v, vp], block)


BULT = [12.0, 100.0]                        # betongbultarna: diameter, djup i betongen (ur utdraget)
FORBAND: dict[str, dict] = {}               # K-03:s och K-04:s resultat (las_forband), sätts av ritningar
# syllisoleringen är inte med i modellen: dess höjd (några mm) räknas inte (#126)
SYLLISOLERING = ("Under syllen läggs syllisolering (tätande, kapillärbrytande list) i syllens hela bredd, och ångbromsen "
                 "ansluts mot den.")
BRED_SYLL = ("Syllen 45×120 går 25 mm innanför reglarna (in under installationsskiktet); bultarna sitter i den inre "
             "remsan, 30 mm från syllens insida. Remsan tas ur 200 mm från väggens ändar och där en annan vägg eller "
             "stolpe står mot väggens insida.")
K03_TAKSTOL = {"2C": "L2M"}                 # takstolens kod i modellen -> namnet i K-03
# beslagen i vyn: höjd, den liggande skänkelns djup och bredd (byggdelar/beslag.py)
BESLAG = {"ABR10525": (105.0, 105.0, 90.0), "WHT340": (340.0, 63.0, 60.0)}


def _beslagstext(beslag: list[tuple[str, float, float, float]]) -> str:
    n = {s: sum(1 for b in beslag if b[0] == s) for s in BESLAG}
    delar = [f"{n['ABR10525']} vinkelbeslag ABR10525"] if n["ABR10525"] else []
    delar += [f"{n['WHT340']} förankringsbeslag WHT340"] if n["WHT340"] else []
    return ("Beslagen (K-04): " + " och ".join(delar) + " vid foten, ritade som L i profil eller som plåten "
            "framifrån. De skruvas (spikas) fullt i regeln eller stolpen, med betongbultar M12 genom beslaget och "
            "syllen (WHT340: ankare M16). Lägena i plan på AR-03.4.")


FORBAND_TITEL = "Förband och infästningar"
K03_FIGURER = (("fig_upplag.svg", "Takbalkens upplag mot nock- och dalbalken (K-03)."),
               ("fig_vindsug.svg", "Ströläktens linjer i plan: röda delar ligger i randzonerna (K-03)."))


def _svg_matt(fil: Path) -> tuple[float, float]:
    """Figurens bredd och höjd (pt) ur svg-filens huvud."""
    m = re.search(r'<svg[^>]*?width="([\d.]+)pt"[^>]*?height="([\d.]+)pt"', fil.read_text(encoding="utf-8")[:2000], re.S)
    if m is None:
        raise SystemExit(f"{fil}: bredd och höjd saknas i svg-filens huvud")
    return float(m.group(1)), float(m.group(2))


def _forbandsrader(utdrag: dict) -> list[list[str]]:
    """Stommens förband: förband, fästdon, antal och delning, underlag. Ur K-03:s och K-04:s resultat och utdraget."""
    k3, k4 = FORBAND["K-03"], FORBAND["K-04"]
    fo, bd, sk, y, tb, fb, hs, h2 = (k4["forankring"], k4["band"], k4["skivor"], k3["yt"], k3["tb"], k3["fb"], k3["hs"],
                                     k4["forband_h02"])
    band = {b["grupp"]: b for b in bd["rader"]}

    def stor(t: str) -> str:
        return t[:1].upper() + t[1:]
    n_beslag = {slag: sum(1 for b in utdrag.get("beslag", []) if b["slag"] == slag) for slag in BESLAG}
    kod = {v: k for k, v in K03_TAKSTOL.items()}
    st = [(kod.get(r["namn"], r["namn"]), r) for r in k3["st"]]
    rader = [
        ["Syll mot mellanbjälklaget", f"Syllisolering under syllen. Betongbult M{BULT[0]:g} med bricka {fo['bricka']}, "
         f"{BULT[1]:g} mm i plattan. Ytterväggarna med reglar 45×95 har syllen 45×120, med bulten i den inre remsan, "
         f"{fo['c_syll']} mm från plattans kant",
         f"{len(utdrag.get('bultar', {}).get('lagen', []))} st, lägena i måttkedjan \"bultar\" på väggarnas blad och "
         "i plan på AR-03.4", "K-04"],
        ["Regelns fot i syllen", f"{fo['skruv']} snett genom regeln ned i syllen", "Varje regel", "K-04"],
        ["Vinkelbeslag vid regelns eller stolpens fot",
         f"{fo['beslag']}, fullt utskruvat med CSA5,0×40 i regeln och syllen, betongbult M{BULT[0]:g} genom beslaget",
         f"{n_beslag['ABR10525']} st, ritade på väggarnas och stolparnas blad", "K-04"],
        ["Förankringsbeslag vid regelgruppens fot", fo["halldon_namn"],
         f"{n_beslag['WHT340']} st, ritade på väggarnas blad", "K-04"],
        *([f"Stålband {bd['b']}×{bd['t']} i {'väggarna' if 'vägg' in g else 'takfallen'}", bd["spik"],
           f"I varje del bandet korsar och {b['n']} spik i varje ände", "K-04"] for g, b in band.items()),
        ["Utegips på ytterväggarna (skjuvskiva)", sk["ug"]["produkt"], f"Skruv c/c {sk['ug']['s']} längs skivans kanter",
         "K-04"],
        ["OSB på de bärande innerväggarna och på insidan av gaveln 1SV (skjuvskiva)", sk["osb"]["produkt"],
         f"Spik c/c {sk['osb']['s']} längs skivans kanter och c/c {sk['osb']['s_mitt']} längs mellanreglarna", "K-04"],
        [f"Regeln {h2['regel']} mot takbalken {h2['takbalk']}", f"{stor(h2['ned'])}; {h2['in']}",
         f"{h2['antal']} skruv i varje förband", "K-04"],
        ["Takbalk mot nock- och dalbalk", f"Upplagsregel {fb['regel']} längs balkens sida, skruv {fb['regel_skruv']} genom "
         f"regeln in i limträet. Förankring: skruv {fb['lyft_skruv']} snett genom takbalken in i balken",
         f"{tb['n_skruv']} skruv i regeln per takbalk, en förankringsskruv per takbalksände", "K-03"],
        *([r["knut"] + " (krafter ur balkmodellen)", r["forband"][0].upper() + r["forband"][1:],
           f"{r['antal']} knutpunkter" + (f"; {r['mer']}" if r["mer"] != "–" else ""), "K-04"] for r in k4["forband"]["rader"]),
        *([["Isolerstoppet vid takfallets stålband vid takfoten", stor(k4["forband"]["stopp_skruv"]) + ", stoppet på den "
            "sida takbalken dras mot", ", ".join(f"{k['del']} {k['sida']} sidan {k['par']} par"
                                                 for k in k4["forband"]["stopp_lista"]), "K-04"]]
          if k4["forband"].get("stopp_lista") else []),
        *([["Regelns topp med fyra skruv", f"{stor(fo['skruv'])} snett på var sida", k4["forband"]["fyra_skruv"]
            + " (drag, kN)", "K-04"]] if k4["forband"].get("fyra_skruv") else []),
        *([["Vinkelbeslag i regelns eller stolpens topp", f"{fo['beslag']} mot hammarbandet, utan bult",
            k4["forband"]["med_beslag"] + " (drag, kN)", "K-04"]] if k4["forband"].get("med_beslag") else []),
        *([["Bandet över nock- och dalbalken utan takbalk mitt emot", "Bandet spikas i limträets sida på andra sidan",
            k4["forband"]["utan_mittemot"], "K-04"]] if k4["forband"].get("utan_mittemot") else []),
        *([["Bandet över nock- och dalbalken med fler spik", f"{bd['spik']} per takbalk på var sida",
            k4["forband"]["fler_spik"], "K-04"]] if k4["forband"].get("fler_spik") else []),
        *([["Takbalk mot nock- och dalbalk med två förankringsskruvar", f"Två skruv {fb['lyft_skruv']} snett genom "
            "takbalken in i balken", k4["forband"]["tva_skruvar"], "K-04"]] if k4["forband"].get("tva_skruvar") else []),
        ["Takstolarnas fötter och topp", f"Prefabricerade, {fb['plat']} på båda sidor",
         "Plåt i fötterna: " + ", ".join(f"{k} {r['platfot']}" for k, r in st)
         + "; i toppen " + ", ".join(sorted({r['plattopp'] for _, r in st if r['plattopp'] != '–'})), "K-03"],
        ["Takstolarnas toppkloss", f"Kloss {fb['kloss']} på ena sidan om toppen, skruv {fb['kloss_skruv']}",
         "Skruv: " + ", ".join(f"{k} {r['nk']}" for k, r in st if r["kloss"] != "0"), "K-03"],
        ["Huvudstolpen LN1_3", f"Fyra prefabricerade lager, {fb['plat']} på båda sidor av varje lager. Foten: "
         f"{hs['n_beslag']} vinkelbeslag {hs['beslag']} med {hs['skruv']} och betongbult {hs['bult']} genom vart",
         f"Plåt {hs['plat_fot']} vid strävans fot, {hs['plat_topp']} i strävans topp, {hs['plat_stolpe']} över stolpens topp",
         "K-03"],
        [f"Ströläkt {y['lakt']} på takbalk och takstol", y["skruv"],
         f"c/c {y['cc_rand']} i randzonerna ({y['rand']} m från gavelkanter och fria takfötter), c/c {y['cc_ovrigt']} i övrigt",
         "K-03"],
        ["Råspont på ströläkt", f"{stor(y['spik'])}; i mellanläkten {y['spik_mellan']}",
         f"{y['spik_n']} spik per bräda i varje läkt", "K-03"],
        ["Takplåtens klammer", "Dimensioneras av plåtslagaren",
         "Dimensionerande vindsug: " + ", ".join(f"{z['namn'].lower()} {z['wd']}" for z in y["zoner"]) + " kN/m²",
         "K-03"],
    ]
    return rader


def _forbandsblad(nr: str, utdrag: dict) -> Blad:
    """Bladet som samlar stommens förband: tabellen och K-03:s figurer."""
    v = Vy(0.0, 0.0, 420.0, 297.0, 1.0, 0.0, 0.0)          # pappersmm, y nedåt = −Y
    x, y_, b = 228.0, 18.0, 96.0
    with v.lager("figurer"):
        for fil, text in K03_FIGURER:
            src = ROT / "beräkningar" / "K-03" / fil
            if not src.exists():
                raise SystemExit(f"{src} saknas: räkna K-03 först (./bygg K-03)")
            w, h = _svg_matt(src)
            hojd = b * h / w
            v.bild(x, -y_, b, hojd, "/" + src.relative_to(ROT).as_posix())
            v.text(x, -(y_ + hojd + 1.5), text, a="lt", sz=6.4, i=True)
            y_ += hojd + 12.0
    block = [dict(x=25.0, y=16.0, w=196.0, innehall=[
        dict(typ="rubrik", text="Stommens förband"),
        dict(typ="tabell", kolumner=["Förband", "Fästdon", "Antal och delning", "Underlag"], bredd=(1.25, 2.2, 1.75, 0.42),
             just=["l", "l", "l", "l"], sz=7.4, rader=_forbandsrader(utdrag))])]
    kol: list[dict] = [
        dict(typ="rubrik", text="Anvisningar"),
        dict(typ="lista", sz=7.0, rader=[
            "Bladet samlar förbanden i trästommen och yttertaket. Fästdonen, antalen och delningarna är skrivna ur "
            "beräkningarna K-03 och K-04 och ur modellen, och följer dem.",
            "Samma uppgifter står på elementens blad: väggarna (bultar, beslag, reglarnas skruv, stålbanden), takstolarna "
            "(spikplåtarna och toppklossen), takfallen (ströläkten med randzonerna, råsponten, upplagsreglarna) och nock- "
            "och dalbalkarna.",
            "Stålet i nock- och dalbalkarna och deras skruv: se R-01. Förankringen i plan: se AR-03.4.",
        ]),
    ]
    return blad(nr, ["Trästomme", FORBAND_TITEL], "–", "K-03, K-04, modellen", kol, [v], block)


def ritningar(utdrag: dict, forband: dict[str, dict], mapp: Path, pdf: Path) -> Path:
    b = utdrag.get("bultar", {})
    BULT[:] = [float(b.get("d", BULT[0])), float(b.get("djup", BULT[1]))]
    FORBAND.clear()
    FORBAND.update(forband)
    alla = delar(utdrag)
    elementen = element(utdrag, alla)
    nr_forband = f"{SERIE}.{len(elementen) + 2}"
    bladen = ([(f"{SERIE}.1", _oversikt(elementen, alla, [[nr_forband, FORBAND_TITEL]]))]
              + [(e.nr, _elementblad(e)) for e in elementen] + [(nr_forband, _forbandsblad(nr_forband, utdrag))])
    mapp.mkdir(parents=True, exist_ok=True)
    pdfer = [mapp / f"{nr}.pdf" for nr, _ in bladen]

    def kompilera(arg: tuple[tuple[str, Blad], Path]) -> None:
        (nr, b), p = arg
        jp = mapp / f"{nr}.json"
        b.spara(str(jp))
        b.kompilera(str(jp), str(p), str(ROT))

    with ThreadPoolExecutor(max_workers=8) as ex:
        list(ex.map(kompilera, zip(bladen, pdfer)))
    pdf.parent.mkdir(parents=True, exist_ok=True)
    Blad.serie([str(p) for p in pdfer], str(pdf))
    return pdf


def blad_nummer(utdrag: dict) -> Sequence[str]:
    elementen = element(utdrag, delar(utdrag))
    return [f"{SERIE}.1", *(e.nr for e in elementen), f"{SERIE}.{len(elementen) + 2}"]
