#!/usr/bin/env python3
"""
analyze_results.py - Genera tablas comparativas a partir de results/metrics.csv.

Uso:
    python scripts/analyze_results.py        (desde la raiz del proyecto)
    python analyze_results.py                (desde scripts/)
"""

import csv
import sys
from pathlib import Path
from collections import defaultdict

# ─── Rutas ────────────────────────────────────────────────────────────────────

ROOT        = Path(__file__).resolve().parent.parent
METRICS_CSV = ROOT / "results" / "metrics.csv"

# Orden canónico de los problemas
ORDEN_PROBLEMAS = [
    "p01_arranque_batch",
    "p02_extraccion_producto",
    "p03_fin_batch_normal",
    "p04_parada_ordenada",
    "p05_perdida_vacio",
    "p06_ciclo_completado",
]

ETIQUETAS = {
    "p01_arranque_batch":      "P01 Arranque batch",
    "p02_extraccion_producto": "P02 Extraccion producto",
    "p03_fin_batch_normal":    "P03 Fin batch normal",
    "p04_parada_ordenada":     "P04 Parada ordenada",
    "p05_perdida_vacio":       "P05 Perdida vacio",
    "p06_ciclo_completado":    "P06 Ciclo completado",
}

SEP  = "=" * 72
SEP2 = "-" * 72


# ─── Lectura del CSV ──────────────────────────────────────────────────────────

def leer_metricas(path: Path) -> list[dict]:
    if not path.exists():
        print(f"ERROR: no se encuentra {path}")
        print("  Ejecuta primero: python scripts/run_experiments.py")
        sys.exit(1)

    filas = []
    with open(path, newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            filas.append({
                "planificador":  row["planificador"],
                "problema":      row["problema"],
                "exito":         row["exito"] == "True",
                "tiempo_s":      float(row["tiempo_s"]),
                "longitud_plan": int(row["longitud_plan"]),
                "timeout":       row["timeout"] == "True",
            })
    return filas


# ─── Organización de datos ────────────────────────────────────────────────────

def organizar(filas: list[dict]):
    """
    Devuelve:
      planificadores  — lista ordenada de planificadores presentes
      datos           — dict[planificador][problema] = fila
    """
    datos = defaultdict(dict)
    for f in filas:
        datos[f["planificador"]][f["problema"]] = f

    # Ordenar planificadores: fastdownward primero si existe
    orden = ["fastdownward", "pyperplan"]
    planificadores = [p for p in orden if p in datos]
    planificadores += [p for p in sorted(datos) if p not in orden]
    return planificadores, datos


# ─── Tablas ───────────────────────────────────────────────────────────────────

def tabla_por_planificador(planificador: str, datos_p: dict):
    """Tabla detallada de un planificador: un problema por fila."""
    print(f"\n  Planificador: {planificador}")
    print(f"  {SEP2}")
    print(f"  {'Problema':<26} {'Estado':>8} {'Tiempo (s)':>11} {'Acciones':>9} {'Timeout':>8}")
    print(f"  {'-'*26} {'-'*8} {'-'*11} {'-'*9} {'-'*8}")

    resueltos = 0
    for prob in ORDEN_PROBLEMAS:
        etiq = ETIQUETAS.get(prob, prob)
        if prob not in datos_p:
            print(f"  {etiq:<26} {'--':>8} {'--':>11} {'--':>9} {'--':>8}")
            continue
        r = datos_p[prob]
        estado = "OK" if r["exito"] else ("TIMEOUT" if r["timeout"] else "FALLO")
        t = f"{r['tiempo_s']:.4f}" if not r["timeout"] else f">{r['tiempo_s']:.0f}"
        acc = str(r["longitud_plan"]) if r["exito"] else "-"
        to  = "Si" if r["timeout"] else "No"
        print(f"  {etiq:<26} {estado:>8} {t:>11} {acc:>9} {to:>8}")
        if r["exito"]:
            resueltos += 1

    total = len(ORDEN_PROBLEMAS)
    print(f"  {SEP2}")
    print(f"  Resueltos: {resueltos}/{total}  |  "
          f"Tasa de exito: {resueltos/total*100:.0f}%")


def tabla_comparativa(planificadores: list[str], datos: dict):
    """
    Tabla cruzada: problema × planificador.
    Columnas: Acciones y Tiempo por planificador.
    Solo se muestra si hay mas de un planificador.
    """
    if len(planificadores) < 2:
        return

    print(f"\n{SEP}")
    print("  Tabla comparativa (acciones / tiempo en segundos)")
    print(SEP)

    # Cabecera dinámica
    col_prob = 26
    col_plan = 20
    header = f"  {'Problema':<{col_prob}}"
    for p in planificadores:
        header += f"  {p:^{col_plan}}"
    print(header)

    subheader = f"  {'':<{col_prob}}"
    for _ in planificadores:
        subheader += f"  {'Acc':>5}  {'Tiempo':>10}   "
    print(subheader)
    print(f"  {'-'*col_prob}" + (f"  {'-'*col_plan}" * len(planificadores)))

    for prob in ORDEN_PROBLEMAS:
        etiq = ETIQUETAS.get(prob, prob)
        fila = f"  {etiq:<{col_prob}}"
        for p in planificadores:
            d = datos[p].get(prob)
            if d is None:
                fila += f"  {'--':>5}  {'--':>10}   "
            elif d["timeout"]:
                fila += f"  {'--':>5}  {'TIMEOUT':>10}   "
            elif not d["exito"]:
                fila += f"  {'--':>5}  {'FALLO':>10}   "
            else:
                fila += f"  {d['longitud_plan']:>5}  {d['tiempo_s']:>10.4f}   "
        print(fila)

    # Comparar longitudes de plan (si ambos resuelven el mismo problema)
    print(f"\n  Diferencias de longitud de plan entre planificadores:")
    alguna = False
    p0, p1 = planificadores[0], planificadores[1]
    for prob in ORDEN_PROBLEMAS:
        d0 = datos[p0].get(prob)
        d1 = datos[p1].get(prob)
        if d0 and d1 and d0["exito"] and d1["exito"]:
            diff = d0["longitud_plan"] - d1["longitud_plan"]
            if diff != 0:
                signo = "+" if diff > 0 else ""
                print(f"  {ETIQUETAS[prob]}: {p0} {signo}{diff} acciones vs {p1}")
                alguna = True
    if not alguna:
        print("  Todos los planes coinciden en longitud.")


def resumen_estadistico(planificadores: list[str], datos: dict):
    """Estadísticas agregadas por planificador."""
    print(f"\n{SEP}")
    print("  Estadisticas por planificador")
    print(SEP)
    print(f"  {'Planificador':<16} {'Resueltos':>10} {'Tasa':>6} "
          f"{'T.medio(s)':>12} {'Acc.media':>10} {'T.total(s)':>12}")
    print(f"  {'-'*16} {'-'*10} {'-'*6} {'-'*12} {'-'*10} {'-'*12}")

    for p in planificadores:
        dp = datos[p]
        total     = len(ORDEN_PROBLEMAS)
        resueltos = sum(1 for r in dp.values() if r["exito"])
        tiempos   = [r["tiempo_s"] for r in dp.values() if r["exito"]]
        acciones  = [r["longitud_plan"] for r in dp.values() if r["exito"]]
        t_medio   = sum(tiempos) / len(tiempos) if tiempos else 0
        acc_media = sum(acciones) / len(acciones) if acciones else 0
        t_total   = sum(r["tiempo_s"] for r in dp.values())
        tasa      = f"{resueltos/total*100:.0f}%"

        print(f"  {p:<16} {resueltos:>5}/{total:<4} {tasa:>6} "
              f"{t_medio:>12.4f} {acc_media:>10.1f} {t_total:>12.4f}")


# ─── Main ─────────────────────────────────────────────────────────────────────

def main():
    filas = leer_metricas(METRICS_CSV)
    planificadores, datos = organizar(filas)

    print(SEP)
    print("  Analisis de resultados - Unidad 300D PDDL")
    print(f"  Fuente: {METRICS_CSV.relative_to(ROOT)}")
    print(f"  Planificadores detectados: {', '.join(planificadores)}")
    print(SEP)

    # Tabla individual por planificador
    for p in planificadores:
        tabla_por_planificador(p, datos[p])

    # Tabla comparativa (solo si hay 2+)
    tabla_comparativa(planificadores, datos)

    # Estadísticas agregadas
    resumen_estadistico(planificadores, datos)

    print(f"\n{SEP}")
    total_filas = len(filas)
    total_ok    = sum(1 for r in filas if r["exito"])
    print(f"  Total de experimentos: {total_filas}  |  Resueltos: {total_ok}  |  "
          f"Tasa global: {total_ok/total_filas*100:.0f}%")
    print(SEP)


if __name__ == "__main__":
    main()
