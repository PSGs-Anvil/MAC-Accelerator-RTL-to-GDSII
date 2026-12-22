"""Check the archived MAC run from the repository root. Use --gds for KLayout."""
from pathlib import Path
import argparse
import re
from collections import Counter

root = Path(__file__).resolve().parents[1]

def read(name):
    return (root / name).read_text(encoding="utf-8", errors="replace")

def check(ok, message):
    if not ok:
        raise ValueError(message)
    print("PASS", message)

def waveform():
    # Sample settled values at each rising edge in the original Icarus VCD.
    header, body = read("mac.vcd").split("$enddefinitions $end", 1)
    ids = {}
    for line in header.splitlines():
        if line.startswith("$var"):
            _, _, _, code, name, *_ = line.split()
            ids.setdefault(name, code)
    values = {}
    def number(name):
        return int(values[ids[name]], 2)
    def signed(x):
        return x - 65536 if x >= 32768 else x
    acc = cycles = 0
    for part in re.split(r"(?m)^#\d+\s*", body):
        before = values.get(ids["clk"])
        for line in part.splitlines():
            if line.startswith("b"):
                value, code = line[1:].split()
                values[code] = value
            elif line[:1] in ("0", "1", "x", "z"):
                values[line[1:]] = line[0]
        if before != "0" or values[ids["clk"]] != "1":
            continue
        cycles += 1
        if number("rst") or number("clear"):
            acc = 0
        elif number("en"):
            acc = (acc + signed(number("a")) * signed(number("b"))) % (1 << 40)
        if acc != number("result") or number("errors"):
            raise ValueError(f"MAC mismatch at rising edge {cycles}")
    check(cycles == 1011, f"{cycles} rising edges including the initial reset edge")

def layout():
    import klayout.db as db
    ly = db.Layout()
    ly.read(str(root / "results/gds/mac_final.gds"))
    top = ly.top_cell()
    check(top.name == "mac" and not any(c.is_empty() for c in ly.each_cell()), "one mac top and no empty cells")
    box = top.dbbox()
    check(all(abs(n - 198.23) < 1e-5 for n in (box.width(), box.height())), "198.23 um square boundary")
    counts = Counter()
    for inst in top.each_inst():
        if inst.cell.name.startswith("sky130_"):
            counts[inst.cell.name] += inst.na * inst.nb if inst.is_regular_array() else 1
    components = read("results/detailed_routing/mac_route.def").split("END COMPONENTS")[0]
    masters = Counter(re.findall(r"(?m)^\s*-\s+\S+\s+(sky130_\S+)", components))
    check(counts == masters and sum(counts.values()) == 1962, "DEF and GDS agree by master across 1,962 instances")
    print(ly.cells(), "cell definitions,", len(ly.layer_indexes()), "layer/datatype entries")

def reports():
    check(read("results/extraction/mac.spef").count("*D_NET ") == 1995, "1,995 extracted net entries")
    check(re.findall(r"Number of violations = (\d+)", read("reports/detailed_routing/drt_fixed.log"))[-1] == "0", "last router violation count is zero")
    h = read("reports/hold_repair/before_repair.log")
    check(h.count("slack (VIOLATED)") == h.count("Startpoint: en ") == 39, "39 pre-repair en hold paths")
    sta = read("reports/post_route_sta/post_route.log")
    check(re.findall(r"(-?\d+\.\d+)\s+slack \(MET\)",sta) == ["7.0841","0.0472"] and all("tns "+kind+" 0.00" in sta for kind in ("min","max")), "extracted setup and hold margins with zero TNS")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--gds", action="store_true")
    args = parser.parse_args()
    waveform()
    reports()
    if args.gds:
        layout()
