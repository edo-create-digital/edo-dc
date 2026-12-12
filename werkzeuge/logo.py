#!/usr/bin/env python3
"""Zeichnet das Logo von edo-dc als SVG (1024 x 1024).

Motiv: eine Zielscheibe aus Ringen in den edo-Farben (Apricot-Verlauf,
Sand, Tinte), schräg angeschnitten, mit einem Dart, der im Bull steckt.
Keine Schrift; die Grafik ist selbst erstellt.

Aufruf im Hauptordner des Repos: python3 werkzeuge/logo.py
Schreibt nach design/logo/:
  logo.svg           randlos, für iOS/Linux/Vorschau
  logo-sicher.svg    Motiv verkleinert für Android „adaptive icon“
  logo-rund.svg      freigestellt (rund, durchsichtig), für die App selbst
  logo-1024.png, logo-rund-512.png   Vorschauen (rsvg-convert)

In das Flutter-Projekt einbauen (alle Größen, Android und Linux):
  python3 <edo-brand-assets>/werkzeuge/einbauen.py . design/logo/logo.svg \
      design/logo/logo-sicher.svg --hintergrund '#1E1A17'
"""
import subprocess
import sys
from pathlib import Path

N = 1024
HELL, ORANGE, ROT = '#FFB347', '#FF7A2F', '#E8452C'
SAND, TINTE, PFIRSICH, GRUEN = '#FFF7EF', '#1E1A17', '#FFE0BD', '#5B9A2E'

DEFS = (
    f'<linearGradient id="apricot" x1="0" y1="0" x2="1" y2="1">'
    f'<stop offset="0" stop-color="{HELL}"/><stop offset=".55" stop-color="{ORANGE}"/>'
    f'<stop offset="1" stop-color="{ROT}"/></linearGradient>'
)


def scheibe():
    """Zielscheibe um (0,0), Radius 330."""
    ringe = [(330, 'url(#apricot)'), (268, SAND), (214, TINTE), (164, 'url(#apricot)'),
             (112, SAND), (64, TINTE), (30, ROT)]
    return ''.join(f'<circle r="{r}" fill="{f}"/>' for r, f in ringe)


def dart():
    """Dart von rechts oben, Spitze im Bull (0,0)."""
    return (
        '<g transform="rotate(-40)">'
        f'<path d="M6,0 L170,0" stroke="{SAND}" stroke-width="18" stroke-linecap="round"/>'
        f'<path d="M170,0 L330,0" stroke="{TINTE}" stroke-width="60" stroke-linecap="round"/>'
        f'<path d="M170,0 L330,0" stroke="{SAND}" stroke-width="44" stroke-linecap="round"/>'
        f'<path d="M200,0 L300,0" stroke="{ORANGE}" stroke-width="18" stroke-linecap="round"/>'
        f'<path d="M330,0 L410,0" stroke="{SAND}" stroke-width="18" stroke-linecap="round"/>'
        f'<path d="M390,0 L440,-80 L530,-80 L480,0 L530,80 L440,80 Z" fill="url(#apricot)" '
        f'stroke="{SAND}" stroke-width="18" stroke-linejoin="round"/>'
        '</g>'
    )


def motiv(k):
    # Scheibe leicht nach links unten, damit der Dart Platz hat.
    return f'<g transform="translate({N * .44} {N * .56}) scale({k})">{scheibe()}{dart()}</g>'


def svg(inhalt):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {N} {N}" width="{N}" height="{N}">'
            f'<defs>{DEFS}</defs>{inhalt}</svg>\n')


def voll(k=1.0):
    return svg(f'<rect width="{N}" height="{N}" fill="{TINTE}"/>{motiv(k)}')


def rund():
    """Freigestellt: Tinten-Kreis mit Motiv, Rest durchsichtig."""
    return svg(f'<circle cx="{N / 2}" cy="{N / 2}" r="{N / 2}" fill="{TINTE}"/>{motiv(.9)}')


if __name__ == '__main__':
    ziel = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / 'design/logo'
    ziel.mkdir(parents=True, exist_ok=True)
    (ziel / 'logo.svg').write_text(voll())
    (ziel / 'logo-sicher.svg').write_text(voll(k=.68))
    (ziel / 'logo-rund.svg').write_text(rund())
    for name, groesse in (('logo', 1024), ('logo-rund', 512)):
        subprocess.run(['rsvg-convert', '-w', str(groesse), '-h', str(groesse), str(ziel / f'{name}.svg'),
                        '-o', str(ziel / f'{name}-{groesse}.png')], check=True)
    print('ok')
