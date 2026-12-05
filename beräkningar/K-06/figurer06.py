"""Figurer till K-06 i samma stil som K-05."""
import numpy as np
import matplotlib

matplotlib.use("svg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import Polygon, Rectangle  # noqa: E402
from matplotlib.tri import Triangulation  # noqa: E402
from shapely.geometry import LineString, Polygon as SPoly, Point  # noqa: E402
from shapely.ops import unary_union  # noqa: E402

import indata as I
import figurer as F05            # K-05
from figurer import INK, BETONG, KARNA, EPS, STAL, FRI, HALO, sv  # noqa: E402

G = I.G05
MARKF = "#efe6d2"
EPSF = "#f3f6fa"
EPS2 = "#dde6f0"               # S300: L-elementen och zonen i källaren
EPSU = "#e9eef5"               # det undre skiktet
JORD = "#d9cbb0"
DRAN = "#c7c2b8"
BLA = "#2c4a6e"
ROD = "#b5463a"
BRUN = "#8a6d3b"
GIPS = "#ffffff"
STEN = "#b9bcc0"


def _vaggar(ax, poly, lw=0.35):
    """Källarväggarna i plan: hela väggen (cellplast, 350) och den sammanhängande betongkärnan (150) ovanpå."""
    for j, fc, z in ((1, EPS, 4), (0, KARNA, 4.5)):
        u = unary_union([F05.vaggband(w, G["E"] + I.KI, G["vagg"])[j] for w in G["vagg"]]).intersection(poly.buffer(1))
        for p in getattr(u, "geoms", [u]):
            if p.area > 1:
                ax.add_patch(Polygon(list(p.exterior.coords), closed=True, fc=fc, ec=INK, lw=lw, zorder=z))
                for h in p.interiors:
                    ax.add_patch(Polygon(list(h.coords), closed=True, fc="none", ec=INK, lw=lw, zorder=z))


def _etiketter(ax, poly):
    cx, cy = poly.centroid.coords[0]
    for i, w in enumerate(G["vagg"], 1):
        ax_, c, a, b = w[:4]
        m = (a + b) / 2
        if ax_ == "h":
            x, y, rot = m, c + (330 if c < cy else -330), 0
        else:
            x, y, rot = c + (330 if c < cx else -330), m, 90
        if b - a < 900:
            rot = 0
        x, y = {"V13": (8560, 560), "V17": (8730, 960), "V8": (9340, 1600), "V10": (4820, 560),
                "V11": (6210, 560), "V12": (7695, 560), "V16": (9975, 11615)}.get(f"V{i}", (x, y))
        ax.text(x, y, f"V{i}", fontsize=5.6, ha="center", va="center", color="#555", style="italic", rotation=rot,
                zorder=9, path_effects=HALO)


def rita_kallare(path, R, poly):
    """Källaren: väggarna (Kub 350-150), fyllningen mot väggarna och rören."""
    fig, ax = plt.subplots(figsize=(6.0, 6.9))
    ax.add_patch(Polygon(list(poly.exterior.coords), closed=True, fc=BETONG, ec=INK, lw=0.7, zorder=1))
    mk = SPoly(G["mark"]).buffer(I.KI, join_style=2).difference(poly)
    for g in getattr(mk, "geoms", [mk]):
        ax.add_patch(Polygon(list(g.exterior.coords), closed=True, fc=MARKF, ec=INK, lw=0.5, hatch="..", zorder=1))
    ax.text(2100, 12900, "plattan på mark\n(plan 1, K-05)", ha="center", fontsize=6.5, zorder=9, path_effects=HALO)
    _vaggar(ax, poly)
    _etiketter(ax, poly)
    for i, (x, y) in enumerate(G["pelare"], 1):
        ax.add_patch(Rectangle((x - 60, y - 60), 120, 120, fc=STAL, ec="white", lw=0.3, zorder=8))
        ax.text(x + 120, y + 100, f"P{i}", fontsize=5.4, zorder=9, path_effects=HALO)
    for v in R["vaggar"]:
        if max(v["fyll"]) <= 0:
            continue
        ax_, c, a, b = v["ax"], v["c"], v["a"], v["b"]
        if ax_ == "h":
            s = 1 if not poly.contains(Point((a + b) / 2, c + 400)) else -1
            p0, p1 = (a, c + s * 260), (b, c + s * 260)
            tx, ty, rot = (a + b) / 2, c + s * 520, 0
        else:
            s = 1 if not poly.contains(Point(c + 400, (a + b) / 2)) else -1
            p0, p1 = (c + s * 260, a), (c + s * 260, b)
            tx, ty, rot = c + s * 560, (a + b) / 2, 90
        col = ROD if v["platta"] else BRUN
        # kapa linjen där den möter en annan väggs fyllning (inåtgående hörn utanför källaren)
        seg = LineString([p0, p1]).difference(poly.buffer(60, join_style=2))
        for g in getattr(seg, "geoms", [seg]):
            if g.length > 1:
                ax.plot(*g.xy, color=col, lw=2.2, solid_capstyle="butt", zorder=5)
        h0, h1 = v["fyll"]
        nd = lambda h: 1 if abs(h - round(h, 1)) < 1e-9 else 2
        txt = sv(h0, nd(h0)) + " m" if abs(h0 - h1) < 1e-6 else f"{sv(h0, nd(h0))} → {sv(h1, nd(h1))} m"
        ax.text(tx, ty, txt, ha="center", va="center", fontsize=6.0, rotation=rot, color="#6b5320" if not v["platta"]
                else ROD, zorder=9, path_effects=HALO)
    ax.text(6900, -1000, "fasad med öppningar: fyllning under fönstren", ha="center", fontsize=6.5)
    items = [(Rectangle((0, 0), 1, 1, fc=KARNA, ec=INK, lw=0.35), "Kub 350-150: betongkärna 150"),
             (Rectangle((0, 0), 1, 1, fc=EPS, ec=INK, lw=0.35), "cellplast 100 på var sida"),
             (plt.Line2D([0], [0], color=BRUN, lw=2.2), "fyllning mot väggen (höjd över bottenplattan)"),
             (plt.Line2D([0], [0], color=ROD, lw=2.2), "fyllning före mellanbjälklaget (V3, V20)"),
             (Rectangle((0, 0), 1, 1, fc=STAL, ec="none"), "rör P1–P19 (K-05)")]
    ax.legend([i for i, _ in items], [t for _, t in items], loc="upper center", bbox_to_anchor=(0.5, 0.0), ncol=2,
              frameon=False, fontsize=6.4, handlelength=1.8)
    ax.set_xlim(-700, 14500); ax.set_ylim(-1200, 16300)
    ax.set_aspect("equal"); ax.axis("off")
    fig.savefig(path, bbox_inches="tight", pad_inches=0.02)
    plt.close(fig)


def rita_bottenplatta(path, R, poly, kant, inre, plint_b):
    """Armeringsritning för bottenplattan (utförandet i indata.UTFORANDEN)."""
    fig, ax = plt.subplots(figsize=(6.0, 6.9))
    ax.add_patch(Polygon(list(poly.exterior.coords), closed=True, fc=EPSF, ec=INK, lw=0.8, zorder=1))
    for g in (kant, inre):
        for p in getattr(g, "geoms", [g]):
            ax.add_patch(Polygon(list(p.exterior.coords), closed=True, fc="#d7d3cb", ec=INK, lw=0.4, hatch="////",
                                 zorder=2))
            for h in p.interiors:
                ax.add_patch(Polygon(list(h.coords), closed=True, fc=EPSF, ec=INK, lw=0.4, zorder=2))
    import modell06 as M
    for (namn, x, y, bx, by, antal), b in zip(M.ROR, plint_b):        # plinten centrerad under stödet (P7: två rör)
        ax.add_patch(Rectangle((x - b / 2, y - b / 2), b, b, fc="#e2bdb3", ec=INK, lw=0.5, zorder=3))
        fb = 200 + (bx - 80)                                            # fotplåt 200 × 200, vid två rör 280 × 200
        ax.add_patch(Rectangle((x - fb / 2, y - 100), fb, 200, fc=STAL, ec="none", zorder=4))
        ax.text(x, y - b / 2 - 90, f"{namn} {sv(b)}", ha="center", va="top", fontsize=5.3, zorder=9, path_effects=HALO)
    for b, bis in F05.inatgaende_horn(list(poly.exterior.coords)[:-1]):
        t = np.array([-bis[1], bis[0]])
        for off in (150, 250):
            c = b + bis * off
            p0, p1 = c - t * 600, c + t * 600
            ax.plot([p0[0], p1[0]], [p0[1], p1[1]], color=FRI, lw=0.9, zorder=8, solid_capstyle="butt")
    ax.add_patch(Polygon(list(M.ytterkontur().exterior.coords), closed=True, fc="none", ec=INK, lw=0.5, ls="--",
                         zorder=5))
    for x0, y0, x1, y1 in I.EPS_ZON:                    # det undre skiktet i den starkare kvaliteten
        ax.add_patch(Rectangle((x0, y0), x1 - x0, y1 - y0, fc="none", ec=BLA, lw=1.0, ls=(0, (3, 1.5)), zorder=7))
    items = [(Rectangle((0, 0), 1, 1, fc="#d7d3cb", ec=INK, lw=0.4, hatch="////"),
              "kantbalk och balk under innervägg, 450 bred"),
             (plt.Line2D([0], [0], color=INK, lw=0.5, ls="--"), "L-elementens ytterkant, väggarnas ytterliv"),
             (Rectangle((0, 0), 1, 1, fc="#e2bdb3", ec=INK, lw=0.5), "plint under rör (sida i mm)"),
             (plt.Line2D([0], [0], color=FRI, lw=0.9), "2 Ø10, L = 1,2 m, överkant, inåtgående hörn"),
             (Rectangle((0, 0), 1, 1, fc=EPSF, ec=INK, lw=0.5), "platta 100 mm på cellplast"),
             (Rectangle((0, 0), 1, 1, fc="none", ec=BLA, lw=1.0, ls=(0, (3, 1.5))),
              f"det undre skiktet {I.EPS_STARK} i stället för {I.EPS_UNDRE}, {sv(I.EPS_ZON_SIDA / 1000, 1)} × "
              f"{sv(I.EPS_ZON_SIDA / 1000, 1)} m")]
    ax.legend([i for i, _ in items], [t for _, t in items], loc="upper center", bbox_to_anchor=(0.5, 0.0), ncol=2,
              frameon=False, fontsize=6.4, handlelength=1.8, handleheight=1.0)
    ax.set_xlim(-400, 14300); ax.set_ylim(-500, 12900)
    ax.set_aspect("equal"); ax.axis("off")
    fig.savefig(path, bbox_inches="tight", pad_inches=0.02)
    plt.close(fig)


def rita_tryck(path, P_xy, tri, p, w, poly, tjock, p_max=None, w_niv=None):
    """Cellplastens tryck (brottgräns, omhyllande) och långtidssättning (kvasipermanent)."""
    fig, axs = plt.subplots(1, 2, figsize=(6.4, 3.6))
    T = Triangulation(P_xy[:, 0], P_xy[:, 1], tri)
    pn = np.arange(0, (p_max or 85) + 1, 5)
    wn = w_niv if w_niv is not None else np.arange(0.6, 1.75, 0.1)
    for ax, z, lev, cm, titel in ((axs[0], p, pn, "YlOrBr", "Tryck mot cellplasten, brottgräns (kPa)"),
                                  (axs[1], w, wn, "Blues", "Sättning, långtid (mm)")):
        cs = ax.tricontourf(T, z, levels=lev, cmap=cm, extend="max")
        ax.add_patch(Polygon(list(poly.exterior.coords), closed=True, fc="none", ec=INK, lw=0.6))
        for g in getattr(tjock, "geoms", [tjock]):
            ax.add_patch(Polygon(list(g.exterior.coords), closed=True, fc="none", ec="#555", lw=0.25))
            for h in g.interiors:
                ax.add_patch(Polygon(list(h.coords), closed=True, fc="none", ec="#555", lw=0.25))
        cb = fig.colorbar(cs, ax=ax, orientation="horizontal", fraction=0.05, pad=0.02, aspect=30)
        cb.ax.tick_params(labelsize=6)
        cb.set_label(titel, fontsize=6.5)
        ax.set_aspect("equal"); ax.axis("off")
        ax.set_xlim(-300, 14100); ax.set_ylim(-300, 12900)
    fig.savefig(path, bbox_inches="tight", pad_inches=0.02)
    plt.close(fig)


def rita_jordtryck(path, kurvor):
    """Vänster: horisontaltrycket mot en vägg med 2,0 m fyllning (vilojordtryck, packningstryck, dimensionerande).
    Höger: momentet i den lodräta strimlan och bärförmågan med Ø10 s300 och Ø10 s200."""
    fig, (a1, a2) = plt.subplots(1, 2, figsize=(6.2, 3.1), gridspec_kw=dict(width_ratios=(1, 1.15), wspace=0.35))
    y, k0, komp, dim = kurvor["y"], kurvor["K0"], kurvor["komp"], kurvor["p_d"]
    hf = kurvor["hf"]
    a1.fill_betweenx(y, 0, dim, color="#efe6d2", lw=0)
    a1.plot(k0, y, color=BRUN, lw=0.9, ls="--", label="vilojordtryck $K_0 \\gamma z$")
    a1.plot(komp, y, color=BLA, lw=1.1, label="med packningstrycket")
    a1.plot(dim, y, color=INK, lw=0.9, label="dimensionerande, 6.10a")
    a1.axhline(hf, color="#888", lw=0.5, ls=":")
    a1.text(1, hf + 0.03, f"markyta, {sv(hf, 1)} m", fontsize=6, color="#555", va="bottom")
    a1.set_xlim(0, max(dim) * 1.15); a1.set_ylim(0, 3.0)
    a1.set_xlabel("Tryck (kPa)", fontsize=7); a1.set_ylabel("Höjd över bottenplattan (m)", fontsize=7)
    a1.legend(fontsize=5.8, frameon=False, loc="upper right")
    ym, M = kurvor["ym"], kurvor["M"]
    a2.plot(M, ym, color=INK, lw=1.1, label="$M_{Ed}$, jordtryck och lasterna över väggen")
    for MR, lab, ls in kurvor["MRd"]:
        a2.axvline(MR, color=ROD if "300" in lab else BLA, lw=0.8, ls=ls, label=lab)
    a2.set_xlim(0, max(r[0] for r in kurvor["MRd"]) * 1.1); a2.set_ylim(0, 3.0)
    a2.axhline(kurvor["Ls"], color="#888", lw=0.5, ls=":")
    a2.text(0.3, kurvor["Ls"] + 0.03, "mellanbjälklagets mittplan", fontsize=6, color="#555", va="bottom")
    a2.set_xlabel("Moment (kNm/m), drag i insidan", fontsize=7)
    a2.legend(fontsize=5.8, frameon=False, loc="upper right")
    for a in (a1, a2):
        a.tick_params(labelsize=6.5)
        for sp in ("top", "right"):
            a.spines[sp].set_visible(False)
    fig.savefig(path, bbox_inches="tight", pad_inches=0.02)
    plt.close(fig)


def rita_hardning(path, fck_t, mognad, krav, frys, temp=(5, 10, 15, 20)):
    """Betongens hållfasthet f_ck(t) mot kalenderdygn vid olika medeltemperatur (N- och R-cement) med kravet för
    återfyllning och frysgränsen."""
    fig, ax = plt.subplots(figsize=(6.0, 2.8))
    dagar = np.linspace(0.5, 21, 300)
    farg = dict(zip(temp, ("#2c4a6e", "#5d7fa6", "#c0796a", "#8a3b2e")))
    for T in temp:
        for c, s, ls in (("N", 0.25, "-"), ("R", 0.20, "--")):
            f = [fck_t(d * mognad(T), s=s) for d in dagar]
            ax.plot(dagar, f, color=farg[T], lw=1.0, ls=ls, label=f"{sv(T)} °C" if c == "N" else None)
    ax.axhline(krav, color=INK, lw=0.8)
    ax.text(20.8, krav + 0.4, f"återfyllning: $f_{{ck}}(t)$ ≥ {sv(krav)} MPa", ha="right", va="bottom", fontsize=6.3)
    ax.axhline(frys, color="#888", lw=0.6, ls=":")
    ax.text(20.8, frys + 0.4, f"får frysa: {sv(frys)} MPa", ha="right", va="bottom", fontsize=6.3, color="#555")
    ax.set_xlim(0, 21); ax.set_ylim(0, 31)
    ax.set_xticks(range(0, 22, 3))
    ax.set_xlabel("Dygn efter gjutning, konstant medeltemperatur", fontsize=7)
    ax.set_ylabel("$f_{ck}(t)$ (MPa)", fontsize=7)
    ax.tick_params(labelsize=6.5)
    h, l = ax.get_legend_handles_labels()
    h += [plt.Line2D([0], [0], color="#666", lw=1.0), plt.Line2D([0], [0], color="#666", lw=1.0, ls="--")]
    l += ["cement klass N", "cement klass R"]
    ax.legend(h, l, fontsize=6.0, frameon=False, loc="upper center", ncol=6, bbox_to_anchor=(0.5, -0.2))
    for sp in ("top", "right"):
        ax.spines[sp].set_visible(False)
    fig.savefig(path, bbox_inches="tight", pad_inches=0.02)
    plt.close(fig)
