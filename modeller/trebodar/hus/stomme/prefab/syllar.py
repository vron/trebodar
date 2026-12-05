"""Ytterväggarnas breda syllar (#120): syllen 45 × SYLL_B ligger under reglarna 45 × 95 och sticker 25 mm in under
installationsskiktet, så att betongbulten kommer längre från plattans kant (forankring.py).

Den inre remsan tas bara bort där något annat står på golvet i den (#151): i hörnen den andra ytterväggens syll och
insida (ångbroms, läkt och skivor, så långt som skikten går enligt vagginsida.py; badrummets tjockare), och där en
annan del i stommen står mot väggens insida (de bärande innerväggarnas och stolparnas syllar och reglar). Syllen kapas
alltså med ett urtag där, i samma virke. I hörnet mellan en långsida och en gavel går långsidans skikt fram till
gavelns stomme, så långsidans remsa går hela vägen och gavelns remsa ger plats för den.
"""
from __future__ import annotations

import re
from collections.abc import Iterable
from dataclasses import replace

from modellering import Del, Form, Montage, Placering, box
from modellering.form import i_foraldern, minus, omslutande

from trebodar import skelett as S
from trebodar.hus.invandigt import skikt, vagginsida

_SYLL = re.compile(r"^(\d[A-Z]{2})-S\d+$")
Lada6 = tuple[float, float, float, float, float, float]


def breda() -> frozenset[str]:
    """Ytterväggarna med bred syll: de med reglar 45 × 95 (gavlarna med reglar 45 × 145 har syllen 45 × 145)."""
    return frozenset(k for k, v in S.YTTERVAGGAR.items() if abs(v.tjocklek - S.T_STOMME) < 0.5)


def _delar(m: Montage, p: Placering) -> list[tuple[Montage, int, Placering, Lada6]]:
    ut = []
    for k, i in enumerate(m.barn):
        q = p @ i.placering
        if isinstance(i.barn, Montage):
            ut += _delar(i.barn, q)
        elif isinstance(i.barn, Del):
            b = omslutande(i.barn.form)
            if b is not None:
                ut.append((m, k, q, i_foraldern(b, q)))
    return ut


def _varlden(kod: str, u0: float, u1: float, w0: float, w1: float) -> Lada6:
    """Lådan u0–u1, w0–w1 i väggens system, över syllens höjd, i världen."""
    pl = S.YTTERVAGGAR[kod].placering()
    a, b = pl.punkt((u0, w0, 0.0)), pl.punkt((u1, w1, S.SYLL_H))
    return (min(a[0], b[0]), min(a[1], b[1]), 0.0, max(a[0], b[0]), max(a[1], b[1]), S.SYLL_H)


def _snitt(a: Lada6, b: Lada6) -> Lada6 | None:
    c = (max(a[0], b[0]), max(a[1], b[1]), max(a[2], b[2]), min(a[3], b[3]), min(a[4], b[4]), min(a[5], b[5]))
    return c if c[3] - c[0] > 0.5 and c[4] - c[1] > 0.5 and c[5] - c[2] > 0.5 else None


def _insida(kod: str) -> Lada6:
    """Ytterväggens insida där den står på golvet, i världen: från stommen (den breda syllens remsa ligger under
    väggens egen insida) till insidans yta, så långt som skikten går längs väggen."""
    v = S.YTTERVAGGAR[kod]
    u0, u1 = vagginsida.insidans_u(kod)
    t = S.t_stomme(kod)
    w1 = t + max(skikt.insida_t(kod, min(max(u, 1.0), v.langd - 1.0)) for u in (u0 + 1.0, u1 - 1.0))
    return _varlden(kod, u0, u1, S.SYLL_B if kod in breda() else t, w1)


def _ger_plats_for(kod: str, namn: str, lada: Lada6) -> Lada6:
    """Den del av en annan stomdel som remsan i kod ger plats för: en annan bred syll bara med sin stomdel (utan sin
    remsa) när kod är en långsida och den andra väggen en gavel."""
    t = _SYLL.match(namn)
    if t is None or t.group(1) not in breda() or kod not in S.TAKFALL or t.group(1) in S.TAKFALL:
        return lada
    k2 = t.group(1)
    return _snitt(lada, _varlden(k2, -1e5, 1e5, -1e5, S.t_stomme(k2))) or lada


def urtag(kod: str, remsa: Lada6, andra: Iterable[tuple[str, Lada6]]) -> list[Lada6]:
    """Det som tas ur den breda syllens inre remsa (lådan remsa i världen): de andra ytterväggarnas insida och
    stommens andra delar (namn och låda; inte väggens egna) där de står i den."""
    lador = [_insida(k) for k in S.YTTERVAGGAR if k != kod]
    lador += [_ger_plats_for(kod, n, b) for n, b in andra]
    return [s for b in lador if (s := _snitt(remsa, b))]


def remsan(kod: str, u0: float = -1e5, u1: float = 1e5) -> Lada6:
    """Den breda syllens inre remsa mellan u0 och u1, i världen."""
    return _varlden(kod, u0, u1, S.YTTERVAGGAR[kod].tjocklek, S.SYLL_B + 1.0)


def anpassa(m: Montage) -> None:
    """Kapar den inre remsan av ytterväggarnas breda syllar där något annat står i den."""
    alla = _delar(m, Placering())
    bred = breda()
    for mont, k, p, lada in alla:
        i = mont.barn[k]
        syll = i.barn
        traff = _SYLL.match(i.namn or "")
        if traff is None or traff.group(1) not in bred or not isinstance(syll, Del):
            continue
        kod = traff.group(1)
        remsa = _snitt(lada, remsan(kod))
        if remsa is None:
            continue
        andra = [(n, b) for mont2, k2, _, b in alla if not (n := mont2.barn[k2].namn or "").startswith(kod + "-")]
        ut = urtag(kod, remsa, andra)
        if ut:
            verktyg: list[Form] = [box(a[0] - 0.5, a[3] + 0.5, a[1] - 0.5, a[4] + 0.5, -1.0, S.SYLL_H + 1.0)
                                   .placerad(p.invers()) for a in ut]
            mont.barn[k] = replace(i, barn=replace(syll, form=minus(syll.form, verktyg)))
