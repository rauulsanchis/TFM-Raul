#!/usr/bin/env python3
"""
run_experiments.py - Lanza Fast Downward y Pyperplan sobre los 6 problemas
de la Unidad 300D y registra métricas en results/metrics.csv.

Uso:
    python scripts/run_experiments.py        (desde la raíz del proyecto)
    python run_experiments.py                (desde scripts/)
"""

import csv
import subprocess
import sys
import time
from pathlib import Path

# ─── Rutas ────────────────────────────────────────────────────────────────────

ROOT         = Path(__file__).resolve().parent.parent
DOMAIN       = ROOT / "domain.pddl"
PROBLEMS_DIR = ROOT / "problems"
RESULTS_DIR  = ROOT / "results"
METRICS_CSV  = RESULTS_DIR / "metrics.csv"

TIMEOUT = 60  # segundos máximos por ejecución

PROBLEMS = [
    "p01_arranque_batch.pddl",
    "p02_extraccion_producto.pddl",
    "p03_fin_batch_normal.pddl",
    "p04_parada_ordenada.pddl",
    "p05_perdida_vacio.pddl",
    "p06_ciclo_completado.pddl",
]

CSV_FIELDS = ["planificador", "problema", "exito", "tiempo_s", "longitud_plan", "timeout"]


# ─── Detección de planificadores ──────────────────────────────────────────────

def detectar_pyperplan():
    """Devuelve True si pyperplan está disponible como módulo Python."""
    try:
        r = subprocess.run(
            [sys.executable, "-m", "pyperplan", "--help"],
            capture_output=True, timeout=10
        )
        return True
    except Exception:
        return False


def detectar_fast_downward():
    """
    Localiza el lanzador fast-downward.py en tres sitios, por orden de prioridad:
      1. Comando 'fast-downward' en el PATH (instalación global)
      2. fast-downward.py bundled en el paquete up_fast_downward (pip install up-fast-downward)
      3. fast-downward.py en el paquete downward (pip install downward)
    Devuelve [sys.executable, ruta_script] si lo encuentra, o None.
    """
    # 1. Ejecutable global en PATH
    for candidato in ["fast-downward", "fast_downward"]:
        try:
            r = subprocess.run([candidato, "--version"],
                               capture_output=True, timeout=10)
            if r.returncode == 0:
                return [candidato]
        except (FileNotFoundError, Exception):
            pass

    # 2. Bundled en up_fast_downward (pip install up-fast-downward)
    try:
        import up_fast_downward
        fd_py = Path(up_fast_downward.__file__).parent / "downward" / "fast-downward.py"
        if fd_py.exists():
            return [sys.executable, str(fd_py)]
    except ImportError:
        pass

    # 3. Bundled en downward (pip install downward)
    try:
        import downward
        fd_py = Path(downward.__file__).parent / "fast-downward.py"
        if fd_py.exists():
            return [sys.executable, str(fd_py)]
    except ImportError:
        pass

    return None


# ─── Ejecución de planificadores ──────────────────────────────────────────────

def run_pyperplan(problem_path: Path):
    """
    Ejecuta Pyperplan con A* + heurística hff.
    Devuelve (exito, tiempo_s, longitud_plan, timed_out).
    """
    soln_file = Path(str(problem_path) + ".soln")

    # Eliminar solución previa para evitar lecturas falsas
    if soln_file.exists():
        soln_file.unlink()

    cmd = [
        sys.executable, "-m", "pyperplan",
        "-H", "hff", "-s", "astar",
        str(DOMAIN), str(problem_path),
    ]

    t0 = time.perf_counter()
    try:
        r = subprocess.run(
            cmd, capture_output=True, text=True, timeout=TIMEOUT
        )
        elapsed = round(time.perf_counter() - t0, 4)
    except subprocess.TimeoutExpired:
        return False, TIMEOUT, 0, True

    output = r.stdout + r.stderr
    if "Goal reached" in output and soln_file.exists():
        acciones = [l for l in soln_file.read_text().splitlines() if l.strip()]
        return True, elapsed, len(acciones), False

    return False, elapsed, 0, False


def run_fast_downward(problem_path: Path, fd_cmd: list):
    """
    Ejecuta Fast Downward con A* + heurística LM-Cut.
    Devuelve (exito, tiempo_s, longitud_plan, timed_out).
    """
    sas_plan = ROOT / "sas_plan"
    if sas_plan.exists():
        sas_plan.unlink()

    cmd = fd_cmd + [
        str(DOMAIN), str(problem_path),
        "--search", "astar(lmcut())",
    ]

    t0 = time.perf_counter()
    try:
        r = subprocess.run(
            cmd, capture_output=True, text=True,
            timeout=TIMEOUT, cwd=ROOT
        )
        elapsed = round(time.perf_counter() - t0, 4)
    except subprocess.TimeoutExpired:
        return False, TIMEOUT, 0, True

    output = r.stdout + r.stderr
    if "Solution found" in output and sas_plan.exists():
        acciones = [
            l for l in sas_plan.read_text().splitlines()
            if l.strip() and not l.startswith(";")
        ]
        return True, elapsed, len(acciones), False

    return False, elapsed, 0, False


# ─── Utilidades de presentación ───────────────────────────────────────────────

SEP  = "=" * 64
SEP2 = "-" * 64

def icono(exito, timed_out):
    if timed_out: return "TIMEOUT"
    return "OK" if exito else "FALLO"

def marca(exito, timed_out):
    if timed_out: return "T"
    return "OK" if exito else "--"


# ─── Main ─────────────────────────────────────────────────────────────────────

def main():
    RESULTS_DIR.mkdir(exist_ok=True)

    tiene_pyperplan  = detectar_pyperplan()
    fd_cmd           = detectar_fast_downward()

    print(SEP)
    print("  Experimentos PDDL - Unidad 300D")
    print(SEP)
    print(f"  Pyperplan     : {'disponible' if tiene_pyperplan else 'NO instalado - pip install pyperplan'}")
    print(f"  Fast Downward : {'disponible' if fd_cmd else 'NO instalado - pip install downward'}")
    print(SEP)

    if not tiene_pyperplan and not fd_cmd:
        print("\n  ERROR: no hay ningún planificador disponible. Abortando.")
        sys.exit(1)

    # Construir lista de (nombre, función)
    planificadores = []
    if fd_cmd:
        planificadores.append(("fastdownward", lambda p: run_fast_downward(p, fd_cmd)))
    if tiene_pyperplan:
        planificadores.append(("pyperplan", run_pyperplan))

    resultados = []

    for nombre, run_fn in planificadores:
        print(f"\n  Planificador: {nombre}")
        print(f"  {SEP2}")
        print(f"  {'Problema':<34} {'Estado':>8} {'Tiempo':>9} {'Acciones':>9}")
        print(f"  {'-'*34} {'-'*8} {'-'*9} {'-'*9}")

        for prob_file in PROBLEMS:
            prob_path = PROBLEMS_DIR / prob_file
            prob_id   = prob_file.replace(".pddl", "")

            if not prob_path.exists():
                print(f"  {prob_id:<34} {'NO ENCONTRADO':>8}")
                resultados.append({
                    "planificador": nombre, "problema": prob_id,
                    "exito": False, "tiempo_s": 0.0,
                    "longitud_plan": 0, "timeout": False,
                })
                continue

            exito, tiempo, longitud, timed_out = run_fn(prob_path)
            estado = icono(exito, timed_out)

            print(f"  {prob_id:<34} {estado:>8} {tiempo:>8.4f}s {longitud:>8}")
            resultados.append({
                "planificador": nombre, "problema": prob_id,
                "exito": exito, "tiempo_s": tiempo,
                "longitud_plan": longitud, "timeout": timed_out,
            })

    # Escribir metrics.csv
    with open(METRICS_CSV, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=CSV_FIELDS)
        writer.writeheader()
        writer.writerows(resultados)

    # Resumen final
    print(f"\n{SEP}")
    print(f"  Resumen - {METRICS_CSV.relative_to(ROOT)}")
    print(SEP)
    print(f"  {'Planificador':<16} {'Problema':<34} {'OK':>4} {'Tiempo':>9} {'Acc':>5}")
    print(f"  {'-'*16} {'-'*34} {'-'*4} {'-'*9} {'-'*5}")
    for r in resultados:
        m = marca(r["exito"], r["timeout"])
        print(
            f"  {r['planificador']:<16} {r['problema']:<34} "
            f"{m:>4} {r['tiempo_s']:>8.4f}s {r['longitud_plan']:>4}"
        )
    ok_total = sum(1 for r in resultados if r["exito"])
    print(f"\n  Problemas resueltos: {ok_total} / {len(resultados)}")
    print(SEP)


if __name__ == "__main__":
    main()
