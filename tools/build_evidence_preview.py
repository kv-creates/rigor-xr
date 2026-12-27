#!/usr/bin/env python3
"""Build source-faithful RIGOR evidence preview graphics and a PDF contact report.

This script reads only the committed experiment/catalogue CSV files. It does not
synthesize sensor readings. The NIST curve is explicitly a calculated curve
from the published Arrhenius fit, with the NIST fit-derived table shown apart.
"""
from __future__ import annotations

import csv
import math
import os
from pathlib import Path
from typing import Iterable

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import mm
from reportlab.platypus import Image, PageBreak, Paragraph, SimpleDocTemplate, Spacer


ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data" / "experimental"
OUT = Path(os.environ.get("RIGOR_PREVIEW_OUT", ROOT / "artifacts" / "preview"))
OUT.mkdir(parents=True, exist_ok=True)


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open("r", newline="", encoding="utf-8-sig") as handle:
        return list(csv.DictReader(handle))


def float_value(row: dict[str, str], key: str) -> float | None:
    try:
        value = float(row[key])
        return value if math.isfinite(value) else None
    except (KeyError, TypeError, ValueError):
        return None


def save(fig: plt.Figure, filename: str) -> Path:
    fig.tight_layout()
    target = OUT / filename
    fig.savefig(target, dpi=170, bbox_inches="tight")
    plt.close(fig)
    return target


def pendulum_preview() -> Path:
    rows = read_csv(DATA / "pendulum" / "len1_cond1_1.csv")
    rows = rows[::5]
    time = [float_value(r, "time") for r in rows]
    angle = [float_value(r, "angle") for r in rows]
    pairs = [(x, math.degrees(y)) for x, y in zip(time, angle) if x is not None and y is not None]
    fig, ax = plt.subplots(figsize=(12, 5.5))
    ax.plot([p[0] for p in pairs], [p[1] for p in pairs], linewidth=1.4)
    ax.set_title("Pendulum — PASCO rotary sensor reference trace")
    ax.set_xlabel("Time (s)")
    ax.set_ylabel("Measured angle (degrees)")
    ax.grid(True, alpha=0.25)
    ax.text(0.01, 0.02, "Measured source CSV: Enze Xu et al. / Damped Pendulum Dataset / Apache-2.0. Display uses every 5th source row.", transform=ax.transAxes, fontsize=8)
    return save(fig, "01-pendulum-measured-source.png")


def beam_preview() -> Path:
    rows = read_csv(DATA / "beam" / "cantilever_acceleration_downsampled.csv")[::2]
    pairs = [(float_value(r, "time_s"), float_value(r, "acceleration_m_s2")) for r in rows]
    pairs = [(x, y) for x, y in pairs if x is not None and y is not None]
    fig, ax = plt.subplots(figsize=(12, 5.5))
    ax.plot([p[0] for p in pairs], [p[1] for p in pairs], linewidth=0.8)
    ax.set_title("Cantilever beam — measured free-vibration acceleration")
    ax.set_xlabel("Time (s)")
    ax.set_ylabel("Acceleration (m/s²)")
    ax.grid(True, alpha=0.25)
    ax.text(0.01, 0.02, "ARTS Laboratory source; CC BY-SA 4.0. This is a cantilever acceleration record, not validation of the separate simply-supported static beam equation.", transform=ax.transAxes, fontsize=8)
    return save(fig, "02-cantilever-measured-source.png")


def chemistry_preview() -> Path:
    rows = read_csv(DATA / "chemistry" / "nist_2008_bentz_striebel_rate_table.csv")
    observed = [(float_value(r, "temperature_k"), float_value(r, "rate_constant_s-1")) for r in rows]
    observed = [(x, y) for x, y in observed if x is not None and y is not None]
    temps = [1250.0 + i * 2.0 for i in range(201)]
    a = 2.8e14
    ea = 309049.0
    gas_constant = 8.314462618
    fitted = [a * math.exp(-ea / (gas_constant * t)) for t in temps]
    fig, ax = plt.subplots(figsize=(12, 5.5))
    ax.plot(temps, fitted, label="Arrhenius expression calculated from NIST experimental fit", linewidth=2.0)
    ax.scatter([p[0] for p in observed], [p[1] for p in observed], label="NIST table values (calculated from the fit)", zorder=3)
    ax.set_title("Acetaldehyde thermal decomposition — NIST shock-tube kinetics")
    ax.set_xlabel("Temperature (K)")
    ax.set_ylabel("Rate constant (s⁻¹)")
    ax.grid(True, alpha=0.25)
    ax.legend()
    ax.text(0.01, 0.02, "NIST record 2008BEN/STR6120-6124:2. NIST tabular values are fit-derived, not independent raw detector readings.", transform=ax.transAxes, fontsize=8)
    return save(fig, "03-nist-kinetics-fit-and-table.png")


def diffusion_preview() -> Path:
    rows = read_csv(DATA / "diffusion" / "measured_alexa647_coefficients.csv")
    x = [float_value(r, "glycerol_wt_percent") for r in rows]
    y = [float_value(r, "diffusion_coefficient_um2_s") for r in rows]
    err = [float_value(r, "uncertainty_um2_s") for r in rows]
    points = [(a, b, c) for a, b, c in zip(x, y, err) if a is not None and b is not None and c is not None]
    fig, ax = plt.subplots(figsize=(10, 5.5))
    ax.errorbar([p[0] for p in points], [p[1] for p in points], yerr=[p[2] for p in points], marker="o", capsize=6, linewidth=1.7)
    ax.set_title("Alexa 647 — published measured diffusion coefficients")
    ax.set_xlabel("Glycerol concentration (wt%)")
    ax.set_ylabel("Measured diffusion coefficient (µm²/s)")
    ax.grid(True, alpha=0.25)
    ax.text(0.01, 0.02, "Bathe-Peters et al. (2020), Table 1, Data in Brief 29, 105063 / CC BY 4.0. Error bars are source-reported standard deviations.", transform=ax.transAxes, fontsize=8)
    return save(fig, "04-alexa647-measured-diffusion.png")


def climate_preview() -> Path:
    mlo = read_csv(DATA / "environment" / "noaa_mlo_monthly_co2.csv")
    global_rows = read_csv(DATA / "environment" / "noaa_global_monthly_co2.csv")
    def series(rows: list[dict[str, str]], value_key: str) -> tuple[list[float], list[float]]:
        pairs = [(float_value(r, "Decimal Date"), float_value(r, value_key)) for r in rows]
        pairs = [(x, y) for x, y in pairs if x is not None and y is not None and y > 0.0]
        return [p[0] for p in pairs], [p[1] for p in pairs]
    mx, my = series(mlo, "Average")
    tx, ty = series(mlo, "Trend")
    gx, gy = series(global_rows, "Average")
    fig, ax = plt.subplots(figsize=(12, 5.8))
    ax.plot(mx, my, label="NOAA Mauna Loa monthly mean")
    ax.plot(tx, ty, label="NOAA Mauna Loa deseasonalized trend")
    ax.plot(gx, gy, label="NOAA global marine-surface monthly mean")
    ax.set_title("Atmospheric CO₂ — NOAA observational records")
    ax.set_xlabel("Decimal year")
    ax.set_ylabel("CO₂ dry-air mole fraction (ppm)")
    ax.grid(True, alpha=0.25)
    ax.legend()
    ax.text(0.01, 0.02, "Source: NOAA Global Monitoring Laboratory. Station, provider-processed trend and global marine mean are separate series; this is not a forecast.", transform=ax.transAxes, fontsize=8)
    return save(fig, "05-noaa-atmospheric-co2.png")


def earthquake_preview() -> Path:
    rows = read_csv(DATA / "geoscience" / "usgs_world_m6_plus_since_1900.csv")
    points = []
    for row in rows:
        lat, lon, mag = (float_value(row, key) for key in ("latitude", "longitude", "magnitude"))
        if lat is not None and lon is not None and mag is not None:
            points.append((lon, lat, mag))
    fig, ax = plt.subplots(figsize=(12, 6.2))
    scatter = ax.scatter([p[0] for p in points], [p[1] for p in points], c=[p[2] for p in points], s=7, alpha=0.65)
    fig.colorbar(scatter, ax=ax, label="Catalogue magnitude")
    ax.set_xlim(-180, 180)
    ax.set_ylim(-90, 90)
    ax.set_xlabel("Longitude (degrees)")
    ax.set_ylabel("Latitude (degrees)")
    ax.set_title("Global earthquake catalogue — 14,477 source events, magnitude 6+")
    ax.grid(True, alpha=0.2)
    ax.text(0.01, 0.02, "Live Atlas USGS ComCat-derived source snapshot, 29 Oct 2026 / CC BY 4.0. Catalogue exploration, not a prediction or hazard forecast.", transform=ax.transAxes, fontsize=8)
    return save(fig, "06-usgs-global-earthquake-catalogue.png")


def hydraulics_preview() -> Path:
    rows = read_csv(DATA / "hydraulics" / "openflume_piv_speed_profiles.csv")
    codes = [9, 13, 17, 22, 27, 33, 40]
    fig, axes = plt.subplots(2, 4, figsize=(15, 7.5), sharey=True)
    for ax, code in zip(axes.flat, codes):
        selected = [r for r in rows if int(r["gate_condition_code"]) == code]
        x = [int(r["profile_sample_index"]) for r in selected]
        y = [float(r["mean_horizontal_velocity_cm_s"]) for r in selected]
        e = [float(r["standard_deviation_cm_s"]) for r in selected]
        ax.errorbar(x, y, yerr=e, linewidth=1.2, capsize=2, marker=".")
        ax.set_title("Source condition " + str(code).zfill(2))
        ax.set_xlabel("Source row order")
        ax.grid(True, alpha=0.25)
    axes[0, 0].set_ylabel("Horizontal velocity (cm/s)")
    axes[1, 0].set_ylabel("Horizontal velocity (cm/s)")
    axes.flat[-1].axis("off")
    fig.suptitle("OpenFlume — measured PIV velocity profiles and source standard deviations")
    fig.text(0.02, 0.01, "Brown University Harris Lab OpenFlume / CC BY-SA 4.0. Source has no physical coordinate column; x is sample order, not channel depth or wall distance.", fontsize=9)
    return save(fig, "07-openflume-measured-piv-profiles.png")


def exoplanet_preview() -> Path:
    rows = read_csv(DATA / "astronomy" / "nasa_pscomppars_2026-11-03.csv")
    selected = []
    method_counts: dict[str, int] = {}
    for row in rows:
        radius = float_value(row, "pl_rade")
        period = float_value(row, "pl_orbper")
        year = float_value(row, "disc_year")
        method = row.get("discoverymethod", "Unknown").strip().strip('"') or "Unknown"
        if radius is None or period is None or year is None or radius <= 0 or period <= 0:
            continue
        selected.append((math.log10(period), radius, method))
        method_counts[method] = method_counts.get(method, 0) + 1
    fig, ax = plt.subplots(figsize=(12, 6.2))
    methods = sorted(method_counts, key=lambda m: method_counts[m], reverse=True)
    cmap = plt.get_cmap("tab10")
    for index, method in enumerate(methods[:9]):
        points = [p for p in selected if p[2] == method]
        if not points:
            continue
        ax.scatter([p[0] for p in points], [p[1] for p in points], s=10, alpha=0.62,
                   color=cmap(index), label=f"{method} (n={len(points):,})")
    ax.set_title("NASA Exoplanet Archive — confirmed planet population")
    ax.set_xlabel("log10 orbital period (days)")
    ax.set_ylabel("Planet radius (Earth radii)")
    ax.set_ylim(bottom=0)
    ax.grid(True, alpha=0.22)
    ax.legend(loc="upper left", fontsize=8, ncol=2)
    ax.text(0.01, 0.02, "PSCompPars snapshot 03 Nov 2026. Radius/period are archive composite parameters; a row may combine literature references. Catalogue population view, not an orbital simulation.", transform=ax.transAxes, fontsize=8)
    return save(fig, "08-nasa-confirmed-exoplanet-population.png")


def battery_ocv_preview() -> Path:
    charge_path = DATA / "electrochemistry" / "ocv_relaxation_24h__24h_charge_apr.csv"
    discharge_path = DATA / "electrochemistry" / "ocv_relaxation_24h__24h_discharge_apr.csv"
    charge = read_csv(charge_path)
    discharge = read_csv(discharge_path)
    time_charge = [float_value(r, "Timestamp [h]") for r in charge]
    charge_voltage = [float_value(r, "BATT_001_OCV_V_80-SOC") for r in charge]
    time_discharge = [float_value(r, "Timestamp [h]") for r in discharge]
    discharge_voltage = [float_value(r, "BATT_001_OCV_V_80-SOC") for r in discharge]
    charge_points = [(x, y) for x, y in zip(time_charge, charge_voltage) if x is not None and y is not None]
    discharge_points = [(x, y) for x, y in zip(time_discharge, discharge_voltage) if x is not None and y is not None]
    fig, ax = plt.subplots(figsize=(12, 5.8))
    ax.plot([p[0] for p in charge_points], [p[1] for p in charge_points], label="After charge conditioning — measured source trace", linewidth=1.6)
    ax.plot([p[0] for p in discharge_points], [p[1] for p in discharge_points], label="After discharge conditioning — measured source trace", linewidth=1.6)
    ax.set_title("LiFePO4 BATT_001 — 80% SOC, 24-hour measured OCV relaxation")
    ax.set_xlabel("Time after source/load disconnection (h)")
    ax.set_ylabel("Open-circuit voltage (V)")
    ax.grid(True, alpha=0.25)
    ax.legend()
    ax.text(0.01, 0.02, "Voicila et al. (2026), IEEE DataPort DOI 10.21227/651q-8v82 / CC BY 4.0. Both traces are source measurements at 60-second intervals; no interpolation.", transform=ax.transAxes, fontsize=8)
    return save(fig, "09-battery-apr-ocv-charge-discharge.png")


def battery_chemistry_preview() -> Path:
    cells = [
        ("APR / LiFePO4", "apr", "BATT_001"),
        ("BSE / LiFePO4", "bse", "BATT_002"),
        ("Samsung / NMC", "sg", "BATT_003"),
        ("LG / LiCoO2", "lg", "BATT_004"),
        ("Shenzhen / LiCoO2", "oem", "BATT_005"),
        ("Liter Energy / LiPo", "li", "BATT_006"),
        ("ARTS Energy / NiCd", "ar", "BATT_007"),
        ("Auchan / NiMH", "au", "BATT_008"),
    ]
    fig, ax = plt.subplots(figsize=(12, 6.0))
    for label, code, cell_id in cells:
        path = DATA / "electrochemistry" / f"ocv_relaxation_24h__24h_charge_{code}.csv"
        rows = read_csv(path)
        column = cell_id + "_OCV_V_100-SOC"
        points = [(float_value(r, "Timestamp [h]"), float_value(r, column)) for r in rows]
        points = [(x, y) for x, y in points if x is not None and y is not None]
        if points:
            ax.plot([p[0] for p in points], [p[1] for p in points], label=label, linewidth=1.3)
    ax.set_title("Eight cells, six chemistries — measured full-charge OCV relaxation")
    ax.set_xlabel("Time after source/load disconnection (h)")
    ax.set_ylabel("Open-circuit voltage (V)")
    ax.grid(True, alpha=0.25)
    ax.legend(loc="best", fontsize=8, ncol=2)
    ax.text(0.01, 0.02, "All curves are original 1-minute source measurements at their source-recorded full-charge condition. Different cell chemistries and nominal voltages are not directly interchangeable.", transform=ax.transAxes, fontsize=8)
    return save(fig, "10-battery-cross-chemistry-ocv.png")


def build_pdf(images: list[Path]) -> Path:
    pdf_path = OUT / "RIGOR-XR-Evidence-Preview-Report.pdf"
    doc = SimpleDocTemplate(str(pdf_path), pagesize=landscape(A4), rightMargin=10*mm, leftMargin=10*mm, topMargin=10*mm, bottomMargin=10*mm)
    styles = getSampleStyleSheet()
    title = ParagraphStyle("RigorTitle", parent=styles["Title"], alignment=TA_CENTER, fontSize=22, leading=28, spaceAfter=10)
    subtitle = ParagraphStyle("RigorSubtitle", parent=styles["Normal"], alignment=TA_CENTER, fontSize=10, leading=14, textColor=colors.HexColor("#526174"))
    caption = ParagraphStyle("RigorCaption", parent=styles["BodyText"], fontSize=9, leading=13, spaceBefore=5)
    story = [
        Spacer(1, 28*mm),
        Paragraph("RIGOR XR", title),
        Paragraph("Scientific Discovery &amp; Reproducibility Lab", subtitle),
        Spacer(1, 10*mm),
        Paragraph("REAL-DATA VISUAL PREVIEW PACK", styles["Heading2"]),
        Paragraph("These charts are generated from the repository's cited, openly reusable source files. They are source-data previews, not application screenshots or synthetic lab measurements.", styles["BodyText"]),
        Spacer(1, 5*mm),
        Paragraph("The chemistry smooth curve is calculated from the published NIST Arrhenius fit; its NIST table markers are fit-derived. Modelled curves and source observations are labelled separately throughout RIGOR.", styles["BodyText"]),
        PageBreak()
    ]
    for i, image_path in enumerate(images):
        story.append(Paragraph(image_path.stem.replace("-", " ").replace("_", " ").title(), styles["Heading2"]))
        story.append(Image(str(image_path), width=275*mm, height=150*mm, kind="proportional"))
        story.append(Paragraph("Source file and licence information is recorded in the matching data/experimental/*/README.md file in the repository. These are static data visualisations for inspection; the app also constructs 3D apparatus and interactive mission controls.", caption))
        if i != len(images)-1:
            story.append(PageBreak())
    doc.build(story)
    return pdf_path


def main() -> None:
    images = [
        pendulum_preview(),
        beam_preview(),
        chemistry_preview(),
        diffusion_preview(),
        climate_preview(),
        earthquake_preview(),
        hydraulics_preview(),
        exoplanet_preview(),
        battery_ocv_preview(),
        battery_chemistry_preview(),
    ]
    report = build_pdf(images)
    readme = OUT / "README.txt"
    readme.write_text(
        "RIGOR XR REAL-DATA PREVIEW PACK\n\n"
        "PNG files are generated from the exact committed CSV/reference files. "
        "The PDF assembles the same ten charts into a visual report. "
        "These are data-preview graphics, not screenshots of the Godot application.\n\n"
        "1. Pendulum: PASCO sensor measurements (Apache-2.0).\n"
        "2. Engineering: ARTS cantilever acceleration measurement (CC BY-SA 4.0).\n"
        "3. Chemistry: NIST acetaldehyde shock-tube fit and NIST fit-derived table (record 2008BEN/STR6120-6124:2).\n"
        "4. Biophysics: measured Alexa 647 diffusion coefficients and source standard deviations (CC BY 4.0).\n"
        "5. Climate: NOAA MLO raw monthly means, NOAA processed trend, and global marine-surface means (CC0).\n"
        "6. Geoscience: USGS ComCat-derived global M6+ event catalogue snapshot (CC BY 4.0).\n"
        "7. Hydraulics: Brown University OpenFlume measured PIV profiles and source standard deviations (CC BY-SA 4.0).\n"
        "8. Astronomy: NASA Exoplanet Archive confirmed-planet population snapshot (03 Nov 2026).\n"
        "9. Electrochemistry: measured APR LiFePO4 charge/discharge OCV relaxation at 80% SOC (CC BY 4.0).\n"
        "10. Electrochemistry: full-charge OCV relaxation measurements across eight cells and six chemistries (CC BY 4.0).\n\n"
        "See the repository's data/experimental/*/README.md and THIRD_PARTY_NOTICES.md for full provenance and licence terms.\n",
        encoding="utf-8"
    )
    print("Created evidence preview files:")
    for path in images + [report, readme]:
        print(f"{path}: {path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
